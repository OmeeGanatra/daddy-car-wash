import 'package:washer/src/l10n/app_strings.dart';

/// "45 min", "2 hr", "2 hr 30 min" — in the reader's language.
///
/// The same function the customer app has, for the same reason: `min` and `hr`
/// are words, `मिनट` and `घंटे` in Hindi, and `JobOffer` lives in a package
/// below Flutter with no catalogue to look them up in. Duplicated rather than
/// shared because the shared layer is exactly the place that cannot do it.
/// See DECISIONS.md D116.
String jobDuration(AppStrings s, int totalMinutes) {
  if (totalMinutes < 60) return s.durationMinutes(totalMinutes);
  final hours = totalMinutes ~/ 60;
  final minutes = totalMinutes % 60;
  return minutes == 0
      ? s.durationHours(hours)
      : s.durationHoursMinutes(hours, minutes);
}
