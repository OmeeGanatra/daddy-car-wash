import 'package:customer/features/payment/checkout.dart';
import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
// Riverpod 3 moved the family provider types out of the flutter_riverpod
// barrel, and the analyzer wants this one named rather than inferred.
import 'package:riverpod/misc.dart' show NotifierProviderFamily;

/// Where an attempt to pay for one booking has got to.
@immutable
sealed class PaymentProgress {
  const PaymentProgress();
}

/// Nothing in flight.
final class PaymentIdle extends PaymentProgress {
  const PaymentIdle();
}

/// Talking to the server, or waiting on the checkout.
final class PaymentBusy extends PaymentProgress {
  const PaymentBusy();
}

/// The payment is recorded. [status] is what the server says the booking is
/// *now*, which is not always confirmed: the provider's webhook is what moves
/// a booking, and it may not have arrived yet.
final class PaymentSettled extends PaymentProgress {
  const PaymentSettled(this.status);

  final BookingStatus status;

  /// Whether the booking has actually moved off awaiting-payment.
  bool get isConfirmed => status != BookingStatus.pendingPayment;
}

/// The attempt stopped. [failure] is null when the customer simply closed the
/// checkout, which is a choice rather than an error and is not reported as
/// one.
final class PaymentStopped extends PaymentProgress {
  const PaymentStopped([this.failure]);

  final DcwFailure? failure;

  bool get wasDismissed => failure == null;
}

/// Drives one booking's payment: order, checkout, confirmation.
///
/// autoDispose, so leaving the screen forgets a half-finished attempt rather
/// than showing it again later — and explicitly, because Riverpod's manual
/// family API does not default to it (D109).
class PaymentController extends Notifier<PaymentProgress> {
  PaymentController(this.bookingId);

  final String bookingId;

  @override
  PaymentProgress build() => const PaymentIdle();

  /// Creates an order, opens [launch], and reports the result to the server.
  ///
  /// Nothing here decides whether the booking is paid. The server records the
  /// payment and answers with the booking's status; the most this knows is
  /// what it was told.
  Future<void> pay(CheckoutLauncher launch) async {
    if (state is PaymentBusy) return;
    state = const PaymentBusy();

    final payments = ref.read(paymentRepositoryProvider);
    final started = await payments.startPayment(bookingId);

    final order = started.valueOrNull;
    if (order == null) {
      state = PaymentStopped(started.failureOrNull);
      return;
    }

    final result = await launch(order);
    switch (result) {
      case CheckoutDismissed():
        // They chose to leave. Telling somebody their payment failed when they
        // closed the sheet is how support tickets asking "was I charged?" get
        // written.
        state = const PaymentStopped();
      case CheckoutRefused():
        state = const PaymentStopped(PaymentFailure.declined());
      case CheckoutSucceeded(:final outcome):
        final confirmed = await payments.confirmPayment(
          bookingId: bookingId,
          order: order,
          outcome: outcome,
        );
        confirmed.fold(
          (status) {
            state = PaymentSettled(status);
            // The booking's own providers are stale the moment this returns.
            ref
              ..invalidate(bookingByIdProvider(bookingId))
              ..invalidate(myBookingsProvider);
          },
          (failure) => state = PaymentStopped(failure),
        );
    }
  }
}

final NotifierProviderFamily<PaymentController, PaymentProgress, String>
paymentControllerProvider = NotifierProvider.autoDispose
    .family<PaymentController, PaymentProgress, String>(PaymentController.new);
