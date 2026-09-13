import 'package:customer/features/bookings/booking_detail_screen.dart';
import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../harness.dart';

Booking booking({
  BookingStatus status = BookingStatus.confirmed,
  String? zoneId = 'z1',
}) => Booking(
  id: 'b1',
  bookingCode: 'DCW-2609-0001',
  status: status,
  zoneId: zoneId,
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
);

BookingSlot slot({
  required String id,
  int dayOffset = 3,
  String startTime = '10:00',
  int capacity = 5,
  int booked = 0,
}) {
  final date = Ist.now().add(Duration(days: dayOffset));
  return BookingSlot(
    id: id,
    slotDate: DateTime(date.year, date.month, date.day),
    startTime: startTime,
    endTime: '11:00',
    capacity: capacity,
    bookedCount: booked,
  );
}

void main() {
  late TestDeps deps;

  tearDown(() async {
    await deps.tracking.dispose();
    deps.dispose();
  });

  Future<void> pump(
    WidgetTester tester, {
    required Booking on,
    List<BookingSlot> slots = const [],
  }) async {
    deps = TestDeps(profile: completeProfile());
    deps.bookings.seed(on);
    slots.forEach(deps.bookings.seedSlot);
    await tester.pumpWidget(
      harness(const BookingDetailScreen(bookingId: 'b1'), deps: deps),
    );
    await deps.signIn(tester);
    await tester.pumpAndSettle();
  }

  Future<void> openSheet(WidgetTester tester) async {
    await tester.ensureVisible(find.text('Move to another time'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Move to another time'));
    await tester.pumpAndSettle();
  }

  group('when moving is offered', () {
    testWidgets('on a confirmed booking', (tester) async {
      await pump(tester, on: booking());
      expect(find.text('Move to another time'), findsOneWidget);
    });

    testWidgets('not once a washer is on the way', (tester) async {
      // The server refuses it, and a button that will be refused reads as the
      // app being broken rather than the rule existing.
      await pump(tester, on: booking(status: BookingStatus.washerEnRoute));
      expect(find.text('Move to another time'), findsNothing);
    });

    testWidgets('not on a finished wash', (tester) async {
      await pump(tester, on: booking(status: BookingStatus.completed));
      expect(find.text('Move to another time'), findsNothing);
    });
  });

  group('the sheet', () {
    testWidgets('states the terms before anything is picked', (tester) async {
      await pump(
        tester,
        on: booking(),
        slots: [slot(id: 's1')],
      );
      await openSheet(tester);

      expect(find.text('Move this wash'), findsOneWidget);
      expect(
        find.textContaining('You keep the same price and the same booking'),
        findsOneWidget,
      );
      expect(find.textContaining('One move per booking'), findsOneWidget);
    });

    testWidgets('cannot be submitted without picking a time', (tester) async {
      await pump(
        tester,
        on: booking(),
        slots: [slot(id: 's1')],
      );
      await openSheet(tester);

      expect(
        tester
            .widget<DcwButton>(
              find.widgetWithText(DcwButton, 'Move to this time'),
            )
            .onPressed,
        isNull,
      );
    });

    testWidgets('moves the booking to the chosen slot', (tester) async {
      await pump(
        tester,
        on: booking(),
        slots: [
          slot(id: 's1'),
          slot(id: 's2', dayOffset: 4),
        ],
      );
      await openSheet(tester);

      await tester.tap(find.textContaining('10:00').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Move to this time'));
      await tester.pumpAndSettle();

      expect(deps.bookings.rescheduled, hasLength(1));
      expect(deps.bookings.rescheduled.single.$1, 'b1');
      expect(find.text('Move this wash'), findsNothing);
    });

    testWidgets('a refusal explains the three things it could be', (
      tester,
    ) async {
      // Full, dearer, or already moved. The customer cannot tell which from
      // the slot list, so all three are named.
      await pump(
        tester,
        on: booking(),
        slots: [slot(id: 's1')],
      );
      await openSheet(tester);
      deps.bookings.nextFailure = const ConflictFailure.illegalTransition();

      await tester.tap(find.textContaining('10:00').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Move to this time'));
      await tester.pumpAndSettle();

      expect(find.textContaining('may be full'), findsOneWidget);
      expect(find.textContaining('cost more than you paid'), findsOneWidget);
      expect(
        find.textContaining('already have been moved once'),
        findsOneWidget,
      );
    });

    testWidgets('a network failure promises nothing changed', (tester) async {
      await pump(
        tester,
        on: booking(),
        slots: [slot(id: 's1')],
      );
      await openSheet(tester);
      deps.bookings.nextFailure = const NetworkFailure.offline();

      await tester.tap(find.textContaining('10:00').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Move to this time'));
      await tester.pumpAndSettle();

      expect(
        find.text('No connection. Nothing was changed.'),
        findsOneWidget,
      );
    });

    testWidgets('a full slot is shown, disabled, rather than hidden', (
      tester,
    ) async {
      // Someone who remembers a 10am slot existing should see why it is not
      // offered, not wonder whether the app forgot it.
      await pump(
        tester,
        on: booking(),
        slots: [slot(id: 's1', capacity: 2, booked: 2)],
      );
      await openSheet(tester);

      expect(find.textContaining('10:00'), findsWidgets);
      await tester.tap(find.textContaining('10:00').last);
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<DcwButton>(
              find.widgetWithText(DcwButton, 'Move to this time'),
            )
            .onPressed,
        isNull,
      );
    });
  });
}
