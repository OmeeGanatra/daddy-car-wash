import 'package:dcw_core/src/result/failure.dart';
import 'package:dcw_core/src/result/result.dart';

/// Client-side throttling for OTP requests.
///
/// The spec requires 3 sends per number per 15 minutes, 5 verify attempts per
/// code, and exponential backoff. Firebase enforces its own server-side
/// limits; this exists so the app refuses obviously-abusive input before
/// spending an SMS, and so the user is told *when* they can retry rather than
/// being met with a generic failure.
///
/// Pure and injectable-clock, so the whole policy is testable without waiting
/// fifteen real minutes.
class OtpRateLimiter {
  OtpRateLimiter({
    DateTime Function()? clock,
    this.maxSendsPerWindow = 3,
    this.window = const Duration(minutes: 15),
    this.maxVerifyAttempts = 5,
  }) : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  final int maxSendsPerWindow;
  final Duration window;
  final int maxVerifyAttempts;

  final Map<String, List<DateTime>> _sends = {};
  final Map<String, int> _verifyAttempts = {};

  /// Backoff after each send: 30s, 60s, 120s.
  ///
  /// Resending immediately is the single most common user reaction to an SMS
  /// that has not arrived yet, and it burns the allowance before the first
  /// message has had time to land.
  Duration _backoffAfter(int sendCount) =>
      Duration(seconds: 30 * (1 << (sendCount - 1).clamp(0, 2)));

  List<DateTime> _recentSends(String phone) {
    final now = _clock();
    final recent = (_sends[phone] ?? [])
        .where((at) => now.difference(at) < window)
        .toList();
    _sends[phone] = recent;
    return recent;
  }

  /// Whether another code may be sent to [phone] right now.
  Result<void> canSend(String phone) {
    final recent = _recentSends(phone);

    if (recent.length >= maxSendsPerWindow) {
      final oldest = recent.first;
      final until = window - _clock().difference(oldest);
      return Result.err(AuthFailure.rateLimited(until));
    }

    if (recent.isNotEmpty) {
      final since = _clock().difference(recent.last);
      final required = _backoffAfter(recent.length);
      if (since < required) {
        return Result.err(AuthFailure.rateLimited(required - since));
      }
    }

    return const Result.ok(null);
  }

  /// Records that a code was sent. Call only after the send succeeded, so a
  /// provider failure does not consume the user's allowance.
  void recordSend(String phone) {
    _recentSends(phone);
    _sends.putIfAbsent(phone, () => []).add(_clock());
    _verifyAttempts.remove(phone);
  }

  /// Whether another verification may be attempted for [phone].
  Result<void> canVerify(String phone) {
    final attempts = _verifyAttempts[phone] ?? 0;
    if (attempts >= maxVerifyAttempts) {
      return const Result.err(AuthFailure.expiredOtp());
    }
    return const Result.ok(null);
  }

  /// Records a failed verification.
  void recordFailedVerify(String phone) {
    _verifyAttempts[phone] = (_verifyAttempts[phone] ?? 0) + 1;
  }

  /// Clears everything for [phone] after a successful sign-in.
  void reset(String phone) {
    _sends.remove(phone);
    _verifyAttempts.remove(phone);
  }

  /// Sends remaining in the current window.
  int remainingSends(String phone) =>
      (maxSendsPerWindow - _recentSends(phone).length).clamp(
        0,
        maxSendsPerWindow,
      );

  /// Verify attempts remaining for the current code.
  int remainingVerifyAttempts(String phone) =>
      (maxVerifyAttempts - (_verifyAttempts[phone] ?? 0)).clamp(
        0,
        maxVerifyAttempts,
      );
}
