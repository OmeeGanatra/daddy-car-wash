import 'dart:async';

import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/src/auth/auth_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// Phone OTP through Firebase, the provider D001 chose.
///
/// The ID token this hands the backend client is Firebase's own. The API
/// gateway verifies it against Google's keys and this project's id before
/// anything reaches Postgres (D144), so nothing here is trusted on the app's
/// say-so.
class FirebaseAuthService implements AuthService {
  FirebaseAuthService(this._auth);

  final FirebaseAuth _auth;

  /// Lets "resend code" reuse the verification Firebase already started,
  /// rather than beginning a new one that counts against the daily limit.
  int? _resendToken;

  @override
  Stream<AuthUser?> authStateChanges() => _auth.authStateChanges().map(_toUser);

  @override
  AuthUser? get currentUser => _toUser(_auth.currentUser);

  @override
  Future<Result<OtpChallenge>> sendOtp(String phoneE164) {
    if (kIsWeb) return _sendOnWeb(phoneE164);
    final send = OtpSend(phoneE164);
    unawaited(_verify(phoneE164, send));
    return send.result;
  }

  /// The browser has no verifyPhoneNumber: Firebase sends the code after an
  /// invisible reCAPTCHA, and the confirmation's verification id checks the
  /// code exactly as the phone's does in [verifyOtp] (D161).
  Future<Result<OtpChallenge>> _sendOnWeb(String phoneE164) async {
    try {
      final confirmation = await _auth.signInWithPhoneNumber(phoneE164);
      return Result.ok(
        OtpChallenge(token: confirmation.verificationId, phone: phoneE164),
      );
    } on FirebaseAuthException catch (error) {
      return Result.err(authFailureFor(error));
    }
  }

  Future<void> _verify(String phoneE164, OtpSend send) async {
    try {
      await _auth.verifyPhoneNumber(
        phoneNumber: phoneE164,
        forceResendingToken: _resendToken,
        codeSent: (verificationId, resendToken) {
          _resendToken = resendToken;
          send.codeSent(verificationId);
        },
        verificationFailed: send.failed,
        // Android only: the number was verified without anyone typing a code,
        // either instantly or by reading the SMS. Sign in here, and the auth
        // stream carries the user wherever the router sends a signed-in one.
        verificationCompleted: (credential) async {
          try {
            await _auth.signInWithCredential(credential);
            send.completedAutomatically();
          } on FirebaseAuthException catch (error) {
            send.failed(error);
          }
        },
        codeAutoRetrievalTimeout: (_) {},
      );
    } on FirebaseAuthException catch (error) {
      send.failed(error);
    }
  }

  @override
  Future<Result<AuthUser>> verifyOtp(
    OtpChallenge challenge,
    String code,
  ) async {
    try {
      final result = await _auth.signInWithCredential(
        PhoneAuthProvider.credential(
          verificationId: challenge.token,
          smsCode: code,
        ),
      );
      final user = _toUser(result.user);
      return user == null
          ? const Result.err(AuthFailure.unauthenticated())
          : Result.ok(user);
    } on FirebaseAuthException catch (error) {
      return Result.err(authFailureFor(error));
    }
  }

  @override
  Future<Result<String>> idToken({bool forceRefresh = false}) async {
    final user = _auth.currentUser;
    if (user == null) return const Result.err(AuthFailure.unauthenticated());
    try {
      // Cached until five minutes before it expires, then refreshed here, so
      // calling this before every request costs nothing most of the time.
      final token = await user.getIdToken(forceRefresh);
      return token == null
          ? const Result.err(AuthFailure.unauthenticated())
          : Result.ok(token);
    } on FirebaseAuthException catch (error) {
      return Result.err(authFailureFor(error));
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();

  AuthUser? _toUser(User? user) => user == null
      ? null
      : AuthUser(uid: user.uid, phone: user.phoneNumber ?? '');
}

/// Settles one [FirebaseAuthService.sendOtp] exactly once.
///
/// Firebase answers a send through callbacks rather than a future, and which
/// one fires depends on the platform: a code was sent, it failed, or — on
/// Android — the number was verified with no code at all. Whichever comes
/// first decides the result; anything after is ignored. If none comes, the
/// send gives up after two minutes rather than leaving a spinner on the
/// screen forever — which is what closing the iOS reCAPTCHA sheet would
/// otherwise do.
@visibleForTesting
class OtpSend {
  OtpSend(this.phone, {Duration timeout = const Duration(minutes: 2)}) {
    _timer = Timer(timeout, () => _settle(const Result.err(_timedOut)));
  }

  static const _timedOut = NetworkFailure.timeout();

  /// What an automatically verified number leaves in the challenge. There is
  /// no verification id to hold, because there is no code to check.
  static const automatic = 'verified-without-code';

  final String phone;
  final _completer = Completer<Result<OtpChallenge>>();
  late final Timer _timer;

  Future<Result<OtpChallenge>> get result => _completer.future;

  void codeSent(String verificationId) =>
      _settle(Result.ok(OtpChallenge(token: verificationId, phone: phone)));

  void failed(FirebaseAuthException error) =>
      _settle(Result.err(authFailureFor(error)));

  void completedAutomatically() =>
      _settle(Result.ok(OtpChallenge(token: automatic, phone: phone)));

  void _settle(Result<OtpChallenge> result) {
    if (_completer.isCompleted) return;
    _timer.cancel();
    _completer.complete(result);
  }
}

/// What a Firebase error means to the person holding the phone.
///
/// Only the codes a user can act on get their own failure. The rest are this
/// project's configuration being wrong — a provider switched off, an app not
/// registered — and surface as unexpected, carrying Firebase's own code, so
/// the log says exactly which switch to flip.
@visibleForTesting
DcwFailure authFailureFor(FirebaseAuthException error) {
  switch (error.code) {
    case 'invalid-verification-code':
      return const AuthFailure.invalidOtp();
    case 'session-expired':
    case 'code-expired':
    case 'invalid-verification-id':
    case 'missing-verification-id':
      return const AuthFailure.expiredOtp();
    // Firebase says only "later". The screens then say "shortly" rather than
    // inventing a number of seconds.
    case 'too-many-requests':
    case 'quota-exceeded':
      return const AuthFailure.rateLimited(null);
    case 'network-request-failed':
      return const NetworkFailure.offline();
    case 'invalid-phone-number':
    case 'missing-phone-number':
      return const ValidationFailure(
        field: 'phone',
        messageKey: 'validationPhoneInvalid',
      );
    case 'user-disabled':
      return const AuthFailure.forbidden();
    default:
      return UnexpectedFailure('Firebase Auth ${error.code}: ${error.message}');
  }
}
