import 'dart:async';

import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:fake_async/fake_async.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

FirebaseAuthException firebaseError(String code) =>
    FirebaseAuthException(code: code, message: 'from Firebase: $code');

void main() {
  group('a send settles once, on whichever answer Firebase gives first', () {
    test('a code sent is a challenge carrying the verification id', () async {
      final send = OtpSend('+919876543210')..codeSent('verification-1');
      final result = await send.result;
      expect(result.valueOrNull?.token, 'verification-1');
      expect(result.valueOrNull?.phone, '+919876543210');
    });

    test('a failure is the failure, mapped', () async {
      final send = OtpSend('+919876543210')
        ..failed(firebaseError('too-many-requests'));
      expect((await send.result).failureOrNull?.code, 'auth.rate_limited');
    });

    test('Android verifying without a code still settles the send', () async {
      // Without this the phone screen waits on a future nothing completes,
      // for a user who is in fact already signed in.
      final send = OtpSend('+919876543210')..completedAutomatically();
      expect((await send.result).valueOrNull?.token, OtpSend.automatic);
    });

    test('a late failure after the code went out changes nothing', () async {
      // Android can report an auto-retrieval problem after codeSent; the
      // user has a code on their screen and must not be told it failed.
      final send = OtpSend('+919876543210')
        ..codeSent('verification-1')
        ..failed(firebaseError('session-expired'));
      expect((await send.result).valueOrNull?.token, 'verification-1');
    });

    test('silence gives up after two minutes instead of spinning forever', () {
      fakeAsync((clock) {
        Result<OtpChallenge>? result;
        unawaited(
          OtpSend('+919876543210').result.then((value) => result = value),
        );

        clock.elapse(const Duration(minutes: 1, seconds: 59));
        expect(result, isNull);

        clock.elapse(const Duration(seconds: 1));
        expect(
          result?.failureOrNull?.code,
          const NetworkFailure.timeout().code,
        );
      });
    });

    test('an answer stops the clock, so a slow send is not undone later', () {
      fakeAsync((clock) {
        Result<OtpChallenge>? result;
        final send = OtpSend('+919876543210')..codeSent('verification-1');
        unawaited(send.result.then((value) => result = value));
        clock.elapse(const Duration(minutes: 5));
        expect(result?.valueOrNull?.token, 'verification-1');
      });
    });
  });

  group('what a Firebase error means to the person holding the phone', () {
    final cases = {
      'invalid-verification-code': 'auth.otp_invalid',
      'session-expired': 'auth.otp_expired',
      'code-expired': 'auth.otp_expired',
      'invalid-verification-id': 'auth.otp_expired',
      'too-many-requests': 'auth.rate_limited',
      'quota-exceeded': 'auth.rate_limited',
      'network-request-failed': const NetworkFailure.offline().code,
      'invalid-phone-number': 'validation.phone',
      'user-disabled': 'auth.forbidden',
    };
    for (final MapEntry(key: firebaseCode, value: ours) in cases.entries) {
      test('$firebaseCode → $ours', () {
        expect(authFailureFor(firebaseError(firebaseCode)).code, ours);
      });
    }

    test('Firebase not saying how long is not turned into a made-up wait', () {
      final failure = authFailureFor(firebaseError('too-many-requests'));
      expect(failure, isA<AuthFailure>());
      expect((failure as AuthFailure).retryAfter, isNull);
    });

    test('a project misconfiguration names the Firebase code in the log', () {
      // Phone sign-in switched off in the console reads, to the user, as a
      // failure to send — and to whoever reads the log, as exactly which
      // switch to flip.
      final failure = authFailureFor(firebaseError('operation-not-allowed'));
      expect(failure, isA<UnexpectedFailure>());
      expect(failure.toString(), contains('operation-not-allowed'));
    });
  });
}
