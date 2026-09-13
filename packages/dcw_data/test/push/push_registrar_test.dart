import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Booking _booking() => Booking(
  id: 'b1',
  bookingCode: 'DCW-2609-0001',
  status: BookingStatus.confirmed,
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
);

void main() {
  late FakeAuthService auth;
  late NoopPushService push;
  late FakeNotificationRepository notifications;
  late FakeBookingRepository bookings;
  late ProviderContainer container;

  setUp(() {
    auth = FakeAuthService();
    push = NoopPushService();
    notifications = FakeNotificationRepository();
    bookings = FakeBookingRepository()..seed(_booking());
    // The registrar only does anything while something holds it.
    container =
        ProviderContainer(
            overrides: [
              authServiceProvider.overrideWithValue(auth),
              pushServiceProvider.overrideWithValue(push),
              notificationRepositoryProvider.overrideWithValue(notifications),
              bookingRepositoryProvider.overrideWithValue(bookings),
              PushRegistrar.appNameProvider.overrideWithValue('customer'),
            ],
          )
          ..listen(authStateProvider, (_, _) {})
          ..listen(pushRegistrarProvider, (_, _) {});
  });

  tearDown(() async {
    container.dispose();
    await push.dispose();
    auth.dispose();
  });

  Future<void> signIn() async {
    final challenge = (await auth.sendOtp('+919876543210')).valueOrNull!;
    await auth.verifyOtp(challenge, '123456');
    await Future<void>.delayed(Duration.zero);
    container.read(pushRegistrarProvider);
    await Future<void>.delayed(Duration.zero);
  }

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  test('a token issued after sign-in is registered', () async {
    await signIn();

    push.emitToken('tok-1');
    await settle();

    expect(notifications.registeredTokens, ['tok-1']);
  });

  test('a rotated token is registered too', () async {
    // FCM replaces tokens without warning — on reinstall, on restore from
    // backup, sometimes for its own reasons. A device that registers once at
    // startup silently stops receiving anything.
    await signIn();

    push.emitToken('tok-1');
    await settle();
    push.emitToken('tok-2');
    await settle();

    expect(notifications.registeredTokens, ['tok-1', 'tok-2']);
  });

  test('a token issued before anyone signs in is not registered', () async {
    push.emitToken('tok-early');
    await settle();

    expect(notifications.registeredTokens, isEmpty);
  });

  test('a failed registration is surfaced, not swallowed', () async {
    await signIn();
    notifications.nextFailure = const NetworkFailure.offline();

    push.emitToken('tok-1');
    await settle();

    final state = container.read(pushRegistrarProvider);
    expect(state.isRegistered, isFalse);
    expect(state.failure, isA<NetworkFailure>());
  });

  test('a later success clears the earlier failure', () async {
    await signIn();
    notifications.nextFailure = const NetworkFailure.offline();
    push.emitToken('tok-1');
    await settle();

    push.emitToken('tok-2');
    await settle();

    final state = container.read(pushRegistrarProvider);
    expect(state.isRegistered, isTrue);
    expect(state.failure, isNull);
  });

  test('permission is only worth asking for once', () async {
    await signIn();

    expect(container.read(pushRegistrarProvider).mayAsk, isTrue);

    await container.read(pushRegistrarProvider.notifier).ask();

    // Asking again after a grant or a refusal shows nothing on iOS; the state
    // has to record the answer or the app asks into the void forever.
    expect(container.read(pushRegistrarProvider).mayAsk, isFalse);
  });

  test('a refusal is remembered as a refusal', () async {
    await signIn();
    push.grantOnRequest = PushPermission.denied;

    final result = await container.read(pushRegistrarProvider.notifier).ask();

    expect(result, PushPermission.denied);
    expect(
      container.read(pushRegistrarProvider).permission,
      PushPermission.denied,
    );
  });

  group('a notification that arrives while the app is open', () {
    test('re-reads the booking it is about', () async {
      // iOS does not display a foreground notification at all, so without
      // this a customer watching their own booking sees nothing happen when
      // their washer sets out.
      await signIn();

      container.listen(bookingByIdProvider('b1'), (_, _) {});
      await settle();
      final readsBefore = bookings.reads;
      expect(readsBefore, greaterThan(0), reason: 'the screen read it once');

      push.emitMessage(const PushMessage(data: {'booking_id': 'b1'}));
      // Twice: the stream event lands on one turn and the invalidated
      // provider re-runs on the next.
      await settle();
      await settle();

      expect(bookings.reads, greaterThan(readsBefore));
    });

    test('one about nothing in particular changes nothing', () async {
      // A marketing push carries no booking id and must not set every list in
      // the app re-fetching.
      await signIn();

      container.listen(bookingByIdProvider('b1'), (_, _) {});
      await settle();
      final readsBefore = bookings.reads;

      push.emitMessage(const PushMessage(data: {}, title: 'Half price today'));
      await settle();
      await settle();

      expect(bookings.reads, readsBefore);
    });
  });

  group('a tapped notification', () {
    test('records the open and offers its link', () async {
      await signIn();

      push.emitOpened(
        const PushMessage(
          data: {
            'notification_id': 'n1',
            'deep_link': '/bookings/b1/track',
            'booking_id': 'b1',
          },
        ),
      );
      await settle();

      expect(notifications.opened, ['n1']);
      expect(
        container.read(pushRegistrarProvider).pendingLink,
        '/bookings/b1/track',
      );
    });

    test('its link is consumed once, not navigated to forever', () async {
      await signIn();
      push.emitOpened(
        const PushMessage(
          data: {'notification_id': 'n1', 'deep_link': '/bookings/b1/track'},
        ),
      );
      await settle();

      final registrar = container.read(pushRegistrarProvider.notifier);
      expect(registrar.takePendingLink(), '/bookings/b1/track');
      expect(registrar.takePendingLink(), isNull);
    });

    test('one with no link records the open and nothing else', () async {
      await signIn();

      push.emitOpened(const PushMessage(data: {'notification_id': 'n2'}));
      await settle();

      expect(notifications.opened, ['n2']);
      expect(container.read(pushRegistrarProvider).pendingLink, isNull);
    });
  });
}
