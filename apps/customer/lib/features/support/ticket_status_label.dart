import 'package:customer/src/l10n/app_strings.dart';

/// Where a support conversation stands, in the reader's language.
///
/// Here rather than on `SupportTicket`: that model lives in a package below
/// Flutter with no catalogue to read from, so a label written there is English
/// on every screen that shows it. See DECISIONS.md D116.
///
/// An unrecognised status falls through to itself rather than to "Unknown".
/// Support statuses are added server-side, and a raw word a person can quote
/// to us beats a label that hides which one it was.
String ticketStatusLabel(AppStrings s, String status) => switch (status) {
  'open' => s.supportStatusOpen,
  'pending' => s.supportStatusPending,
  'resolved' => s.supportStatusResolved,
  'closed' => s.supportStatusClosed,
  _ => status,
};
