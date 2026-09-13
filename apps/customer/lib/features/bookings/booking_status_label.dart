import 'package:customer/src/l10n/app_strings.dart';
import 'package:dcw_core/dcw_core.dart';

/// What the customer should understand is happening, in their language.
///
/// Here rather than on `Booking`: that model is shared with the washer app and
/// the ops console, and a package below Flutter cannot reach a string
/// catalogue — so a label written there can only ever be English, on every
/// screen that renders it. See DECISIONS.md D116.
///
/// Two pairs of statuses deliberately read the same. `completed` and `closed`
/// differ only in whether the books are settled, which is ours to care about
/// and not the customer's; `cancelledByCustomer` says plain "Cancelled",
/// because telling someone they cancelled their own booking is not news.
String bookingStatusLabel(AppStrings s, BookingStatus status) =>
    switch (status) {
      BookingStatus.draft => s.bookingStatusDraft,
      BookingStatus.pendingPayment => s.bookingStatusPendingPayment,
      BookingStatus.confirmed => s.bookingStatusConfirmed,
      BookingStatus.assigned => s.trackStepAssigned,
      BookingStatus.washerEnRoute => s.trackStepEnRoute,
      BookingStatus.washerArrived => s.trackStepArrived,
      BookingStatus.inProgress => s.bookingStatusInProgress,
      BookingStatus.completed ||
      BookingStatus.closed => s.bookingStatusCompleted,
      BookingStatus.cancelledByCustomer => s.bookingStatusCancelled,
      BookingStatus.cancelledByOps => s.bookingStatusCancelledByOps,
      BookingStatus.noShowCustomer => s.bookingStatusMissed,
      BookingStatus.noShowWasher => s.bookingStatusWasherNoShow,
      BookingStatus.failedPayment => s.bookingStatusPaymentFailed,
      BookingStatus.disputed => s.bookingStatusDisputed,
    };
