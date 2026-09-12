import 'package:customer/features/bookings/tracking_screen.dart';
import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:flutter_test/flutter_test.dart';

import '../harness.dart';

Booking booking({
  BookingStatus status = BookingStatus.washerEnRoute,
  String? washerName = 'Ravi',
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
  washerName: washerName,
);

WasherPosition fix({int? metres = 1500, Duration age = Duration.zero}) =>
    WasherPosition(
      location: const LatLng(latitude: 19.05, longitude: 72.85),
      recordedAt: DateTime.now().toUtc().subtract(age),
      distanceMetres: metres,
    );

void main() {
  late TestDeps deps;

  tearDown(() async {
    await deps.tracking.dispose();
    deps.dispose();
  });

  Future<void> pump(
    WidgetTester tester, {
    required Booking on,
    WasherPosition? at,
    double textScale = 1.0,
  }) async {
    deps = TestDeps(profile: completeProfile());
    deps.bookings.seed(on);
    if (at != null) deps.tracking.seed(on.id, at);
    await tester.pumpWidget(
      harness(
        const TrackingScreen(bookingId: 'b1'),
        deps: deps,
        textScale: textScale,
      ),
    );
    await deps.signIn(tester);
    await tester.pumpAndSettle();
  }

  group('the headline answers "how long"', () {
    testWidgets('an ETA once a position is known', (tester) async {
      await pump(tester, on: booking(), at: fix());

      expect(find.text('About 5 minutes away'), findsOneWidget);
      expect(find.text('1.5 km away'), findsOneWidget);
    });

    testWidgets('metres, not a fraction of a kilometre, when close', (
      tester,
    ) async {
      await pump(tester, on: booking(), at: fix(metres: 450));
      expect(find.text('450 m away'), findsOneWidget);
    });

    testWidgets('"arriving now" rather than a one-minute countdown', (
      tester,
    ) async {
      // Counting down the last two hundred metres is worse than saying the
      // thing that is actually true.
      await pump(tester, on: booking(), at: fix(metres: 120));
      expect(find.text('Arriving now'), findsOneWidget);
    });

    testWidgets('says so honestly when there is no position yet', (
      tester,
    ) async {
      await pump(tester, on: booking());
      // "On the way" is also a timeline step, so the headline is identified by
      // the sentence under it rather than by a string both can produce.
      expect(find.textContaining('Waiting for'), findsOneWidget);
      expect(find.textContaining('minutes away'), findsNothing);
    });

    testWidgets('admits when the last fix is stale', (tester) async {
      // A confident dot on a washer whose phone lost signal has the customer
      // conclude they stopped moving. Saying "last seen" is the truth.
      await pump(
        tester,
        on: booking(),
        at: fix(age: const Duration(minutes: 5)),
      );

      expect(find.textContaining('Last seen 5 min ago'), findsOneWidget);
      expect(find.textContaining('signal may have dropped'), findsOneWidget);
      expect(find.textContaining('minutes away'), findsNothing);
    });
  });

  group('the timeline', () {
    testWidgets('marks the step the job is on and everything before it', (
      tester,
    ) async {
      // Semantics are off by default in tests, and these labels are the whole
      // point of the timeline for anyone using a screen reader — a row of
      // ticks conveys nothing without them.
      // Disposed inside the body: the binding verifies no handle is live at
      // the end of the test, and that check runs before any tearDown.
      final semantics = tester.ensureSemantics();

      await pump(tester, on: booking(status: BookingStatus.washerArrived));

      expect(find.text('Booked'), findsOneWidget);
      expect(find.text('Arrived'), findsOneWidget);
      expect(find.bySemanticsLabel('Booked, done'), findsOneWidget);
      expect(find.bySemanticsLabel('Arrived, done'), findsOneWidget);
      expect(find.bySemanticsLabel('Washing, not yet'), findsOneWidget);
      expect(find.bySemanticsLabel('Done, not yet'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('marks nothing for a cancelled booking', (tester) async {
      // Every step ticked on a booking that never happened would be a lie
      // told in the calmest possible way.
      final semantics = tester.ensureSemantics();

      await pump(
        tester,
        on: booking(status: BookingStatus.cancelledByCustomer),
      );

      expect(find.bySemanticsLabel('Booked, not yet'), findsOneWidget);
      expect(find.bySemanticsLabel('Booked, done'), findsNothing);
      semantics.dispose();
    });
  });

  group('the washer', () {
    testWidgets('is named once assigned', (tester) async {
      await pump(tester, on: booking());
      expect(find.text('Ravi'), findsOneWidget);
      expect(find.text('Your washer'), findsOneWidget);
    });

    testWidgets('is not invented before assignment', (tester) async {
      await pump(
        tester,
        on: booking(status: BookingStatus.confirmed, washerName: null),
      );
      expect(find.text('Your washer'), findsNothing);
    });
  });

  testWidgets('a live position pushes a new ETA without a refresh', (
    tester,
  ) async {
    await pump(tester, on: booking(), at: fix(metres: 3000));
    expect(find.text('About 10 minutes away'), findsOneWidget);

    deps.tracking.seed('b1', fix(metres: 600));
    await tester.pumpAndSettle();

    expect(find.text('About 2 minutes away'), findsOneWidget);
  });

  testWidgets('survives 200% text scale', (tester) async {
    await pump(tester, on: booking(), at: fix(), textScale: 2);
    expect(tester.takeException(), isNull);
  });
}
