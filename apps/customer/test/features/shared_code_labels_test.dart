import 'package:customer/features/booking/service_duration.dart';
import 'package:customer/features/bookings/booking_status_label.dart';
import 'package:customer/features/bookings/cancel_reason_label.dart';
import 'package:customer/features/support/ticket_status_label.dart';
import 'package:customer/src/l10n/app_strings.dart';
import 'package:customer/src/l10n/app_strings_en.dart';
import 'package:customer/src/l10n/app_strings_hi.dart';
import 'package:dcw_core/dcw_core.dart';
import 'package:flutter_test/flutter_test.dart';

/// The copy that used to live on shared models, checked in both languages.
///
/// Moving it into the apps fixed the translation but opened a new way to be
/// wrong: a switch here can quietly miss a case that the model's switch
/// covered, and nobody notices until a customer sees a blank chip. These walk
/// every value rather than spot-checking a few. See DECISIONS.md D116.
void main() {
  final catalogues = {'en': AppStringsEn(), 'hi': AppStringsHi()};

  void forEachLanguage(void Function(String tag, AppStrings s) body) {
    catalogues.forEach(body);
  }

  group('booking status', () {
    test('every status has a label, in both languages', () {
      forEachLanguage((tag, s) {
        for (final status in BookingStatus.values) {
          expect(
            bookingStatusLabel(s, status),
            isNotEmpty,
            reason: '$tag: ${status.wireName}',
          );
        }
      });
    });

    test('statuses that mean different things read differently', () {
      // Not a blanket uniqueness check: completed and closed differ only in
      // whether our books are settled, and a customer who cancelled does not
      // need to be told they cancelled.
      forEachLanguage((tag, s) {
        final distinct = {
          BookingStatus.pendingPayment,
          BookingStatus.confirmed,
          BookingStatus.assigned,
          BookingStatus.washerEnRoute,
          BookingStatus.washerArrived,
          BookingStatus.inProgress,
          BookingStatus.completed,
          BookingStatus.cancelledByOps,
          BookingStatus.failedPayment,
        }.map((status) => bookingStatusLabel(s, status)).toSet();
        expect(distinct, hasLength(9), reason: tag);
      });
    });

    test('the two languages actually differ', () {
      // A key present in hi but copied from en is the failure that looks like
      // success: the app renders, and renders English.
      expect(
        bookingStatusLabel(catalogues['hi']!, BookingStatus.washerEnRoute),
        isNot(
          bookingStatusLabel(catalogues['en']!, BookingStatus.washerEnRoute),
        ),
      );
    });
  });

  group('cancellation reason', () {
    test('every reason has a sentence, including the unknown one', () {
      forEachLanguage((tag, s) {
        for (final reason in [...CancellationReason.values, null]) {
          expect(
            cancelReasonLabel(s, reason),
            isNotEmpty,
            reason: '$tag: ${reason?.wireName ?? 'null'}',
          );
        }
      });
    });

    test('each tier says something different', () {
      // The whole point is that a customer knows why they are being charged.
      forEachLanguage((tag, s) {
        final sentences = CancellationReason.values
            .map((reason) => cancelReasonLabel(s, reason))
            .toSet();
        expect(
          sentences,
          hasLength(CancellationReason.values.length),
          reason: tag,
        );
      });
    });
  });

  group('support ticket status', () {
    test('every known status has a label', () {
      forEachLanguage((tag, s) {
        for (final status in ['open', 'pending', 'resolved', 'closed']) {
          expect(
            ticketStatusLabel(s, status),
            isNotEmpty,
            reason: '$tag: $status',
          );
          expect(
            ticketStatusLabel(s, status),
            isNot(status),
            reason: '$tag: $status',
          );
        }
      });
    });

    test('an unknown status shows itself rather than hiding', () {
      // Support statuses are added server-side. A raw word a customer can
      // quote to us beats a label that hides which one it was.
      expect(ticketStatusLabel(catalogues['en']!, 'escalated'), 'escalated');
    });
  });

  group('service duration', () {
    test('reads as minutes, hours, or both', () {
      final s = catalogues['en']!;
      expect(serviceDuration(s, 45), '45 min');
      expect(serviceDuration(s, 120), '2 hr');
      expect(serviceDuration(s, 150), '2 hr 30 min');
      expect(serviceDuration(s, 1), '1 min');
      expect(serviceDuration(s, 60), '1 hr');
    });

    test('the units are translated, not just the numbers', () {
      final hi = catalogues['hi']!;
      expect(serviceDuration(hi, 45), contains('मिनट'));
      expect(serviceDuration(hi, 150), contains('घंटे'));
      expect(serviceDuration(hi, 45), isNot(contains('min')));
    });
  });
}
