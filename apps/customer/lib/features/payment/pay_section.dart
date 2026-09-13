import 'package:customer/features/payment/checkout.dart';
import 'package:customer/features/payment/payment_controller.dart';
import 'package:customer/src/l10n/app_strings.dart';
import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The way to finish paying for a booking that is waiting on money.
///
/// Shown for `pending_payment` and `failed_payment`, which are the same
/// situation from the customer's side: the wash is booked and not paid for. A
/// failed payment is explicitly not terminal — the transition table allows
/// failed_payment back to pending_payment, commented "a failed payment is not
/// fatal" — so the only difference here is that one of them says "try again".
///
/// Renders nothing at all for any other status, so it can be dropped into the
/// detail screen without a condition around it.
class PaySection extends ConsumerWidget {
  const PaySection({required this.bookingId, required this.status, super.key});

  final String bookingId;
  final BookingStatus status;

  static const Set<BookingStatus> _needsPayment = {
    BookingStatus.pendingPayment,
    BookingStatus.failedPayment,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!_needsPayment.contains(status)) return const SizedBox.shrink();

    final s = AppStrings.of(context);
    final colors = context.colors;
    final launch = ref.watch(checkoutLauncherProvider);

    // No checkout in this build, but a booking that needs one. Rare — it takes
    // a downgrade, or a booking made elsewhere — and a dead button would be
    // worse than saying so.
    if (launch == null) {
      return Padding(
        padding: const EdgeInsets.only(top: DcwSpacing.xxl),
        child: Text(
          s.payUnavailable,
          style: context.text.bodyMedium.copyWith(color: colors.textSecondary),
        ),
      );
    }

    final progress = ref.watch(paymentControllerProvider(bookingId));

    return Padding(
      padding: const EdgeInsets.only(top: DcwSpacing.xxl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_message(s, progress) case final message?) ...[
            Text(
              message,
              style: context.text.bodyMedium.copyWith(
                color: progress is PaymentSettled
                    ? colors.textSecondary
                    : colors.danger,
              ),
            ),
            const SizedBox(height: DcwSpacing.md),
          ],

          // Gone once the money is in. Leaving a pay button under a paid
          // booking is how somebody pays twice.
          if (progress is! PaymentSettled)
            DcwButton(
              label: status == BookingStatus.failedPayment
                  ? s.payAgain
                  : s.payNow,
              icon: Icons.lock_rounded,
              onPressed: () => ref
                  .read(paymentControllerProvider(bookingId).notifier)
                  .pay(launch),
              isFullWidth: true,
              isLoading: progress is PaymentBusy,
            ),
        ],
      ),
    );
  }

  /// What to say above the button, or nothing.
  ///
  /// Closing the checkout says nothing: the customer chose to leave, and being
  /// told "payment failed" for it prompts a call asking whether they were
  /// charged.
  String? _message(
    AppStrings s,
    PaymentProgress progress,
  ) => switch (progress) {
    PaymentIdle() || PaymentBusy() => null,
    PaymentStopped(wasDismissed: true) => null,
    PaymentStopped(:final failure) => switch (failure) {
      PaymentFailure(code: 'payment.verification_failed') =>
        s.errorPaymentVerification,
      PaymentFailure() => s.errorPaymentDeclined,
      NetworkFailure() => s.commonOffline,
      _ => s.payCouldNotStart,
    },
    // Recorded but not yet reflected: the provider's webhook is what moves a
    // booking and it has not landed. Saying "paid" here and rendering
    // "Awaiting payment" underneath would read as a bug.
    PaymentSettled(isConfirmed: false) => s.payTaken,
    PaymentSettled() => null,
  };
}
