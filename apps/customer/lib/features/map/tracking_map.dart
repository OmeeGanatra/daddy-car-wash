import 'dart:async';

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

  @override
  void didUpdateWidget(covariant MapboxTrackingMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data.washer != widget.data.washer) {
      unawaited(_draw());
    }
  }

  Future<void> _onCreated(mb.MapboxMap map) async {
    _map = map;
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
    if (map == null || annotations == null) return;

    await annotations.deleteAll();
    await annotations.create(
      mb.PointAnnotationOptions(
        geometry: mb.Point(
          coordinates: mb.Position(
            widget.data.washer.longitude,
            widget.data.washer.latitude,
          ),
        ),
        iconImage: 'car-15',
        iconSize: 2,
      ),
    );

    final destination = widget.data.destination;
    if (destination != null) {
      await annotations.create(
        mb.PointAnnotationOptions(
          geometry: mb.Point(
            coordinates: mb.Position(
              destination.longitude,
              destination.latitude,
            ),
          ),
          iconImage: 'marker-15',
          iconSize: 2,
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
