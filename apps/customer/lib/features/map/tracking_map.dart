import 'dart:async';

import 'package:customer/features/map/map_pins.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' as mb;

/// What a tracking map needs to draw.
@immutable
class TrackingMapData {
  const TrackingMapData({required this.washer, this.destination});

  /// Where the washer is now.
  final LatLng washer;

  /// The customer's address, when the app knows it.
  final LatLng? destination;
}

/// Builds the map. Swappable so widget tests are not asking a test harness to
/// run a GL renderer, and so an unconfigured build renders nothing at all
/// rather than a grey rectangle.
typedef TrackingMapBuilder =
    Widget Function(
      BuildContext context,
      TrackingMapData data,
    );

final Provider<TrackingMapBuilder?> trackingMapBuilderProvider =
    Provider<TrackingMapBuilder?>((ref) {
      final config = ref.watch(configProvider);
      // No token, no map. Returning null rather than a placeholder means the
      // tracking screen shows its distance-and-ETA layout, which answers the
      // question a customer actually has.
      if (!config.hasMaps) return null;
      // Hand the token to the SDK before any map exists. The SDK reads it when
      // it constructs a map and not again, and this provider is the only path
      // to that construction, so here is the one place that is always early
      // enough. Holding the token in DcwConfig and never passing it on is the
      // bug this line fixes: the surface mounted, the style request went out
      // unauthenticated, Mapbox answered 401, and the map was a black box.
      mb.MapboxOptions.setAccessToken(config.mapboxPublicToken);
      return (context, data) => MapboxTrackingMap(data: data);
    });

/// The washer, and the doorstep they are heading for.
///
/// Deliberately not interactive beyond panning: this is a "where are they"
/// view, not a navigation app, and a customer who accidentally zooms to street
/// level in Nagpur has lost the only thing the screen was for. The camera
/// re-frames both points whenever the washer moves.
class MapboxTrackingMap extends ConsumerStatefulWidget {
  const MapboxTrackingMap({required this.data, super.key});

  final TrackingMapData data;

  @override
  ConsumerState<MapboxTrackingMap> createState() => _MapboxTrackingMapState();
}

class _MapboxTrackingMapState extends ConsumerState<MapboxTrackingMap> {
  mb.MapboxMap? _map;
  mb.PointAnnotationManager? _annotations;
  MapPin? _washerPin;
  MapPin? _destinationPin;

  @override
  void didUpdateWidget(covariant MapboxTrackingMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data.washer != widget.data.washer) {
      unawaited(_draw());
    }
  }

  Future<void> _onCreated(mb.MapboxMap map) async {
    _map = map;
    // Painted here rather than in build: the ratio is a MediaQuery read, and
    // the pins only exist once there is a map to put them on.
    final ratio = MediaQuery.devicePixelRatioOf(context);
    final colors = context.colors;
    // Accent on the washer, because the washer is the one thing on this screen
    // that moves and the only reason the customer opened it. The door gets the
    // brand colour: present, and quiet.
    _washerPin = await MapPin.paint(
      icon: Icons.local_car_wash_rounded,
      fill: colors.accent,
      glyph: colors.onAccent,
      shadow: colors.scrim,
      devicePixelRatio: ratio,
    );
    _destinationPin = await MapPin.paint(
      icon: Icons.home_rounded,
      fill: colors.brand,
      glyph: colors.onBrand,
      shadow: colors.scrim,
      devicePixelRatio: ratio,
    );
    if (!mounted) return;
    // The scale bar and compass are navigation furniture. This map answers one
    // question and does not need either.
    await map.scaleBar.updateSettings(mb.ScaleBarSettings(enabled: false));
    await map.compass.updateSettings(mb.CompassSettings(enabled: false));
    _annotations = await map.annotations.createPointAnnotationManager();
    await _draw();
  }

  Future<void> _draw() async {
    final map = _map;
    final annotations = _annotations;
    final washerPin = _washerPin;
    if (map == null || annotations == null || washerPin == null) return;

    await annotations.deleteAll();
    await annotations.create(
      mb.PointAnnotationOptions(
        geometry: mb.Point(
          coordinates: mb.Position(
            widget.data.washer.longitude,
            widget.data.washer.latitude,
          ),
        ),
        image: washerPin.bytes,
        iconSize: washerPin.iconSize,
      ),
    );

    final destination = widget.data.destination;
    final destinationPin = _destinationPin;
    if (destination != null && destinationPin != null) {
      await annotations.create(
        mb.PointAnnotationOptions(
          geometry: mb.Point(
            coordinates: mb.Position(
              destination.longitude,
              destination.latitude,
            ),
          ),
          image: destinationPin.bytes,
          iconSize: destinationPin.iconSize,
        ),
      );
    }

    await _frame();
  }

  /// Fits both points with room around them.
  ///
  /// Padding matters more than it looks: a washer exactly at the door puts
  /// both markers on the same pixel, and an unpadded fit then zooms to the
  /// maximum level and shows a blank tile.
  Future<void> _frame() async {
    final map = _map;
    if (map == null) return;

    final destination = widget.data.destination;
    final washer = mb.Point(
      coordinates: mb.Position(
        widget.data.washer.longitude,
        widget.data.washer.latitude,
      ),
    );

    if (destination == null) {
      await map.flyTo(
        mb.CameraOptions(center: washer, zoom: 14),
        mb.MapAnimationOptions(duration: 600),
      );
      return;
    }

    final camera = await map.cameraForCoordinatesPadding(
      [
        washer,
        mb.Point(
          coordinates: mb.Position(
            destination.longitude,
            destination.latitude,
          ),
        ),
      ],
      mb.CameraOptions(),
      mb.MbxEdgeInsets(top: 64, left: 64, bottom: 64, right: 64),
      // A washer standing at the door puts both markers on one pixel. Without
      // a maximum, the fit then zooms as far as it can and shows a blank tile.
      16,
      null,
    );
    await map.flyTo(camera, mb.MapAnimationOptions(duration: 600));
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ClipRRect(
      borderRadius: DcwRadius.allLg,
      child: SizedBox(
        height: 220,
        child: mb.MapWidget(
          key: const ValueKey('tracking-map'),
          // The map follows the app's theme. A white map inside a dark screen
          // at night is the brightest thing on the phone.
          styleUri: isDark ? mb.MapboxStyles.DARK : mb.MapboxStyles.LIGHT,
          // viewport, not the deprecated cameraOptions. The first frame is
          // centred on the washer so the map does not open on the ocean and
          // then fly to Mumbai.
          viewport: mb.CameraViewportState(
            center: mb.Point(
              coordinates: mb.Position(
                widget.data.washer.longitude,
                widget.data.washer.latitude,
              ),
            ),
            zoom: 13,
          ),
          onMapCreated: (map) => unawaited(_onCreated(map)),
        ),
      ),
    );
  }
}
