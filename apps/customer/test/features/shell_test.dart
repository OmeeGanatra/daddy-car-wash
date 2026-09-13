import 'package:customer/app.dart';
import 'package:customer/features/home/home_screen.dart';
import 'package:customer/features/map/tracking_map.dart';
import 'package:customer/router/app_router.dart';
import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../harness.dart';
import 'tracking_test.dart' show booking;

/// The signed-in app, driven through its real router.
///
/// The whole point of a shell is what happens *between* screens — that a tab
/// keeps its place, that a flow covers the bar — and none of that exists in a
/// screen pumped on its own.
void main() {
  late TestDeps deps;

  tearDown(() async {
    await deps.tracking.dispose();
    deps.dispose();
  });

  Future<void> open(
    WidgetTester tester, {
    List<Booking> seed = const [],
    double textScale = 1.0,
  }) async {
    deps = TestDeps(profile: completeProfile());
    seed.forEach(deps.bookings.seed);
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
        child: UncontrolledProviderScope(
          container: deps.containerWith([
            // The carousel is not what these tests are about.
            hasSeenOnboardingProvider.overrideWith(_Seen.new),
            trackingMapBuilderProvider.overrideWithValue(null),
          ]),
          child: const CustomerApp(),
        ),
      ),
    );
    await deps.signIn(tester);
    await tester.pumpAndSettle();
  }

  group('the bottom bar', () {
    testWidgets('offers three places to be', (tester) async {
      // Three rather than five: a bar is a promise that the app has a small
      // number of top-level things in it.
      await open(tester);

      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Bookings'), findsOneWidget);
      expect(find.text('Account'), findsOneWidget);
    });

    testWidgets('switches tabs', (tester) async {
      await open(tester);

      await tester.tap(find.text('Account'));
      await tester.pumpAndSettle();

      expect(find.text('Your account'), findsOneWidget);
      expect(find.text('Your vehicles'), findsOneWidget);
    });

    testWidgets('a tab keeps its place while another is looked at', (
      tester,
    ) async {
      // Switching away and back must not throw away the booking that was open,
      // which is the entire reason each branch has its own navigator.
      await open(tester, seed: [booking()]);

      await tester.tap(find.text('Bookings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('DCW-2609-0001'));
      await tester.pumpAndSettle();
      expect(find.text('Your booking'), findsOneWidget);

      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bookings'));
      await tester.pumpAndSettle();

      expect(find.text('Your booking'), findsOneWidget);
    });

    testWidgets('tapping the current tab returns to its root', (tester) async {
      await open(tester, seed: [booking()]);

      await tester.tap(find.text('Bookings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('DCW-2609-0001'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Bookings'));
      await tester.pumpAndSettle();

      expect(find.text('Your booking'), findsNothing);
      expect(find.text('Your bookings'), findsOneWidget);
    });

    testWidgets('the booking funnel covers it', (tester) async {
      // A funnel with a tab bar under it invites somebody to wander off
      // halfway through and lose the draft.
      await open(tester);

      await tester.tap(find.text('Book a wash'));
      await tester.pumpAndSettle();

      expect(find.text('Home'), findsNothing);
      expect(find.text('Account'), findsNothing);
    });
  });

  group('home', () {
    testWidgets('says there is nothing booked, when there is not', (
      tester,
    ) async {
      await open(tester);

      expect(find.text('No wash booked'), findsOneWidget);
      expect(find.text('Book a wash'), findsOneWidget);
    });

    testWidgets('leads with the next wash', (tester) async {
      await open(tester, seed: [booking()]);

      expect(find.text('Your next wash'), findsOneWidget);
      expect(find.text('On the way'), findsOneWidget);
      expect(find.text('No wash booked'), findsNothing);
    });

    testWidgets('a finished wash is not the next one', (tester) async {
      await open(tester, seed: [booking(status: BookingStatus.completed)]);

      expect(find.text('No wash booked'), findsOneWidget);
    });

    testWidgets('the greeting is the catalogue, not a literal', (tester) async {
      // It was '${me.fullName}' inline for months, beside a homeGreeting key
      // that was already translated.
      await open(tester);

      expect(find.textContaining('Asha Menon'), findsOneWidget);
    });
  });

  group('at 200% text scale', () {
    // The bar is 56 high with a one-word label under a glyph, which is the
    // shape most likely to overflow when somebody turns text up.
    testWidgets('the bar and home survive it', (tester) async {
      await open(tester, seed: [booking()], textScale: 2);

      expect(tester.takeException(), isNull);
    });

    testWidgets('so does the account tab', (tester) async {
      await open(tester, textScale: 2);
      await tester.tap(find.text('Account'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });
  });

  group('picking the next wash', () {
    Booking at(
      DateTime when, {
      BookingStatus status = BookingStatus.confirmed,
    }) => booking(status: status).copyWith(scheduledStart: when);

    test('is the soonest one still to come', () {
      final soon = at(DateTime.utc(2026, 9, 20));
      final later = at(DateTime.utc(2026, 9, 25));
      expect(nextWash([later, soon]), soon);
    });

    test('ignores everything that has already happened', () {
      expect(
        nextWash([
          at(DateTime.utc(2026, 9, 20), status: BookingStatus.completed),
          at(DateTime.utc(2026, 9, 21), status: BookingStatus.cancelledByOps),
        ]),
        isNull,
      );
    });

    test('an empty list has no next wash', () {
      expect(nextWash(const []), isNull);
    });

    test('a draft is not a wash anybody booked', () {
      // A funnel somebody walked away from. It has a slot and a price and no
      // agreement, and it was being announced as "your next wash".
      expect(
        nextWash([at(DateTime.utc(2026, 9, 20), status: BookingStatus.draft)]),
        isNull,
      );
    });

    test('a wash already under way beats one tomorrow', () {
      final now = at(
        DateTime.utc(2026, 9, 20, 9),
        status: BookingStatus.inProgress,
      );
      final tomorrow = at(DateTime.utc(2026, 9, 21));
      expect(nextWash([tomorrow, now]), now);
    });

    test('a failed payment still counts — it is how they pay', () {
      final failed = at(
        DateTime.utc(2026, 9, 20),
        status: BookingStatus.failedPayment,
      );
      expect(nextWash([failed]), failed);
    });
  });
}

class _Seen extends HasSeenOnboarding {
  @override
  bool build() => true;
}
