import 'package:washer/src/l10n/app_strings.dart';

/// Where a payout has got to, in the reader's language.
///
/// Here rather than on `Payout`: that model lives in a package below Flutter
/// with no catalogue to read from. See DECISIONS.md D116.
///
/// An unrecognised status falls through to itself. A washer asking where their
/// money is can quote the raw word to support; "Unknown" tells nobody
/// anything.
String payoutStatusLabel(AppStrings s, String status) => switch (status) {
  'pending' => s.payoutQueued,
  'processing' => s.payoutOnItsWay,
  'processed' => s.payoutPaid,
  'reversed' => s.payoutReturned,
  'failed' => s.payoutFailed,
  _ => status,
};
