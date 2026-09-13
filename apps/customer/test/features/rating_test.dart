import 'package:customer/features/bookings/booking_detail_screen.dart';
import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../harness.dart';

Booking booking({
  BookingStatus status = BookingStatus.completed,
  int? rating,
}) => Booking(
  id: 'b1',
  bookingCode: 'DCW-2609-0001',
  status: status,
  scheduledStart: DateTime.utc(2026, 9, 20, 4, 30),
  scheduledEnd: DateTime.utc(2026, 9, 20, 5, 30),
  paymentMode: PaymentMode.online,
  paymentStatus: PaymentStatus.paid,
  basePricePaise: const Paise(99000),
  addonsPricePaise: Paise.zero,
  travelFeePaise: const Paise(5000),
  surgeUpliftPaise: Paise.zero,
  discountPaise: Paise.zero,
  subtotalPaise: const Paise(104000),
  gstPaise: const Paise(18720),
  roundOffPaise: const Paise(80),
  totalPaise: const Paise(123600),
  surgeMultiplierBps: 10000,
  gstRateBps: 1800,
  serviceName: 'Premium Wash',
  vehicleLabel: 'Honda City',
  washerName: 'Ravi',
  rating: rating,
);

void main() {
  late TestDeps deps;

  tearDown(() async {
    await deps.tracking.dispose();
    deps.dispose();
  });

  Future<void> pump(WidgetTester tester, {required Booking on}) async {
    deps = TestDeps(profile: completeProfile());
    deps.bookings.seed(on);
    await tester.pumpWidget(
      harness(const BookingDetailScreen(bookingId: 'b1'), deps: deps),
    );
    await deps.signIn(tester);
    await tester.pumpAndSettle();
  }

  Future<void> openSheet(WidgetTester tester) async {
    await tester.ensureVisible(find.text('Rate this wash'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rate this wash'));
    await tester.pumpAndSettle();
  }

  group('when rating is offered', () {
    testWidgets('on a finished wash that has not been rated', (tester) async {
      await pump(tester, on: booking());
      expect(find.text('Rate this wash'), findsOneWidget);
    });

    testWidgets('not on a wash still in progress', (tester) async {
      // A star row on a booking that cannot be rated is a button that exists
      // to say no.
      await pump(tester, on: booking(status: BookingStatus.inProgress));
      expect(find.text('Rate this wash'), findsNothing);
    });

    testWidgets('not once it has been rated', (tester) async {
      await pump(tester, on: booking(rating: 4));
      expect(find.text('Rate this wash'), findsNothing);
      expect(find.text('You rated this wash'), findsOneWidget);
    });
  });

  group('the sheet', () {
    testWidgets('says up front that a rating is final', (tester) async {
      await pump(tester, on: booking());
      await openSheet(tester);

      expect(find.text('How was the wash?'), findsOneWidget);
      expect(find.text('You can rate a wash once.'), findsOneWidget);
      expect(find.text('Ravi will see this.'), findsOneWidget);
    });

    testWidgets('cannot be sent without stars', (tester) async {
      await pump(tester, on: booking());
      await openSheet(tester);

      expect(
        tester
            .widget<DcwButton>(find.widgetWithText(DcwButton, 'Send rating'))
            .onPressed,
        isNull,
      );
    });

    testWidgets('sends the stars and the comment', (tester) async {
      await pump(tester, on: booking());
      await openSheet(tester);

      await tester.tap(find.bySemanticsLabel('4 stars'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(EditableText).first, 'Good job');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Send rating'));
      await tester.pumpAndSettle();

      expect(deps.bookings.ratings, [('b1', 4, 'Good job')]);
      expect(find.text('How was the wash?'), findsNothing);
    });

    testWidgets('an empty comment is sent as nothing, not as ""', (
      tester,
    ) async {
      await pump(tester, on: booking());
      await openSheet(tester);

      await tester.tap(find.bySemanticsLabel('5 stars'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Send rating'));
      await tester.pumpAndSettle();

      expect(deps.bookings.ratings.single.$3, isNull);
    });

    testWidgets("a second attempt is refused in the customer's words", (
      tester,
    ) async {
      await pump(tester, on: booking());
      await openSheet(tester);
      deps.bookings.nextFailure = const ConflictFailure.illegalTransition();

      await tester.tap(find.bySemanticsLabel('3 stars'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Send rating'));
      await tester.pumpAndSettle();

      expect(find.text('This wash has already been rated.'), findsOneWidget);
      // Still open, so the customer is not left wondering whether it went.
      expect(find.text('How was the wash?'), findsOneWidget);
    });

    testWidgets('a network failure says so and keeps the stars', (
      tester,
    ) async {
      await pump(tester, on: booking());
      await openSheet(tester);
      deps.bookings.nextFailure = const NetworkFailure.offline();

      await tester.tap(find.bySemanticsLabel('5 stars'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Send rating'));
      await tester.pumpAndSettle();

      expect(
        find.text('No connection. Try again in a moment.'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<DcwButton>(find.widgetWithText(DcwButton, 'Send rating'))
            .onPressed,
        isNotNull,
      );
    });
  });
}
