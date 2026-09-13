import 'package:meta/meta.dart';

/// Every failure the domain can produce.
///
/// Failures carry a stable [code] for logs and a [messageKey] for the ARB
/// catalogue. They never carry a user-facing string: localisation happens at
/// the UI edge, and a failure that hardcodes English cannot be shown in Hindi.
/// Implements [Exception] so a failure can be thrown where an async boundary
/// demands it — a Riverpod provider, for instance — without tripping
/// `only_throw_errors`. Throwing remains the exception: the normal path is to
/// return it inside a `Result`.
@immutable
sealed class DcwFailure implements Exception {
  const DcwFailure();

  /// Stable identifier for logs, metrics and Sentry grouping.
  String get code;

  /// ARB key the UI resolves against the active locale.
  String get messageKey;

  /// Whether retrying the same operation could plausibly succeed.
  bool get isRetryable => false;
}

/// The network could not be reached, or the server did not answer in time.
final class NetworkFailure extends DcwFailure {
  const NetworkFailure.offline()
    : code = 'network.offline',
      messageKey = 'errorNetworkOffline',
      statusCode = null;

  const NetworkFailure.timeout()
    : code = 'network.timeout',
      messageKey = 'errorNetworkTimeout',
      statusCode = null;

  const NetworkFailure.server(this.statusCode)
    : code = 'network.server',
      messageKey = 'errorNetworkServer';

  @override
  final String code;
  @override
  final String messageKey;

  /// HTTP status, when the server answered at all.
  final int? statusCode;

  /// 5xx and timeouts are worth retrying; a 4xx will fail again identically.
  @override
  bool get isRetryable => statusCode == null || statusCode! >= 500;

  @override
  String toString() => 'NetworkFailure($code, status: $statusCode)';
}

/// The caller is not who they need to be.
final class AuthFailure extends DcwFailure {
  const AuthFailure.unauthenticated()
    : code = 'auth.unauthenticated',
      messageKey = 'errorAuthUnauthenticated',
      retryAfter = null;

  const AuthFailure.forbidden()
    : code = 'auth.forbidden',
      messageKey = 'errorAuthForbidden',
      retryAfter = null;

  const AuthFailure.invalidOtp()
    : code = 'auth.otp_invalid',
      messageKey = 'errorAuthInvalidOtp',
      retryAfter = null;

  const AuthFailure.expiredOtp()
    : code = 'auth.otp_expired',
      messageKey = 'errorAuthExpiredOtp',
      retryAfter = null;

  /// Too many attempts. [retryAfter] is how long the caller must wait.
  const AuthFailure.rateLimited(this.retryAfter)
    : code = 'auth.rate_limited',
      messageKey = 'errorAuthRateLimited';

  /// The washer's account is not yet active — applied, under review, paused
  /// or blocked. The washer app routes to onboarding rather than the job list.
  const AuthFailure.washerNotActive()
    : code = 'auth.washer_not_active',
      messageKey = 'errorAuthWasherNotActive',
      retryAfter = null;

  @override
  final String code;
  @override
  final String messageKey;
  final Duration? retryAfter;

  @override
  String toString() => 'AuthFailure($code)';
}

/// Input did not satisfy a domain rule.
final class ValidationFailure extends DcwFailure {
  const ValidationFailure({
    required this.field,
    required this.messageKey,
  });

  /// Which field failed, so the UI can attach the error to the right input.
  final String field;

  @override
  final String messageKey;

  @override
  String get code => 'validation.$field';

  @override
  String toString() => 'ValidationFailure($field, $messageKey)';
}

/// The requested entity does not exist, or is not visible to this caller.
///
/// Deliberately does not distinguish the two: telling an attacker that a
/// booking exists but is not theirs leaks more than it helps.
final class NotFoundFailure extends DcwFailure {
  const NotFoundFailure(this.entity);

  final String entity;

  @override
  String get code => 'not_found.$entity';
  @override
  String get messageKey => 'errorNotFound';

  @override
  String toString() => 'NotFoundFailure($entity)';
}

/// The operation lost a race, or violated a uniqueness rule.
final class ConflictFailure extends DcwFailure {
  const ConflictFailure.slotFull()
    : code = 'conflict.slot_full',
      messageKey = 'errorSlotFull';

  const ConflictFailure.washerUnavailable()
    : code = 'conflict.washer_unavailable',
      messageKey = 'errorWasherUnavailable';

  const ConflictFailure.offerExpired()
    : code = 'conflict.offer_expired',
      messageKey = 'errorOfferExpired';

  const ConflictFailure.quoteExpired()
    : code = 'conflict.quote_expired',
      messageKey = 'errorQuoteExpired';

  const ConflictFailure.illegalTransition()
    : code = 'conflict.illegal_transition',
      messageKey = 'errorIllegalTransition';

  /// The row is referenced by something still running.
  ///
  /// The only conflict in this list a customer can clear themselves, by
  /// waiting for the wash or cancelling it.
  const ConflictFailure.inUse()
    : code = 'conflict.in_use',
      messageKey = 'errorInUse';

  const ConflictFailure.couponExhausted()
    : code = 'conflict.coupon_exhausted',
      messageKey = 'errorCouponExhausted';

  @override
  final String code;
  @override
  final String messageKey;

  @override
  String toString() => 'ConflictFailure($code)';
}

/// Money moved, or failed to.
final class PaymentFailure extends DcwFailure {
  const PaymentFailure.declined()
    : code = 'payment.declined',
      messageKey = 'errorPaymentDeclined';

  const PaymentFailure.cancelledByUser()
    : code = 'payment.cancelled',
      messageKey = 'errorPaymentCancelled';

  const PaymentFailure.verificationFailed()
    : code = 'payment.verification_failed',
      messageKey = 'errorPaymentVerification';

  const PaymentFailure.codNotAllowed()
    : code = 'payment.cod_not_allowed',
      messageKey = 'errorCodNotAllowed';

  @override
  final String code;
  @override
  final String messageKey;

  @override
  String toString() => 'PaymentFailure($code)';
}

/// Something we did not anticipate. Always reported to Sentry.
final class UnexpectedFailure extends DcwFailure {
  const UnexpectedFailure(this.error, [this.stackTrace]);

  final Object error;
  final StackTrace? stackTrace;

  @override
  String get code => 'unexpected';
  @override
  String get messageKey => 'errorUnexpected';

  @override
  String toString() => 'UnexpectedFailure($error)';
}
