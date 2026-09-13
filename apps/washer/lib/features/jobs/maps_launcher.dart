import 'package:dcw_data/dcw_data.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

/// Hands a destination to whatever the phone uses for directions.
///
/// Returns whether anything opened.
typedef MapsLauncher = Future<bool> Function(LatLng at, String label);

/// Opens the platform's maps app at [at].
///
/// Two URLs rather than one web link, because the web link opens a browser on
/// a phone that is mounted on a handlebar. Apple Maps is always present on
/// iOS; `geo:` is claimed by every Android maps app, so the washer keeps
/// whichever one they already use.
Future<bool> openInMaps(LatLng at, String label) {
  final lat = at.latitude;
  final lng = at.longitude;
  final uri = defaultTargetPlatform == TargetPlatform.iOS
      // dirflg=d asks for driving directions rather than a dropped pin.
      ? Uri.parse('https://maps.apple.com/?daddr=$lat,$lng&dirflg=d')
      : Uri.parse('geo:$lat,$lng?q=$lat,$lng(${Uri.encodeComponent(label)})');

  return launchUrl(uri, mode: LaunchMode.externalApplication);
}

/// Overridden in tests, which must not open anything.
final Provider<MapsLauncher> mapsLauncherProvider = Provider<MapsLauncher>(
  (ref) => openInMaps,
);
