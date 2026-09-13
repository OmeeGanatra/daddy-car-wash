import 'package:customer/features/booking/booking_controller.dart';
import 'package:customer/features/booking/booking_step_title.dart';
import 'package:customer/features/booking/service_duration.dart';
import 'package:customer/features/bookings/booking_status_label.dart';
import 'package:customer/features/bookings/cancel_reason_label.dart';
import 'package:customer/features/support/ticket_status_label.dart';
import 'package:customer/src/l10n/app_strings.dart';
import 'package:customer/src/l10n/app_strings_en.dart';
import 'package:customer/src/l10n/app_strings_hi.dart';
import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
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

  group('booking step titles', () {
    test('every step asks its question, in both languages', () {
      forEachLanguage((tag, s) {
        final asked = BookingStep.values.map((v) => bookingStepTitle(s, v));
        expect(
          asked.toSet(),
          hasLength(BookingStep.values.length),
          reason: tag,
        );
        expect(asked.every((t) => t.isNotEmpty), isTrue, reason: tag);
      });
    });

    test('the two languages actually differ', () {
      // All five translations were sitting in app_hi.arb while the funnel
      // returned English literals, so every header in a Hindi booking was in
      // English. Only comparing the two catalogues says so. See D135.
      for (final step in BookingStep.values) {
        expect(
          bookingStepTitle(catalogues['hi']!, step),
          isNot(bookingStepTitle(catalogues['en']!, step)),
          reason: step.name,
        );
      }
    });
  });

  group('price breakdown captions', () {
    // These compose exactly the way review_step.dart composes them: a bare
    // number off the quote, punctuated by the catalogue. Asserting the
    // finished string rather than the two halves is the point — the bug this
    // replaces was "GST @18%%", where each half was individually defensible.
    const quote = Quote(
      serviceId: 's',
      serviceName: 'Foam Wash',
      durationMinutes: 45,
      vehicleId: 'v',
      addressId: 'a',
      zoneId: 'z',
      zoneName: 'Zone 3',
      basePricePaise: Paise(59900),
      addonsPricePaise: Paise.zero,
      travelFeePaise: Paise(9900),
      surgeUpliftPaise: Paise(34900),
      discountPaise: Paise.zero,
      subtotalPaise: Paise(104700),
      gstPaise: Paise(18846),
      roundOffPaise: Paise(54),
      totalPaise: Paise(123600),
      surgeMultiplierBps: 15000,
      gstRateBps: 1800,
    );

    test('the GST line carries one percent sign', () {
      forEachLanguage((tag, s) {
        final line = s.gstAt(BasisPoints.asPercent(quote.gstRateBps));
        expect(line, contains('18'), reason: tag);
        expect('%'.allMatches(line), hasLength(1), reason: tag);
      });
    });

    test('the surge caption carries one multiplier sign', () {
      forEachLanguage((tag, s) {
        final caption = s.surgeAtPeak(
          BasisPoints.asMultiplier(quote.surgeMultiplierBps),
        );
        expect(caption, contains('1.5'), reason: tag);
        expect('x'.allMatches(caption), hasLength(1), reason: tag);
      });
    });

    test('reads as a customer expects in English', () {
      final s = catalogues['en']!;
      expect(s.gstAt(BasisPoints.asPercent(quote.gstRateBps)), 'GST @18%');
      expect(
        s.surgeAtPeak(BasisPoints.asMultiplier(quote.surgeMultiplierBps)),
        '1.5x peak',
      );
    });

    test('the word beside the multiplier is translated', () {
      // "peak" was hardcoded English inside the review step, and the booking
      // detail screen left it off entirely, so the same charge read two ways.
      final hi = catalogues['hi']!;
      expect(
        hi.surgeAtPeak(BasisPoints.asMultiplier(quote.surgeMultiplierBps)),
        isNot(contains('peak')),
      );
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
