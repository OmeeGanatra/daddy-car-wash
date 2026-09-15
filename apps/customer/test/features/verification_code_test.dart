import 'package:customer/features/bookings/tracking_screen.dart';
import 'package:dcw_core/dcw_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../harness.dart';
import 'tracking_test.dart' show booking;

/// The six digits a washer cannot start or finish a job without.
///
/// `app.rotate_and_get_booking_code` was written, granted, commented "the
/// customer reads their own code" and covered by pgTAP — and had no caller
/// outside those tests. Both apps' copy referred to a code neither app ever
/// showed. See DECISIONS.md D139.
void main() {
  late TestDeps deps;

  tearDown(() => deps.dispose());

  Future<void> pump(WidgetTester tester, BookingStatus status) async {
    deps = TestDeps(profile: completeProfile());
    deps.bookings.seed(booking(status: status));
    await tester.pumpWidget(
      harness(const TrackingScreen(bookingId: 'b1'), deps: deps),
    );
    await deps.signIn(tester);
    await tester.pumpAndSettle();
  }

  /// The digits on screen, or null when no code is shown.
  String? shownCode(WidgetTester tester) {
    final codes = tester
        .widgetList<SelectableText>(find.byType(SelectableText))
        .map((t) => t.data)
        .whereType<String>()
        .where((t) => RegExp(r'^\d{6}$').hasMatch(t));
    return codes.isEmpty ? null : codes.first;
  }

  group('when the washer is waiting for it', () {
    testWidgets('an arrived washer gets a start code', (tester) async {
      await pump(tester, BookingStatus.washerArrived);

      expect(find.text('Your start code'), findsOneWidget);
      expect(shownCode(tester), isNotNull);
      expect(deps.bookings.codesIssued.single.$2, BookingCodePhase.start);
    });

    testWidgets('a wash in progress gets a finish code', (tester) async {
      // The washer needs a second code to close the job, and the screen used
      // to say "we will let you know when it is done" — which told the
      // customer to do nothing while somebody waited at their car.
      await pump(tester, BookingStatus.inProgress);

      expect(find.text('Your finish code'), findsOneWidget);
      expect(deps.bookings.codesIssued.single.$2, BookingCodePhase.complete);
    });

    testWidgets('it says what to do with it', (tester) async {
      await pump(tester, BookingStatus.washerArrived);

      expect(find.text('Read it out to your washer.'), findsOneWidget);
    });
  });

  group('when nobody is waiting for it', () {
    // One test per status rather than a loop: pumping three trees inside one
    // testWidgets leaves the discarded scopes' Riverpod dispose timers
    // pending, and the failure that produces says nothing about codes.
    for (final status in [
      BookingStatus.confirmed,
      BookingStatus.assigned,
      BookingStatus.washerEnRoute,
    ]) {
      testWidgets('no code while ${status.wireName}', (tester) async {
        // Fetching rotates the code, so minting one early is pure waste — and
        // a code on screen while the washer is still driving is one the
        // customer can read to whoever knocks first.
        await pump(tester, status);

        expect(shownCode(tester), isNull);
        expect(deps.bookings.codesIssued, isEmpty);
      });
    }

    testWidgets('and none once the wash is over', (tester) async {
      await pump(tester, BookingStatus.completed);

      expect(shownCode(tester), isNull);
      expect(deps.bookings.codesIssued, isEmpty);
    });
  });

  group('the code holds still', () {
    testWidgets('a rebuild does not mint a new one', (tester) async {
      // Every call to the server rewrites the hash. A screen that refetched on
      // rebuild would change the number under a customer mid-sentence, and
      // invalidate the one the washer was just told.
      await pump(tester, BookingStatus.washerArrived);
      final first = shownCode(tester);

      await tester.pump();
      await tester.pumpAndSettle();

      expect(shownCode(tester), first);
      expect(deps.bookings.codesIssued, hasLength(1));
    });

    testWidgets('asking for another one replaces it', (tester) async {
      // Misheard across a driveway is the case this exists for.
      await pump(tester, BookingStatus.washerArrived);
      final first = shownCode(tester);

      await tester.tap(find.text('Show another code'));
      await tester.pumpAndSettle();

      expect(deps.bookings.codesIssued, hasLength(2));
      expect(shownCode(tester), isNot(first));
    });
  });

  testWidgets('a failure offers a way back rather than a blank card', (
    tester,
  ) async {
    await pump(tester, BookingStatus.washerArrived);
    expect(shownCode(tester), isNotNull);

    // Persistent rather than single-shot, and set after the first load:
    // nextFailure is consumed by whichever call reaches it first, and the
    // bookings list gets there before the card asks for a code.
    deps.bookings.persistentFailure = const NetworkFailure.offline();
    await tester.tap(find.text('Show another code'));
    await tester.pumpAndSettle();

    expect(shownCode(tester), isNull);
    // Not a blank card: a customer with a washer at the door needs to know
    // this is retryable, and the washer is watching them look at it.
    expect(find.textContaining('try again'), findsOneWidget);

    deps.bookings.persistentFailure = null;
  });
}
