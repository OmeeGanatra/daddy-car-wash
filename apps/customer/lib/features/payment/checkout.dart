import 'package:dcw_data/dcw_data.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// How a trip to the payment provider's checkout ended.
///
/// Three outcomes, not two. Backing out is not a failure and must not be shown
/// as one — a customer who changed their mind and is told "payment failed"
/// rings support to ask whether they were charged.
@immutable
sealed class CheckoutResult {
  const CheckoutResult();
}

/// The provider took the money and signed for it.
final class CheckoutSucceeded extends CheckoutResult {
  const CheckoutSucceeded(this.outcome);

  final CheckoutOutcome outcome;
}

/// The customer closed the checkout without paying.
final class CheckoutDismissed extends CheckoutResult {
  const CheckoutDismissed();
}

/// The payment was attempted and did not go through.
final class CheckoutRefused extends CheckoutResult {
  const CheckoutRefused([this.providerCode]);

  /// The provider's own code, for logs. Never shown: it is English, it is
  /// jargon, and it changes without notice.
  final String? providerCode;
}

/// Opens the provider's checkout for [order] and reports what happened.
///
/// A function rather than a class so a test can be a closure, and so the
/// provider SDK stays out of every layer that does not talk to it.
typedef CheckoutLauncher = Future<CheckoutResult> Function(PaymentOrder order);

/// The checkout this build can open, or null if it cannot open one.
///
/// Null is a supported state and shapes the UI rather than breaking it: the
/// booking funnel offers cash only, and a booking already awaiting payment
/// says so plainly instead of showing a button that cannot work. A build
/// without a provider SDK is a cash-only app, which is a coherent product and
/// not a broken one — the same reasoning as the map in D106.
///
/// Overridden at startup once the provider SDK and its keys exist. Nothing
/// else in the app changes.
final Provider<CheckoutLauncher?> checkoutLauncherProvider =
    Provider<CheckoutLauncher?>((ref) => null);
