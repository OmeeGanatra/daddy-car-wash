import 'dart:async';

import 'package:dcw_data/src/converters/json_converters.dart';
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
/// An interface so behaviour is testable without a GPS, and so the permission
/// dance stays in one place rather than being repeated at every call site.
///
/// Shared rather than living in the washer app, because the customer needs it
/// too: dropping a pin on a map starts by centring it on where you are
/// standing, and repeating the permission handling to do that is how the two
/// apps end up asking for location differently.
abstract interface class LocationSource {
  /// Whether the app may read location while it is in use.
  Future<bool> hasPermission();

  /// Asks. Returns whether it was given.
  Future<bool> requestPermission();

  /// One fix, now. Null when permission is refused or nothing is available.
  ///
  /// Never asks for permission itself — the caller decides whether this is a
  /// moment where the reason is obvious.
  Future<LatLng?> current();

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
  Future<LatLng?> current() async {
    try {
      // Inside the guard with everything else. `checkPermission` throws on a
      // platform where the plugin is not registered, and a caller asking
      // "where am I, roughly" should never have to handle that.
      if (!await hasPermission()) return null;
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          // Medium is plenty to centre a map on a neighbourhood, and it
          // settles in a second rather than the ten a high-accuracy fix can
          // take indoors.
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 8),
        ),
      );
      return LatLng(
        latitude: position.latitude,
        longitude: position.longitude,
      );
    }
    // A timeout, a disabled service, a platform that says no — all of them
    // mean the same thing to the caller, which is "centre it somewhere else".
    // ignore: avoid_catches_without_on_clauses
    catch (_) {
      return null;
    }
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
