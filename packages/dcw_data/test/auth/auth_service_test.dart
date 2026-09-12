import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late FakeAuthService auth;
  const phone = '+919876543210';

  setUp(() => auth = FakeAuthService());
  tearDown(() => auth.dispose());

  group('sign-in flow', () {
    test('starts signed out', () {
      expect(auth.currentUser, isNull);
    });

    test('a correct code signs the user in', () async {
      final challenge = (await auth.sendOtp(phone)).valueOrNull!;
      final result = await auth.verifyOtp(challenge, '123456');

      expect(result.isOk, isTrue);
      expect(result.valueOrNull!.phone, phone);
      expect(auth.currentUser, isNotNull);
    });

    test('a wrong code fails without signing anyone in', () async {
      final challenge = (await auth.sendOtp(phone)).valueOrNull!;
      final result = await auth.verifyOtp(challenge, '000000');

      expect(result.failureOrNull?.code, 'auth.otp_invalid');
      expect(auth.currentUser, isNull);
    });

    test('a challenge from a different session is rejected', () async {
      const stale = OtpChallenge(token: 'never-issued', phone: phone);
      final result = await auth.verifyOtp(stale, '123456');
      expect(result.failureOrNull?.code, 'auth.otp_expired');
    });

    test('a send failure can be simulated', () async {
      auth.nextSendFailure = const NetworkFailure.offline();
      expect((await auth.sendOtp(phone)).isErr, isTrue);
      // The failure is consumed, so the next attempt behaves normally.
      expect((await auth.sendOtp(phone)).isOk, isTrue);
    });
  });

  group('tokens', () {
    test('a signed-out caller has no token', () async {
      final result = await auth.idToken();
      expect(result.failureOrNull?.code, 'auth.unauthenticated');
    });

    test('a signed-in caller gets one', () async {
      final challenge = (await auth.sendOtp(phone)).valueOrNull!;
      await auth.verifyOtp(challenge, '123456');
      expect((await auth.idToken()).isOk, isTrue);
    });
  });

  group('auth state stream', () {
    test('emits the current state, then changes', () async {
      final seen = <AuthUser?>[];
      final sub = auth.authStateChanges().listen(seen.add);

      await Future<void>.delayed(Duration.zero);
      final challenge = (await auth.sendOtp(phone)).valueOrNull!;
      await auth.verifyOtp(challenge, '123456');
      await auth.signOut();
      await Future<void>.delayed(Duration.zero);

      expect(seen.length, 3);
      expect(seen[0], isNull, reason: 'initial state');
      expect(seen[1], isNotNull, reason: 'signed in');
      expect(seen[2], isNull, reason: 'signed out');
      await sub.cancel();
    });
  });

  group('AuthUser', () {
    test('never prints an unmasked phone number', () {
      const user = AuthUser(uid: 'abc', phone: '+919876543210');
      // toString reaches logs and crash reports. PII must not.
      expect(user.toString(), isNot(contains('9876543210')));
      expect(user.toString(), contains('*****'));
    });
  });
}
