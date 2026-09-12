import 'package:dcw_core/dcw_core.dart';
import 'package:test/test.dart';

void main() {
  late DateTime now;
  late OtpRateLimiter limiter;
  const phone = '+919876543210';

  setUp(() {
    now = DateTime.utc(2026, 9, 12, 10);
    limiter = OtpRateLimiter(clock: () => now);
  });

  void advance(Duration by) => now = now.add(by);

  group('send allowance', () {
    test('the first send is always allowed', () {
      expect(limiter.canSend(phone).isOk, isTrue);
      expect(limiter.remainingSends(phone), 3);
    });

    test('an immediate resend is refused, with how long to wait', () {
      limiter.recordSend(phone);
      final result = limiter.canSend(phone);

      expect(result.isErr, isTrue);
      final failure = result.failureOrNull! as AuthFailure;
      expect(failure.code, 'auth.rate_limited');
      // Telling the user WHEN they can retry beats a generic failure.
      expect(failure.retryAfter, isNotNull);
      expect(failure.retryAfter!.inSeconds, lessThanOrEqualTo(30));
    });

    test('backoff grows: 30s, then 60s, then blocked', () {
      limiter.recordSend(phone);

      advance(const Duration(seconds: 29));
      expect(limiter.canSend(phone).isErr, isTrue, reason: 'still inside 30s');
      advance(const Duration(seconds: 1));
      expect(limiter.canSend(phone).isOk, isTrue, reason: '30s elapsed');

      limiter.recordSend(phone);
      advance(const Duration(seconds: 59));
      expect(limiter.canSend(phone).isErr, isTrue, reason: 'still inside 60s');
      advance(const Duration(seconds: 1));
      expect(limiter.canSend(phone).isOk, isTrue, reason: '60s elapsed');
    });

    test('a fourth send inside the window is refused', () {
      for (var i = 0; i < 3; i++) {
        expect(limiter.canSend(phone).isOk, isTrue, reason: 'send ${i + 1}');
        limiter.recordSend(phone);
        advance(const Duration(minutes: 3));
      }
      expect(limiter.remainingSends(phone), 0);
      expect(limiter.canSend(phone).isErr, isTrue);
    });

    test('the allowance recovers once the window rolls past', () {
      for (var i = 0; i < 3; i++) {
        limiter.recordSend(phone);
        advance(const Duration(minutes: 1));
      }
      expect(limiter.canSend(phone).isErr, isTrue);

      // Window is 15 minutes from the FIRST send, not the last.
      advance(const Duration(minutes: 13));
      expect(limiter.canSend(phone).isOk, isTrue);
    });

    test('numbers are throttled independently', () {
      const other = '+919876500000';
      for (var i = 0; i < 3; i++) {
        limiter.recordSend(phone);
        advance(const Duration(minutes: 1));
      }
      expect(limiter.canSend(phone).isErr, isTrue);
      expect(limiter.canSend(other).isOk, isTrue);
    });
  });

  group('verify attempts', () {
    test('five attempts are allowed, the sixth is not', () {
      limiter.recordSend(phone);
      for (var i = 0; i < 5; i++) {
        expect(
          limiter.canVerify(phone).isOk,
          isTrue,
          reason: 'attempt ${i + 1}',
        );
        limiter.recordFailedVerify(phone);
      }
      expect(limiter.remainingVerifyAttempts(phone), 0);
      expect(limiter.canVerify(phone).isErr, isTrue);
    });

    test('a new code resets the attempt count', () {
      limiter.recordSend(phone);
      for (var i = 0; i < 5; i++) {
        limiter.recordFailedVerify(phone);
      }
      expect(limiter.canVerify(phone).isErr, isTrue);

      advance(const Duration(minutes: 1));
      limiter.recordSend(phone);
      expect(limiter.canVerify(phone).isOk, isTrue);
      expect(limiter.remainingVerifyAttempts(phone), 5);
    });
  });

  group('reset', () {
    test('a successful sign-in clears the record', () {
      for (var i = 0; i < 3; i++) {
        limiter.recordSend(phone);
        advance(const Duration(minutes: 1));
      }
      expect(limiter.canSend(phone).isErr, isTrue);

      limiter.reset(phone);
      expect(limiter.canSend(phone).isOk, isTrue);
      expect(limiter.remainingSends(phone), 3);
    });
  });

  group('a failed send must not cost the user an attempt', () {
    test('canSend alone does not consume the allowance', () {
      // recordSend is called only after the provider accepted the request, so
      // a network failure does not burn one of three.
      limiter
        ..canSend(phone)
        ..canSend(phone);
      expect(limiter.remainingSends(phone), 3);
    });
  });
}
