import 'package:dcw_core/dcw_core.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

/// Times and dates, in the reader's language.
///
/// Hand-rolling "10:00 AM" works in English and is wrong everywhere else —
/// Hindi writes पूर्वाह्न and अपराह्न, and the order of the parts is not
/// guaranteed either. intl already knows all of this per locale; the only job
/// here is to make sure every screen asks it the same way, and asks it about
/// IST rather than UTC.
extension DcwTimeFormatting on BuildContext {
  String get _localeTag => Localizations.localeOf(this).toLanguageTag();

  /// "10:00 am", as this locale writes it. [instant] is a UTC instant.
  String timeOf(DateTime instant) =>
      DateFormat.jm(_localeTag).format(Ist.toIst(instant));

  /// "20 Sept", as this locale writes it.
  String dayOf(DateTime instant) =>
      DateFormat.MMMd(_localeTag).format(Ist.toIst(instant));

  /// "20 Sept, 10:00 am".
  String dayTimeOf(DateTime instant) => '${dayOf(instant)}, ${timeOf(instant)}';

  /// The same, for a wall-clock time already expressed in IST.
  ///
  /// Slot times are stored as a naive date and time meaning IST, so they are
  /// already local and must not be shifted again.
  String timeOfIstWallClock(DateTime istWallClock) =>
      DateFormat.jm(_localeTag).format(istWallClock);

  String dayOfIstWallClock(DateTime istWallClock) =>
      DateFormat.MMMd(_localeTag).format(istWallClock);

  /// "Mon", as this locale abbreviates it — सोम in Hindi.
  String weekdayOfIstWallClock(DateTime istWallClock) =>
      DateFormat.E(_localeTag).format(istWallClock);
}
