import 'package:dcw_core/dcw_core.dart';
import 'package:test/test.dart';

void main() {
  final slot = DateTime.utc(2026, 10, 1, 10);
  const total = Paise(123600); // Rs 1,236.00, the figure verified on device.

  CancellationOutcome cancel({
    required BookingStatus status,
    required DateTime now,
    CancelledBy by = CancelledBy.customer,
    Paise amount = total,
  }) => CancellationPolicy.evaluate(
    status: status,
    scheduledStart: slot,
    total: amount,
    cancelledBy: by,
    now: now,
  );

  group('the four customer tiers', () {
    test('outside the window is free', () {
      final outcome = cancel(
        status: BookingStatus.confirmed,
        now: slot.subtract(const Duration(hours: 3)),
      );
      expect(outcome.refund, total);
      expect(outcome.fee, Paise.zero);
      expect(outcome.isFree, isTrue);
    });

    test('exactly at the window boundary is still free', () {
      // Someone cancelling at 2:00:00 before should not be charged because a
      // millisecond elapsed while the request was in flight.
      final outcome = cancel(
        status: BookingStatus.confirmed,
        now: slot.subtract(const Duration(hours: 2)),
      );
      expect(outcome.isFree, isTrue);
    });

    test('inside the window, before dispatch, retains a quarter', () {
      final outcome = cancel(
        status: BookingStatus.confirmed,
        now: slot.subtract(const Duration(minutes: 90)),
      );
      expect(outcome.refundBps, 7500);
      expect(outcome.refund, const Paise(92700)); // 75% of Rs 1,236
      expect(outcome.fee, const Paise(30900));
    });

    test('once the washer is en route, half is refunded', () {
      final outcome = cancel(
        status: BookingStatus.washerEnRoute,
        now: slot.subtract(const Duration(minutes: 30)),
      );
      expect(outcome.refundBps, 5000);
      expect(outcome.refund, const Paise(61800));
    });

    test('once the washer has arrived, nothing is refunded', () {
      final outcome = cancel(
        status: BookingStatus.washerArrived,
        now: slot,
      );
      expect(outcome.refund, Paise.zero);
      expect(outcome.fee, total);
    });

    test('a wash already under way is likewise not refundable', () {
      final outcome = cancel(
        status: BookingStatus.inProgress,
        now: slot.add(const Duration(minutes: 10)),
      );
      expect(outcome.refund, Paise.zero);
    });
  });

  group('progress beats the clock', () {
    test('a washer en route inside the free window still costs half', () {
      // Three hours before the slot would normally be free — but a washer
      // already travelling is a cost we have incurred.
      final outcome = cancel(
        status: BookingStatus.washerEnRoute,
        now: slot.subtract(const Duration(hours: 3)),
      );
      expect(outcome.refundBps, 5000);
    });

    test(
      'a washer at the door well before the slot is still not refundable',
      () {
        final outcome = cancel(
          status: BookingStatus.washerArrived,
          now: slot.subtract(const Duration(hours: 3)),
        );
        expect(outcome.refund, Paise.zero);
      },
    );
  });

  group('when we cancel', () {
    for (final who in [CancelledBy.ops, CancelledBy.washer]) {
      test('${who.name} cancelling refunds in full whatever the timing', () {
        // Our failure is never the customer's cost, including mid-wash.
        for (final status in [
          BookingStatus.confirmed,
          BookingStatus.washerEnRoute,
          BookingStatus.washerArrived,
          BookingStatus.inProgress,
        ]) {
          final outcome = cancel(
            status: status,
            now: slot.add(const Duration(minutes: 5)),
            by: who,
          );
          expect(outcome.refund, total, reason: status.wireName);
          expect(outcome.fee, Paise.zero, reason: status.wireName);
          expect(
            outcome.walletCredit,
            const Paise(10000),
            reason: status.wireName,
          );
        }
      });
    }
  });

  group('arithmetic that must not drift', () {
    test('refund plus fee always equals the total', () {
      // Rounding a refund and a fee independently is how they stop adding up.
      for (final amount in [
        const Paise(1),
        const Paise(333),
        const Paise(99999),
        const Paise(123600),
        const Paise(1234567),
      ]) {
        for (final status in [
          BookingStatus.confirmed,
          BookingStatus.washerEnRoute,
          BookingStatus.washerArrived,
        ]) {
          final outcome = cancel(
            status: status,
            now: slot.subtract(const Duration(minutes: 30)),
            amount: amount,
          );
          expect(
            outcome.refund + outcome.fee,
            amount,
            reason: '${amount.value} paise, ${status.wireName}',
          );
        }
      }
    });

    test('a zero-value booking refunds zero without error', () {
      final outcome = cancel(
        status: BookingStatus.confirmed,
        now: slot.subtract(const Duration(minutes: 30)),
        amount: Paise.zero,
      );
      expect(outcome.refund, Paise.zero);
      expect(outcome.fee, Paise.zero);
    });
  });

  group('the customer is told why before confirming', () {
    test('every reason the enum defines is actually reachable', () {
      // That an outcome *has* a reason is the type's job now. What a type
      // cannot say is that no tier has been orphaned — a code nothing returns
      // is a sentence in two catalogues that nobody will ever read.
      final reached = <CancellationReason>{};
      for (final status in BookingStatus.values) {
        for (final by in CancelledBy.values) {
          for (final gap in [
            const Duration(hours: 3),
            const Duration(minutes: 30),
          ]) {
            reached.add(
              cancel(
                status: status,
                now: slot.subtract(gap),
                by: by,
              ).reason,
            );
          }
        }
      }
      expect(reached, CancellationReason.values.toSet());
    });

    test('the reasons are distinct, not one generic sentence', () {
      final reasons = {
        cancel(
          status: BookingStatus.confirmed,
          now: slot.subtract(const Duration(hours: 3)),
        ).reason,
        cancel(
          status: BookingStatus.confirmed,
          now: slot.subtract(const Duration(minutes: 30)),
        ).reason,
        cancel(status: BookingStatus.washerEnRoute, now: slot).reason,
        cancel(status: BookingStatus.washerArrived, now: slot).reason,
        cancel(
          status: BookingStatus.confirmed,
          now: slot,
          by: CancelledBy.ops,
        ).reason,
      };
      expect(reasons, hasLength(5));
    });
  });

  group('the reason code', () {
    test('names the tier it came from', () {
      expect(
        cancel(
          status: BookingStatus.confirmed,
          now: slot.subtract(const Duration(hours: 3)),
        ).reason,
        CancellationReason.freeWindow,
      );
      expect(
        cancel(
          status: BookingStatus.confirmed,
          now: slot.subtract(const Duration(minutes: 30)),
        ).reason,
        CancellationReason.insideWindow,
      );
      expect(
        cancel(status: BookingStatus.washerEnRoute, now: slot).reason,
        CancellationReason.enRoute,
      );
      expect(
        cancel(status: BookingStatus.washerArrived, now: slot).reason,
        CancellationReason.arrived,
      );
      expect(
        cancel(status: BookingStatus.inProgress, now: slot).reason,
        CancellationReason.arrived,
      );
    });

    test('an ops cancellation is its own reason, whatever the clock says', () {
      for (final by in [CancelledBy.ops, CancelledBy.washer]) {
        expect(
          cancel(
            status: BookingStatus.washerArrived,
            now: slot,
            by: by,
          ).reason,
          CancellationReason.opsCancelled,
          reason: by.name,
        );
      }
    });

    test('round-trips through the wire name Postgres uses', () {
      // quote_cancellation returns these exact strings. If one side is
      // renamed without the other, the app falls back to a vague sentence
      // rather than showing a wrong one — but it should never come to that.
      for (final reason in CancellationReason.values) {
        expect(CancellationReason.tryParse(reason.wireName), reason);
      }
      expect(
        CancellationReason.values.map((r) => r.wireName).toSet(),
        {
          'ops_cancelled',
          'arrived',
          'en_route',
          'free_window',
          'inside_window',
        },
      );
    });

    test('an unknown code parses to null rather than to a wrong tier', () {
      // A tier the server grew after this build shipped. The refund beside it
      // is the server's own and stays right; only the wording gets vaguer.
      expect(CancellationReason.tryParse('goodwill_2027'), isNull);
      expect(CancellationReason.tryParse(null), isNull);
      expect(CancellationReason.tryParse(''), isNull);
    });
  });
}
