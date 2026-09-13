import 'dart:async';

import 'package:customer/src/l10n/app_strings.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' as mb;

/// Opens a map and returns the point the customer settled on, or null if they
/// backed out.
typedef LocationPicker =
    Future<LatLng?> Function(BuildContext context, LatLng start);

/// The picker this build can open, or null if it has no map.
///
/// Same seam and same reasoning as the tracking map (D106) and the checkout
/// (D122): a missing integration shapes the screen honestly rather than
/// breaking it. Without a map the address form falls back to a pincode
/// centroid, which is coarse but real.
final Provider<LocationPicker?> locationPickerProvider =
    Provider<LocationPicker?>((ref) {
      if (!ref.watch(configProvider).hasMaps) return null;
      return (context, start) => Navigator.of(context).push<LatLng>(
        MaterialPageRoute(builder: (_) => MapPickerScreen(start: start)),
      );
    });

/// Drag the map, the pin stays put.
///
/// The pin is an overlay rather than an annotation on the map. Dragging a pin
/// around means your thumb covers the thing you are aiming at; moving the map
/// under a fixed pin does not, which is why every mapping app settles on it.
class MapPickerScreen extends ConsumerStatefulWidget {
  const MapPickerScreen({required this.start, super.key});

  /// Where to open. The customer's last address, their current position, or
  /// the middle of the city — whichever the caller could work out.
  final LatLng start;

  @override
  ConsumerState<MapPickerScreen> createState() => _MapPickerScreenState();
}

class _MapPickerScreenState extends ConsumerState<MapPickerScreen> {
  /// Room at the bottom of the map for the confirm card.
  ///
  /// Mapbox's terms require the logo and the attribution notice to stay
  /// visible, so the card is not allowed to simply sit on top of them — the
  /// ornaments are pushed above it instead.
  static const _cardHeight = 168.0;

  mb.MapboxMap? _map;
  late LatLng _centre = widget.start;

  ServiceableZone? _zone;
  bool _checking = false;

  /// Guards against an older check landing after a newer one.
  ///
  /// Panning fires several idle events, and a slow reply for a point two
  /// streets back must not overwrite the answer for where the pin is now.
  int _checkToken = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_check(widget.start));
  }

  Future<void> _check(LatLng at) async {
    final token = ++_checkToken;
    setState(() => _checking = true);

    final result = await ref.read(addressRepositoryProvider).zoneFor(at);
    if (!mounted || token != _checkToken) return;

    setState(() {
      _checking = false;
      _zone = result.valueOrNull;
    });
  }

  /// Reads where the map actually is once it stops moving.
  Future<void> _settled() async {
    final map = _map;
    if (map == null) return;
    final camera = await map.getCameraState();
    if (!mounted) return;

    final centre = LatLng(
      latitude: camera.center.coordinates.lat.toDouble(),
      longitude: camera.center.coordinates.lng.toDouble(),
    );
    // Idle fires on every settle, including the ones that did not move.
    if (centre == _centre) return;

    setState(() => _centre = centre);
    await _check(centre);
  }

  Future<void> _goToMe() async {
    final source = ref.read(locationSourceProvider);
    // Asked here rather than at launch: "show me where I am so I can drop a
    // pin" is the one moment the reason is self-evident.
    if (!await source.hasPermission() && !await source.requestPermission()) {
      return;
    }
    final here = await source.current();
    if (here == null || !mounted) return;

    await _map?.flyTo(
      mb.CameraOptions(
        center: mb.Point(
          coordinates: mb.Position(here.longitude, here.latitude),
        ),
        zoom: 17,
      ),
      mb.MapAnimationOptions(duration: 600),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: Text(s.pickLocationTitle)),
      body: Stack(
        children: [
          Positioned.fill(
            child: mb.MapWidget(
              key: const ValueKey('location-picker'),
              styleUri: isDark ? mb.MapboxStyles.DARK : mb.MapboxStyles.LIGHT,
              // 17 is house-number zoom. Opening wider makes people pan for a
              // while before they can tell what they are looking at.
              viewport: mb.CameraViewportState(
                center: mb.Point(
                  coordinates: mb.Position(
                    widget.start.longitude,
                    widget.start.latitude,
                  ),
                ),
                zoom: 17,
              ),
              onMapCreated: (map) async {
                _map = map;
                await map.scaleBar.updateSettings(
                  mb.ScaleBarSettings(enabled: false),
                );
                await map.logo.updateSettings(
                  mb.LogoSettings(marginBottom: _cardHeight),
                );
                await map.attribution.updateSettings(
                  mb.AttributionSettings(marginBottom: _cardHeight),
                );
              },
              onMapIdleListener: (_) => unawaited(_settled()),
            ),
          ),

          // The pin. Offset upward by half its height so the point rather than
          // the middle of the glyph sits on the centre of the map.
          //
          // Deliberately not nudged up to centre it in the space above the
          // card: `getCameraState` reports the centre of the whole widget, so
          // moving the pin off that would have it mark a spot we do not
          // return. Agreeing with the coordinate beats looking centred.
          IgnorePointer(
            child: Center(
              child: Transform.translate(
                offset: const Offset(0, -DcwSize.iconLg),
                child: Icon(
                  Icons.location_on,
                  size: DcwSize.avatarMd,
                  color: colors.brand,
                ),
              ),
            ),
          ),

          // Above the ornament row, not beside it. Mapbox's attribution
          // button sits bottom-right, and a control parked on top of it is
          // both a terms problem and a tap the customer cannot make.
          Positioned(
            right: DcwSpacing.lg,
            bottom: _cardHeight + DcwSpacing.giant,
            child: FloatingActionButton.small(
              heroTag: 'locate-me',
              onPressed: () => unawaited(_goToMe()),
              tooltip: s.pickLocationMe,
              child: const Icon(Icons.my_location_rounded),
            ),
          ),

          Align(
            alignment: Alignment.bottomCenter,
            child: _Confirm(
              zone: _zone,
              isChecking: _checking,
              onUse: () => Navigator.of(context).pop(_centre),
            ),
          ),
        ],
      ),
    );
  }
}

/// Whether we wash here, and the way to accept the point.
class _Confirm extends StatelessWidget {
  const _Confirm({
    required this.zone,
    required this.isChecking,
    required this.onUse,
  });

  final ServiceableZone? zone;
  final bool isChecking;
  final VoidCallback onUse;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = context.colors;

    return SafeArea(
      child: Container(
        margin: const EdgeInsets.all(DcwSpacing.lg),
        padding: const EdgeInsets.all(DcwSpacing.lg),
        decoration: BoxDecoration(
          color: colors.surfaceRaised,
          borderRadius: DcwRadius.allLg,
          border: Border.all(color: colors.border),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  zone == null
                      ? Icons.error_outline_rounded
                      : Icons.check_circle_rounded,
                  color: zone == null ? colors.warning : colors.success,
                  size: DcwSize.iconLg,
                ),
                const SizedBox(width: DcwSpacing.sm),
                Expanded(
                  child: Text(
                    switch ((isChecking, zone)) {
                      (true, _) => s.pickLocationChecking,
                      (false, final z?) => s.pickLocationServed(z.name),
                      (false, null) => s.pickLocationNotServed,
                    },
                    style: context.text.bodyMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: DcwSpacing.md),
            DcwButton(
              label: s.pickLocationUse,
              // Accepted outside a zone too. Somebody is allowed to save the
              // office they are moving into next month; the funnel is where
              // serviceability actually bites, and it says so there.
              onPressed: onUse,
              isFullWidth: true,
            ),
          ],
        ),
      ),
    );
  }
}
