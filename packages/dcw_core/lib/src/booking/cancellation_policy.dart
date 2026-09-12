import 'package:dcw_core/src/booking/booking_status.dart';
import 'package:dcw_core/src/money/paise.dart';
import 'package:meta/meta.dart';

/// Who is cancelling. The refund differs entirely.
enum CancelledBy { customer, ops, washer }

/// Policy inputs, all of which come from `app_config` rather than constants.
///
/// The spec is explicit that these must not be hardcoded: a cancellation
/// window is a commercial lever, and changing it should not require shipping
/// to two app stores.
@immutable
class CancellationTerms {
  const CancellationTerms({
    this.freeWindow = const Duration(hours: 2),
    this.insideWindowRefundBps = 7500,
    this.enRouteRefundBps = 5000,
    this.arrivedRefundBps = 0,
    this.opsGoodwillCredit = const Paise(10000),
  });

  /// How long before the slot a customer may cancel for nothing.
  final Duration freeWindow;

  /// Refund inside the window but before a washer is dispatched.
  final int insideWindowRefundBps;

  /// Refund once the washer is travelling.
  final int enRouteRefundBps;

  /// Refund once the washer is at the door.
  final int arrivedRefundBps;

  /// Goodwill credited when *we* cancel, on top of a full refund.
  final Paise opsGoodwillCredit;
}

/// What a cancellation costs, and why.
@immutable
class CancellationOutcome {
  const CancellationOutcome({
    required this.refund,
    required this.fee,
    required this.walletCredit,
    required this.reason,
    required this.refundBps,
  });

  /// Back to the original payment method.
  final Paise refund;

  /// Retained. Always `total - refund`, so the two can never disagree.
  final Paise fee;

  /// Credited to the wallet, when we are the ones who cancelled.
  final Paise walletCredit;

  /// Shown to the customer *before* they confirm. A cancellation that
  /// surprises someone with a charge is a support ticket and a chargeback.
  final String reason;

  final int refundBps;

  bool get isFullRefund => fee.isZero;
  bool get isFree => isFullRefund;
}

/// Works out the refund for cancelling a booking.
///
/// Pure, so the client can show the exact figure on the confirmation sheet and
/// the server can compute the same one authoritatively. The two are asserted
/// against each other in the pgTAP suite.
abstract final class CancellationPolicy {
  static CancellationOutcome evaluate({
    required BookingStatus status,
    required DateTime scheduledStart,
    required Paise total,
    required CancelledBy cancelledBy,
    required DateTime now,
    CancellationTerms terms = const CancellationTerms(),
  }) {
    // When we cancel, the customer is made whole and then some. This is first
    // because it overrides every timing consideration: our failure is never
    // the customer's cost.
    if (cancelledBy != CancelledBy.customer) {
      return CancellationOutcome(
        refund: total,
        fee: Paise.zero,
        walletCredit: terms.opsGoodwillCredit,
        reason:
            'We cancelled this booking, so you are refunded in full '
            'and credited for the inconvenience.',
        refundBps: 10000,
      );
    }

    final (bps, reason) = _tierFor(
      status: status,
      scheduledStart: scheduledStart,
      now: now,
      terms: terms,
    );

    final refund = total.scaleBps(bps);
    return CancellationOutcome(
      refund: refund,
      // Derived, never computed separately: a fee and a refund that are each
      // rounded independently do not add back up to the total.
      fee: total - refund,
      walletCredit: Paise.zero,
      reason: reason,
      refundBps: bps,
    );
  }

  static (int, String) _tierFor({
    required BookingStatus status,
    required DateTime scheduledStart,
    required DateTime now,
    required CancellationTerms terms,
  }) {
    // Tiers are driven by how far the job has actually progressed, not by the
    // clock alone — a washer already at the door is a cost incurred whatever
    // the slot time says.
    if (status == BookingStatus.washerArrived ||
        status == BookingStatus.inProgress) {
      return (
        terms.arrivedRefundBps,
        'Your washer has already arrived, so this booking is not refundable.',
      );
    }

    if (status == BookingStatus.washerEnRoute) {
      return (
        terms.enRouteRefundBps,
        'Your washer is already on the way, so half the amount is refunded.',
      );
    }

    final untilSlot = scheduledStart.difference(now);
    if (untilSlot >= terms.freeWindow) {
      return (
        10000,
        'Free cancellation — you are refunded in full.',
      );
    }

    return (
      terms.insideWindowRefundBps,
      'This is inside the free cancellation window, '
          'so a portion is retained.',
    );
  }
}
