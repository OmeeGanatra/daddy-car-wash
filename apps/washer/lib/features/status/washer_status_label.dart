import 'package:dcw_core/dcw_core.dart';
import 'package:washer/src/l10n/app_strings.dart';

/// Where the washer's account stands, in their language.
///
/// A function taking the catalogue rather than a getter on `WasherStatus`,
/// which lives in `dcw_core` and has no catalogue to read from. See
/// DECISIONS.md D116.
///
/// Short enough for a pill beside the heading: the page body already explains
/// what each of these means and what to do about it.
String washerStatusLabel(AppStrings s, WasherStatus status) => switch (status) {
  WasherStatus.applied => s.washerStatusApplied,
  WasherStatus.underReview => s.washerStatusUnderReview,
  WasherStatus.active => s.washerStatusActive,
  WasherStatus.paused => s.washerStatusPaused,
  WasherStatus.blocked => s.washerStatusBlocked,
};
