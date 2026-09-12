import 'package:dcw_core/dcw_core.dart';
import 'package:test/test.dart';

void main() {
  group('Result', () {
    const ok = Result<int>.ok(42);
    const err = Result<int>.err(NotFoundFailure('booking'));

    test('reports which branch it is', () {
      expect(ok.isOk, isTrue);
      expect(ok.isErr, isFalse);
      expect(err.isErr, isTrue);
      expect(err.isOk, isFalse);
    });

    test('exposes value or failure, never both', () {
      expect(ok.valueOrNull, 42);
      expect(ok.failureOrNull, isNull);
      expect(err.valueOrNull, isNull);
      expect(err.failureOrNull, isA<NotFoundFailure>());
    });

    test('fold collapses both branches', () {
      expect(ok.fold((v) => 'v$v', (f) => 'f${f.code}'), 'v42');
      expect(err.fold((v) => 'v$v', (f) => 'f${f.code}'), 'fnot_found.booking');
    });

    test('map transforms success and passes failure through', () {
      expect(ok.map((v) => v * 2), const Ok<int>(84));
      expect(err.map((v) => v * 2).failureOrNull, isA<NotFoundFailure>());
    });

    test('map never invokes the transform on a failure', () {
      var called = false;
      err.map((v) {
        called = true;
        return v;
      });
      expect(called, isFalse);
    });

    test('flatMap chains fallible operations', () {
      final chained = ok.flatMap((v) => Result<String>.ok('n$v'));
      expect(chained, const Ok<String>('n42'));

      final shortCircuited = err.flatMap((v) => Result<String>.ok('n$v'));
      expect(shortCircuited.isErr, isTrue);
    });

    test('mapErr transforms failure and passes success through', () {
      final remapped = err.mapErr((_) => const NetworkFailure.offline());
      expect(remapped.failureOrNull?.code, 'network.offline');
      expect(ok.mapErr((_) => const NetworkFailure.offline()), ok);
    });

    test('getOrElse supplies a fallback only on failure', () {
      expect(ok.getOrElse((_) => 0), 42);
      expect(err.getOrElse((_) => -1), -1);
    });

    test('equality is by contents', () {
      expect(const Ok<int>(1), const Ok<int>(1));
      expect(const Ok<int>(1), isNot(const Ok<int>(2)));
      expect(
        const Err<int>(NotFoundFailure('booking')),
        isNot(const Err<int>(NotFoundFailure('vehicle'))),
      );
    });

    test('is exhaustively switchable without a default', () {
      // If a third subtype were ever added this would stop compiling, which is
      // the point of sealing it.
      String describe(Result<int> r) => switch (r) {
        Ok<int>(:final value) => 'ok:$value',
        Err<int>(:final failure) => 'err:${failure.code}',
      };
      expect(describe(ok), 'ok:42');
      expect(describe(err), 'err:not_found.booking');
    });
  });

  group('DcwFailure retryability', () {
    test('offline and timeout are retryable', () {
      expect(const NetworkFailure.offline().isRetryable, isTrue);
      expect(const NetworkFailure.timeout().isRetryable, isTrue);
    });

    test('5xx is retryable, 4xx is not', () {
      expect(const NetworkFailure.server(503).isRetryable, isTrue);
      expect(const NetworkFailure.server(500).isRetryable, isTrue);
      expect(const NetworkFailure.server(404).isRetryable, isFalse);
      expect(const NetworkFailure.server(400).isRetryable, isFalse);
    });

    test('domain failures are not retryable by default', () {
      expect(const ConflictFailure.slotFull().isRetryable, isFalse);
      expect(const PaymentFailure.declined().isRetryable, isFalse);
      expect(const AuthFailure.forbidden().isRetryable, isFalse);
    });
  });

  group('failure codes', () {
    test('are unique across every failure the domain can produce', () {
      const all = <DcwFailure>[
        NetworkFailure.offline(),
        NetworkFailure.timeout(),
        NetworkFailure.server(500),
        AuthFailure.unauthenticated(),
        AuthFailure.forbidden(),
        AuthFailure.invalidOtp(),
        AuthFailure.expiredOtp(),
        AuthFailure.rateLimited(Duration(minutes: 15)),
        AuthFailure.washerNotActive(),
        ConflictFailure.slotFull(),
        ConflictFailure.washerUnavailable(),
        ConflictFailure.offerExpired(),
        ConflictFailure.quoteExpired(),
        ConflictFailure.illegalTransition(),
        ConflictFailure.couponExhausted(),
        PaymentFailure.declined(),
        PaymentFailure.cancelledByUser(),
        PaymentFailure.verificationFailed(),
        PaymentFailure.codNotAllowed(),
      ];
      final codes = all.map((f) => f.code).toList();
      expect(codes.toSet(), hasLength(codes.length));
    });

    test('every failure carries a message key for localisation', () {
      // A failure that hardcodes English cannot be shown in Hindi.
      const failures = <DcwFailure>[
        NetworkFailure.offline(),
        AuthFailure.invalidOtp(),
        ValidationFailure(field: 'phone', messageKey: 'validationPhoneInvalid'),
        NotFoundFailure('booking'),
        ConflictFailure.slotFull(),
        PaymentFailure.declined(),
        UnexpectedFailure('boom'),
      ];
      for (final f in failures) {
        expect(
          f.messageKey,
          isNotEmpty,
          reason: '${f.code} has no message key',
        );
        expect(f.code, isNotEmpty);
      }
    });
  });
}
