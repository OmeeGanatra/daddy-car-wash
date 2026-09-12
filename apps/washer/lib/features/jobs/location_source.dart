import 'dart:async';

import 'package:dcw_data/dcw_data.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

/// One position fix.
class LocationFix {
  const LocationFix({
    required this.at,
    this.heading,
    this.speed,
    this.accuracy,
  });

  final LatLng at;
  final double? heading;
  final double? speed;
  final double? accuracy;
}

/// Where the device thinks it is.
///
/// An interface so the job screen's behaviour is testable without a GPS, and
/// so the permission dance stays in one place rather than being repeated at
/// every call site.
abstract interface class LocationSource {
  /// Whether the app may read location while it is in use.
  Future<bool> hasPermission();

  /// Asks. Returns whether it was given.
  Future<bool> requestPermission();

  /// A fix roughly every [minimumDistanceMetres] of movement.
  Stream<LocationFix> watch({int minimumDistanceMetres = 30});
}

class GeolocatorLocationSource implements LocationSource {
  const GeolocatorLocationSource();

  @override
  Future<bool> hasPermission() async {
    final permission = await Geolocator.checkPermission();
    return permission == LocationPermission.whileInUse ||
        permission == LocationPermission.always;
  }

  @override
  Future<bool> requestPermission() async {
    // Asked only when a job is actually in hand, which is the moment "we need
    // your location so the customer can see you coming" is self-evidently
    // true. Asked at install, it is a shrug and a no.
    final permission = await Geolocator.requestPermission();
    return permission == LocationPermission.whileInUse ||
        permission == LocationPermission.always;
  }

  @override
  Stream<LocationFix> watch({int minimumDistanceMetres = 30}) =>
      Geolocator.getPositionStream(
        locationSettings: LocationSettings(
          accuracy: LocationAccuracy.high,
          // Distance rather than time: a washer stuck at a light does not
          // need thirty fixes of the same spot, and the battery cost of a
          // high-accuracy feed over an hour is the thing most likely to make
          // someone turn the app off.
          distanceFilter: minimumDistanceMetres,
        ),
      ).map(
        (position) => LocationFix(
          at: LatLng(
            latitude: position.latitude,
            longitude: position.longitude,
          ),
          heading: position.heading,
          speed: position.speed,
          accuracy: position.accuracy,
        ),
      );
}

final Provider<LocationSource> locationSourceProvider =
    Provider<LocationSource>(
      (ref) => const GeolocatorLocationSource(),
    );
