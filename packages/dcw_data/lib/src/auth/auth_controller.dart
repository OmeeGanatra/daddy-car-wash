import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/src/auth/auth_service.dart';
import 'package:dcw_data/src/providers/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meta/meta.dart';

/// Where the sign-in flow currently stands.
@immutable
class AuthFlowState {
  const AuthFlowState({
    this.phone,
    this.challenge,
    this.isBusy = false,
    this.failure,
    this.resendAvailableIn,
  });

  /// E.164, once validated.
  final String? phone;

  /// The pending verification, if a code has been sent.
  final OtpChallenge? challenge;

  final bool isBusy;
  final DcwFailure? failure;

  /// How long until another code may be requested. Shown as a countdown, so
  /// the user is told when rather than merely refused.
  final Duration? resendAvailableIn;

  bool get hasChallenge => challenge != null;

  AuthFlowState copyWith({
    String? phone,
    OtpChallenge? challenge,
    bool? isBusy,
    DcwFailure? failure,
    Duration? resendAvailableIn,
    bool clearFailure = false,
    bool clearChallenge = false,
  }) => AuthFlowState(
    phone: phone ?? this.phone,
    challenge: clearChallenge ? null : (challenge ?? this.challenge),
    isBusy: isBusy ?? this.isBusy,
    failure: clearFailure ? null : (failure ?? this.failure),
    resendAvailableIn: resendAvailableIn,
  );
}

/// Drives phone sign-in.
///
/// Owns the rate limiter so the policy applies identically in both apps, and
/// so a screen cannot forget to check it.
class AuthController extends Notifier<AuthFlowState> {
  final _limiter = OtpRateLimiter();

  @override
  AuthFlowState build() => const AuthFlowState();

  AuthService get _auth => ref.read(authServiceProvider);

  /// Validates and sends a code.
  ///
  /// Returns true when a challenge is pending, so the caller knows whether to
  /// navigate.
  Future<bool> sendCode(String rawPhone) async {
    final validated = Validators.indianPhone(rawPhone);
    if (validated.isErr) {
      state = state.copyWith(failure: validated.failureOrNull);
      return false;
    }
    final phone = validated.valueOrNull!;

    final allowed = _limiter.canSend(phone);
    if (allowed.isErr) {
      final failure = allowed.failureOrNull! as AuthFailure;
      state = state.copyWith(
        phone: phone,
        failure: failure,
        resendAvailableIn: failure.retryAfter,
      );
      return false;
    }

    state = state.copyWith(phone: phone, isBusy: true, clearFailure: true);
    final result = await _auth.sendOtp(phone);

    return result.fold(
      (challenge) {
        // Recorded only on success, so a provider outage does not cost the
        // user one of their three attempts.
        _limiter.recordSend(phone);
        state = state.copyWith(challenge: challenge, isBusy: false);
        return true;
      },
      (failure) {
        state = state.copyWith(isBusy: false, failure: failure);
        return false;
      },
    );
  }

  /// Verifies a code against the pending challenge.
  Future<bool> verifyCode(String code) async {
    final challenge = state.challenge;
    final phone = state.phone;
    if (challenge == null || phone == null) {
      state = state.copyWith(failure: const AuthFailure.expiredOtp());
      return false;
    }

    final allowed = _limiter.canVerify(phone);
    if (allowed.isErr) {
      state = state.copyWith(
        failure: allowed.failureOrNull,
        clearChallenge: true,
      );
      return false;
    }

    state = state.copyWith(isBusy: true, clearFailure: true);
    final result = await _auth.verifyOtp(challenge, code);

    return result.fold(
      (_) {
        _limiter.reset(phone);
        state = const AuthFlowState();
        return true;
      },
      (failure) {
        _limiter.recordFailedVerify(phone);
        state = state.copyWith(isBusy: false, failure: failure);
        return false;
      },
    );
  }

  /// Attempts remaining before the current code is abandoned.
  int get remainingAttempts =>
      state.phone == null ? 0 : _limiter.remainingVerifyAttempts(state.phone!);

  /// Goes back to the phone step, discarding the pending challenge.
  void changeNumber() => state = const AuthFlowState();

  void dismissError() => state = state.copyWith(clearFailure: true);
}

final authControllerProvider = NotifierProvider<AuthController, AuthFlowState>(
  AuthController.new,
);
