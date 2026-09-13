import 'package:dcw_core/dcw_core.dart';
import 'package:washer/src/l10n/app_strings.dart';

/// Which side of the car a photo is of, in the washer's language.
///
/// A function taking the catalogue rather than a getter on `PhotoAngle`, which
/// lives in `dcw_core` and has no catalogue to read from. All six keys were
/// already translated in `app_hi.arb` while the tile that draws them returned
/// English, so a Hindi washer was told to photograph the "Front". See
/// DECISIONS.md D116 and D135.
String photoAngleLabel(AppStrings s, PhotoAngle angle) => switch (angle) {
  PhotoAngle.front => s.angleFront,
  PhotoAngle.rear => s.angleRear,
  PhotoAngle.left => s.angleLeft,
  PhotoAngle.right => s.angleRight,
  PhotoAngle.interior => s.angleInterior,
  PhotoAngle.other => s.angleOther,
};
