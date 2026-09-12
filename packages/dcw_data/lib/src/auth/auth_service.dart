import 'dart:async';

import 'package:dcw_core/dcw_core.dart';
import 'package:meta/meta.dart';

/// An authenticated identity, independent of who provides it.
@immutable
class AuthUser {
  const AuthUser({
    required this.uid,
    required this.phone,
  });

  /// The provider's subject. Maps to `profiles.firebase_uid`.
  final String uid;

  /// E.164, as verified by the provider.
  final String phone;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AuthUser && other.uid == uid && other.phone == phone);

  @override
  int get hashCode => Object.hash(uid, phone);

  @override
  String toString() => 'AuthUser($uid, ${Validators.maskPhone(phone)})';
}

/// A pending phone verification.
///
/// Opaque on purpose: Firebase returns a verification id, other providers
/// return something else, and nothing above this layer should care.
@immutable
class OtpChallenge {
  const OtpChallenge({required this.token, required this.phone});

  final String token;
  final String phone;
}

/// The authentication boundary.
///
/// Declared as an interface rather than reaching for Firebase directly so that
/// every screen, controller and test above it is provider-agnostic. Swapping
/// providers — which D001 notes may become an economic question at volume —
/// then touches one implementation instead of every call site.
abstract interface class AuthService {
  /// Emits on sign-in, sign-out and token refresh.
  Stream<AuthUser?> authStateChanges();

  /// The current identity, or null.
  AuthUser? get currentUser;

  /// Sends a verification code to [phoneE164].
  Future<Result<OtpChallenge>> sendOtp(String phoneE164);

  /// Exchanges a code for an identity.
  Future<Result<AuthUser>> verifyOtp(OtpChallenge challenge, String code);

  /// The current JWT, which Postgres validates to resolve RLS.
  ///
  /// [forceRefresh] matters after a role change: the old token still carries
  /// the old claims until it expires.
  Future<Result<String>> idToken({bool forceRefresh = false});

  Future<void> signOut();
}

/// An in-memory [AuthService] for tests and for running the apps before the
/// Firebase console has been configured.
///
/// Behaves like the real thing in the ways that matter: codes expire, wrong
/// codes fail, and a signed-out user has no token.
class FakeAuthService implements AuthService {
  FakeAuthService({this.validCode = '123456'});

  /// The code this fake accepts. Anything else is rejected.
  final String validCode;

  final _controller = StreamController<AuthUser?>.broadcast();
  AuthUser? _current;
  int _sendCount = 0;

  /// Set to fail the next send, to exercise error paths.
  DcwFailure? nextSendFailure;

  /// Challenges this fake has issued, newest last.
  final List<OtpChallenge> issued = [];

  @override
  AuthUser? get currentUser => _current;

  @override
  Stream<AuthUser?> authStateChanges() {
    // Stream.multi rather than async*: an async generator does not subscribe
    // to the underlying broadcast controller until after its first yield is
    // consumed, and any sign-in landing in that window is dropped on the
    // floor. That produced a listener that saw the initial null and then
    // nothing — a signed-in user appearing signed out.
    return Stream<AuthUser?>.multi((controller) {
      controller.add(_current);
      final subscription = _controller.stream.listen(
        controller.add,
        onError: controller.addError,
      );
      controller.onCancel = subscription.cancel;
    });
  }

  @override
  Future<Result<OtpChallenge>> sendOtp(String phoneE164) async {
    final failure = nextSendFailure;
    if (failure != null) {
      nextSendFailure = null;
      return Result.err(failure);
    }
    final challenge = OtpChallenge(
      token: 'fake-verification-${_sendCount++}',
      phone: phoneE164,
    );
    issued.add(challenge);
    return Result.ok(challenge);
  }

  @override
  Future<Result<AuthUser>> verifyOtp(
    OtpChallenge challenge,
    String code,
  ) async {
    if (!issued.contains(challenge)) {
      return const Result.err(AuthFailure.expiredOtp());
    }
    if (code != validCode) {
      return const Result.err(AuthFailure.invalidOtp());
    }
    final user = AuthUser(
      uid: 'fake_uid_${challenge.phone.replaceAll('+', '')}',
      phone: challenge.phone,
    );
    _current = user;
    _controller.add(user);
    return Result.ok(user);
  }

  @override
  Future<Result<String>> idToken({bool forceRefresh = false}) async {
    if (_current == null) {
      return const Result.err(AuthFailure.unauthenticated());
    }
    return Result.ok('fake-jwt-for-${_current!.uid}');
  }

  @override
  Future<void> signOut() async {
    _current = null;
    _controller.add(null);
  }

  /// Releases the stream. Call from tearDown.
  void dispose() => _controller.close();
}
