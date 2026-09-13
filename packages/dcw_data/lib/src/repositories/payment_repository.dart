import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/src/repositories/error_mapping.dart';
import 'package:meta/meta.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// An order at the payment provider, ready for a checkout to open on.
///
/// The merchant key arrives with the order rather than being compiled into the
/// app. It is public by design — every checkout SDK needs it in the client —
/// but shipping it in the bundle would mean a rebuild to rotate it, and a
/// build that is configured for payments even when the backend is not.
@immutable
class PaymentOrder {
  const PaymentOrder({
    required this.orderId,
    required this.amount,
    required this.currency,
    required this.keyId,
    required this.bookingCode,
  });

  factory PaymentOrder.fromJson(Map<String, dynamic> json) => PaymentOrder(
    orderId: json['order_id']! as String,
    amount: Paise((json['amount']! as num).toInt()),
    currency: json['currency'] as String? ?? 'INR',
    keyId: json['key_id']! as String,
    bookingCode: json['booking_code'] as String? ?? '',
  );

  final String orderId;
  final Paise amount;
  final String currency;
  final String keyId;

  /// Shown in the checkout so the customer recognises what they are paying
  /// for, and used as the provider's receipt reference.
  final String bookingCode;
}

/// What the provider's checkout handed back after a successful payment.
///
/// Worth nothing on its own: the signature is what makes it a claim the server
/// will act on, and the server checks it against a secret this app never sees.
@immutable
class CheckoutOutcome {
  const CheckoutOutcome({
    required this.paymentId,
    required this.signature,
    this.method,
  });

  final String paymentId;
  final String signature;

  /// "card", "upi", "netbanking" — recorded, never acted on.
  final String? method;
}

/// Starting and confirming an online payment.
abstract interface class PaymentRepository {
  /// Creates an order for a booking that is awaiting payment.
  ///
  /// The amount is the server's; nothing here can name it.
  Future<Result<PaymentOrder>> startPayment(String bookingId);

  /// Reports a completed checkout, and returns where the booking ended up.
  ///
  /// A hint rather than the truth: the provider's webhook is authoritative and
  /// will settle the booking whether or not this call ever happens. It exists
  /// because the webhook takes seconds or minutes, and a customer who has just
  /// paid should not be watching a spinner for either.
  ///
  /// Which means the honest answer can still be [BookingStatus.pendingPayment]
  /// — the payment is recorded and the booking simply has not moved yet.
  Future<Result<BookingStatus>> confirmPayment({
    required String bookingId,
    required PaymentOrder order,
    required CheckoutOutcome outcome,
  });
}

class SupabasePaymentRepository implements PaymentRepository {
  SupabasePaymentRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<Result<PaymentOrder>> startPayment(String bookingId) =>
      guard(() async {
        final response = await _client.functions.invoke(
          'create-payment-order',
          body: {'booking_id': bookingId},
        );
        return PaymentOrder.fromJson(response.data as Map<String, dynamic>);
      });

  @override
  Future<Result<BookingStatus>> confirmPayment({
    required String bookingId,
    required PaymentOrder order,
    required CheckoutOutcome outcome,
  }) => guard(() async {
    final response = await _client.functions.invoke(
      'confirm-payment',
      body: {
        'booking_id': bookingId,
        'razorpay_order_id': order.orderId,
        'razorpay_payment_id': outcome.paymentId,
        'razorpay_signature': outcome.signature,
        'method': ?outcome.method,
      },
    );
    final data = response.data as Map<String, dynamic>;
    return BookingStatus.fromWire(data['status']! as String);
  });
}
