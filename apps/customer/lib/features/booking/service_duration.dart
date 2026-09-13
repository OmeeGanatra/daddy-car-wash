import 'package:customer/src/l10n/app_strings.dart';

/// "45 min", "2 hr", "2 hr 30 min" — in the reader's language.
///
/// Here rather than on `ServiceOffering`: `min` and `hr` are words, `मिनट` and
/// `घंटे` in Hindi, and a model in a package below Flutter has no catalogue to
/// look them up in. See DECISIONS.md D116.
String serviceDuration(AppStrings s, int totalMinutes) {
  if (totalMinutes < 60) return s.durationMinutes(totalMinutes);
  final hours = totalMinutes ~/ 60;
  final minutes = totalMinutes % 60;
  return minutes == 0
      ? s.durationHours(hours)
      : s.durationHoursMinutes(hours, minutes);
}
