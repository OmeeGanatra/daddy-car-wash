import 'package:dcw_core/src/booking/booking_status.dart';
import 'package:dcw_core/src/money/paise.dart';
import 'package:meta/meta.dart';

/// Who is cancelling. The refund differs entirely.
enum CancelledBy { customer, ops, washer }

/// Why a cancellation costs what it costs.
///
/// A code rather than a sentence, because this package is shared and has no
/// string catalogue to reach: each app names these in the reader's language.
/// The wire values match what `quote_cancellation` returns, so the server's
/// answer and this one are the same value and can be compared directly.
enum CancellationReason {
  /// We cancelled, not the customer. Full refund plus goodwill.
  opsCancelled('ops_cancelled'),

  /// The washer is at the door; the cost is already incurred.
  arrived('arrived'),

  /// The washer is travelling.
  enRoute('en_route'),

  /// Far enough ahead of the slot to cost nothing.
  freeWindow('free_window'),

  /// Inside the free window but before anyone was dispatched.
  insideWindow('inside_window');

  const CancellationReason(this.wireName);

  /// What the database calls it.
  final String wireName;

  /// Parses the server's code, falling back to the mildest reading.
  ///
  /// An unknown code means the server grew a tier this build has not heard of.
  /// The amounts beside the sentence are the server's own and stay correct
  /// either way, so the safe failure is a vaguer explanation, never a wrong
  /// number.
  static CancellationReason? tryParse(String? wire) {
    for (final reason in values) {
      if (reason.wireName == wire) return reason;
    }
    return null;
  }
}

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

  /// Why, as a code the app turns into a sentence.
  ///
  /// The customer is told *before* they confirm: a cancellation that surprises
  /// someone with a charge is a support ticket and a chargeback.
  final CancellationReason reason;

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
        reason: CancellationReason.opsCancelled,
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

  static (int, CancellationReason) _tierFor({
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
      return (terms.arrivedRefundBps, CancellationReason.arrived);
    }

    if (status == BookingStatus.washerEnRoute) {
      return (terms.enRouteRefundBps, CancellationReason.enRoute);
    }

    final untilSlot = scheduledStart.difference(now);
    if (untilSlot >= terms.freeWindow) {
      return (10000, CancellationReason.freeWindow);
    }

    return (terms.insideWindowRefundBps, CancellationReason.insideWindow);
  }
}
