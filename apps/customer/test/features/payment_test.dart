import 'package:customer/features/booking/booking_controller.dart';
import 'package:customer/features/booking/steps/review_step.dart';
import 'package:customer/features/bookings/booking_detail_screen.dart';
import 'package:customer/features/payment/checkout.dart';
import 'package:customer/features/payment/payment_controller.dart';
import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../harness.dart';
import 'tracking_test.dart' show booking;

void main() {
  late TestDeps deps;

  tearDown(() async {
    await deps.tracking.dispose();
    deps.dispose();
  });

  /// A checkout that always answers [result], recording what it was asked to
  /// take money for.
  ({CheckoutLauncher launch, List<PaymentOrder> opened}) checkout(
    CheckoutResult result,
  ) {
    final opened = <PaymentOrder>[];
    return (
      launch: (order) async {
        opened.add(order);
        return result;
      },
      opened: opened,
    );
  }

  const outcome = CheckoutOutcome(
    paymentId: 'pay_1',
    signature: 'sig_1',
    method: 'upi',
  );

  Future<void> open(
    WidgetTester tester, {
    required BookingStatus status,
    CheckoutLauncher? launch,
    double textScale = 1.0,
  }) async {
    deps = TestDeps(profile: completeProfile());
    deps.bookings.seed(booking(status: status));
    await tester.pumpWidget(
      harness(
        const BookingDetailScreen(bookingId: 'b1'),
        deps: deps,
        textScale: textScale,
        extraOverrides: [checkoutLauncherProvider.overrideWithValue(launch)],
      ),
    );
    await deps.signIn(tester);
    await tester.pumpAndSettle();
  }

  group('the controller', () {
    /// Runs one payment attempt against the fakes and returns where it landed.
    ///
    /// A plain test rather than a widget one: autoDispose schedules its
    /// teardown on a timer, and under `testWidgets`' fake clock that timer is
    /// still pending when the test ends.
    Future<PaymentProgress> attempt({
      required CheckoutResult result,
      BookingStatus after = BookingStatus.confirmed,
      DcwFailure? startFailure,
      DcwFailure? confirmFailure,
    }) async {
      deps = TestDeps(profile: completeProfile());
      deps.payments
        ..startFailure = startFailure
        ..confirmFailure = confirmFailure
        ..statusAfterConfirm = after;
      final container = deps.container;
      await container
          .read(paymentControllerProvider('b1').notifier)
          .pay(checkout(result).launch);
      return container.read(paymentControllerProvider('b1'));
    }

    test('a paid checkout is reported and settles the booking', () async {
      final progress = await attempt(
        result: const CheckoutSucceeded(outcome),
      );

      expect(progress, isA<PaymentSettled>());
      expect((progress as PaymentSettled).isConfirmed, isTrue);
      expect(deps.payments.confirmed.single.paymentId, 'pay_1');
    });

    test('the order the server made is the one handed to checkout', () async {
      // Nothing client-side names an amount. A customer who could would pay a
      // rupee for a full detail.
      deps = TestDeps(profile: completeProfile());
      final seen = checkout(const CheckoutSucceeded(outcome));
      await deps.container
          .read(paymentControllerProvider('b1').notifier)
          .pay(seen.launch);

      expect(seen.opened.single.orderId, deps.payments.orders.single.orderId);
      expect(seen.opened.single.amount, const Paise(123600));
    });

    test('a payment the webhook has not settled says so', () async {
      // The webhook is what moves a booking and it takes seconds or minutes.
      // Reporting "confirmed" here and rendering "Awaiting payment" underneath
      // reads as a bug.
      final progress = await attempt(
        result: const CheckoutSucceeded(outcome),
        after: BookingStatus.pendingPayment,
      );

      expect((progress as PaymentSettled).isConfirmed, isFalse);
    });

    test('closing the checkout is not a failure', () async {
      // Being told "payment failed" for a sheet they closed is what makes
      // somebody ring to ask whether they were charged.
      final progress = await attempt(
        result: const CheckoutDismissed(),
      );

      expect(progress, isA<PaymentStopped>());
      expect((progress as PaymentStopped).wasDismissed, isTrue);
      expect(deps.payments.confirmed, isEmpty);
    });

    test('a refused payment is never reported to the server', () async {
      final progress = await attempt(
        result: const CheckoutRefused('BAD_CARD'),
      );

      expect((progress as PaymentStopped).failure, isA<PaymentFailure>());
      expect(deps.payments.confirmed, isEmpty);
    });

    test('a checkout is never opened if the order failed', () async {
      deps = TestDeps(profile: completeProfile());
      deps.payments.startFailure = const NetworkFailure.offline();
      final seen = checkout(const CheckoutSucceeded(outcome));
      await deps.container
          .read(paymentControllerProvider('b1').notifier)
          .pay(seen.launch);

      expect(seen.opened, isEmpty);
      expect(
        deps.container.read(paymentControllerProvider('b1')),
        isA<PaymentStopped>(),
      );
    });

    test('a confirmation that fails keeps the money visible', () async {
      // The payment is real whatever this call did. Reporting it as settled
      // would be a lie and reporting nothing would be worse.
      final progress = await attempt(
        result: const CheckoutSucceeded(outcome),
        confirmFailure: const PaymentFailure.verificationFailed(),
      );

      expect(
        (progress as PaymentStopped).failure,
        isA<PaymentFailure>().having(
          (f) => f.code,
          'code',
          'payment.verification_failed',
        ),
      );
    });
  });

  group('the booking screen', () {
    testWidgets('offers to pay a booking that is awaiting payment', (
      tester,
    ) async {
      await open(
        tester,
        status: BookingStatus.pendingPayment,
        launch: checkout(const CheckoutSucceeded(outcome)).launch,
      );

      expect(find.text('Pay now'), findsOneWidget);
    });

    testWidgets('says try again after a failed payment', (tester) async {
      await open(
        tester,
        status: BookingStatus.failedPayment,
        launch: checkout(const CheckoutSucceeded(outcome)).launch,
      );

      expect(find.text('Try paying again'), findsOneWidget);
    });

    testWidgets('offers nothing on a booking that is already paid', (
      tester,
    ) async {
      // A pay button under a paid booking is how somebody pays twice.
      await open(
        tester,
        status: BookingStatus.confirmed,
        launch: checkout(const CheckoutSucceeded(outcome)).launch,
      );

      expect(find.text('Pay now'), findsNothing);
    });

    testWidgets('explains itself when this build cannot take payments', (
      tester,
    ) async {
      // Rare — it takes a downgrade, or a booking made elsewhere — but a dead
      // button is worse than a sentence.
      await open(tester, status: BookingStatus.pendingPayment);

      expect(find.text('Pay now'), findsNothing);
      expect(find.textContaining('cannot take this payment'), findsOneWidget);
    });

    testWidgets('paying replaces the button rather than leaving it', (
      tester,
    ) async {
      await open(
        tester,
        status: BookingStatus.pendingPayment,
        launch: checkout(const CheckoutSucceeded(outcome)).launch,
      );
      await tester.tap(find.text('Pay now'));
      await tester.pumpAndSettle();

      expect(find.text('Pay now'), findsNothing);
    });

    testWidgets('a closed checkout leaves the button and says nothing', (
      tester,
    ) async {
      await open(
        tester,
        status: BookingStatus.pendingPayment,
        launch: checkout(const CheckoutDismissed()).launch,
      );
      await tester.tap(find.text('Pay now'));
      await tester.pumpAndSettle();

      expect(find.text('Pay now'), findsOneWidget);
      expect(find.textContaining('did not go through'), findsNothing);
    });

    testWidgets('survives 200% text scale with a refusal showing', (
      tester,
    ) async {
      // The refusal adds a line above the button, which is the state most
      // likely to overflow.
      await open(
        tester,
        status: BookingStatus.pendingPayment,
        launch: checkout(const CheckoutRefused()).launch,
        textScale: 2,
      );
      // At this scale the button is below the fold, and a scroll view does
      // not build what it has not scrolled to.
      await tester.scrollUntilVisible(find.text('Pay now'), 200);
      await tester.tap(find.text('Pay now'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    testWidgets('a refused payment says so, and offers another go', (
      tester,
    ) async {
      await open(
        tester,
        status: BookingStatus.pendingPayment,
        launch: checkout(const CheckoutRefused()).launch,
      );
      await tester.tap(find.text('Pay now'));
      await tester.pumpAndSettle();

      expect(find.textContaining('did not go through'), findsOneWidget);
      expect(find.text('Pay now'), findsOneWidget);
    });
  });

  group('the funnel', () {
    /// A complete draft sitting on the review step, priced.
    Future<void> review(
      WidgetTester tester, {
      CheckoutLauncher? launch,
      bool routed = false,
    }) async {
      deps = TestDeps(profile: completeProfile());
      deps.bookings.quoteResult = const Quote(
        serviceId: 's1',
        serviceName: 'Express Wash',
        durationMinutes: 45,
        vehicleId: 'v1',
        addressId: 'a1',
        zoneId: 'z1',
        zoneName: 'Bandra',
        basePricePaise: Paise(99000),
        addonsPricePaise: Paise.zero,
        travelFeePaise: Paise(5000),
        surgeUpliftPaise: Paise.zero,
        discountPaise: Paise.zero,
        subtotalPaise: Paise(104000),
        gstPaise: Paise(18720),
        roundOffPaise: Paise(80),
        totalPaise: Paise(123600),
        surgeMultiplierBps: 10000,
        gstRateBps: 1800,
      );
      final overrides = [
        checkoutLauncherProvider.overrideWithValue(launch),
        currentQuoteProvider.overrideWith(
          (ref) async => deps.bookings.quoteResult,
        ),
      ];
      // The review step renders the draft, so it has to be a finished one.
      // Seeded through the same container the tree will use.
      deps.containerWith(overrides).read(bookingControllerProvider.notifier)
        ..chooseVehicle(
          const Vehicle(
            id: 'v1',
            userId: 'u1',
            make: 'Honda',
            model: 'City',
            registrationNo: 'MH01AB1234',
            vehicleClass: VehicleClass.sedan,
          ),
        )
        ..chooseService(
          const ServiceOffering(
            id: 's1',
            name: 'Express Wash',
            slug: 'express',
            durationMinutes: 45,
            basePrice: Paise(99000),
          ),
        )
        ..chooseAddress(
          const Address(
            id: 'a1',
            userId: 'u1',
            line1: '12 Hill Road',
            city: 'Mumbai',
            state: 'MH',
            pincode: '400050',
            location: LatLng(latitude: 19.05, longitude: 72.83),
          ),
        )
        ..chooseSlot(
          BookingSlot(
            id: 'sl1',
            slotDate: DateTime.utc(2026, 10, 5),
            startTime: '10:00',
            endTime: '11:00',
            capacity: 4,
            bookedCount: 0,
          ),
        );
      // A funnel page, not a screen: the Scaffold it normally sits inside
      // belongs to BookingFunnelScreen. Confirming navigates, so the test that
      // confirms needs a router around it.
      const page = Scaffold(body: ReviewStep());
      await tester.pumpWidget(
        routed
            ? routedHarness(
                page,
                deps: deps,
                extraOverrides: overrides,
                stubDestinations: const {'/bookings/:id': 'Booking'},
              )
            : harness(page, deps: deps, extraOverrides: overrides),
      );
      await deps.signIn(tester);
      await tester.pumpAndSettle();
      // The payment section is below the fold, and a ListView only builds the
      // children it can see.
      await tester.drag(find.byType(ListView), const Offset(0, -600));
      await tester.pumpAndSettle();
    }

    testWidgets('offers a payment choice only when one can be honoured', (
      tester,
    ) async {
      // A build with no checkout that still offered "Pay online" would leave
      // the customer with a wash booked and no way to finish paying for it.
      await review(tester);

      expect(find.text('How would you like to pay?'), findsNothing);
      expect(find.text('Pay online'), findsNothing);
      expect(find.textContaining('Confirm'), findsOneWidget);
    });

    testWidgets('and offers both when it can', (tester) async {
      await review(
        tester,
        launch: (order) async => const CheckoutDismissed(),
      );

      expect(find.text('How would you like to pay?'), findsOneWidget);
      expect(find.text('Pay online'), findsOneWidget);
    });

    testWidgets('a cash-only build books for cash, whatever the draft said', (
      tester,
    ) async {
      // The draft defaults to online. Hiding the toggle is not enough — the
      // booking that gets created is what matters.
      await review(tester, routed: true);
      await tester.tap(find.textContaining('Confirm'));
      await tester.pumpAndSettle();

      // The fake mirrors the server: online lands in pending_payment, cash
      // lands confirmed. A confirmed booking is proof cash was what was sent.
      expect(deps.bookings.created.single.status, BookingStatus.confirmed);
    });
  });
}
