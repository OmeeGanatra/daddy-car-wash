import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/src/converters/json_converters.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'booking.freezed.dart';
part 'booking.g.dart';

/// A booking, as the customer app reads it.
///
/// Every money field is the immutable snapshot taken at creation, never a
/// recomputation from the current catalogue. A price change tomorrow does not
/// rewrite what someone agreed to today.
@freezed
abstract class Booking with _$Booking {
  const factory Booking({
    required String id,
    required String bookingCode,
    @BookingStatusConverter() required BookingStatus status,
    required DateTime scheduledStart,
    required DateTime scheduledEnd,
    @PaymentModeConverter() required PaymentMode paymentMode,
    @PaymentStatusConverter() required PaymentStatus paymentStatus,
    @PaiseConverter() required Paise basePricePaise,
    @PaiseConverter() required Paise addonsPricePaise,
    @PaiseConverter() required Paise travelFeePaise,
    @PaiseConverter() required Paise surgeUpliftPaise,
    @PaiseConverter() required Paise discountPaise,
    @PaiseConverter() required Paise subtotalPaise,
    @PaiseConverter() required Paise gstPaise,
    @PaiseConverter() required Paise roundOffPaise,
    @PaiseConverter() required Paise totalPaise,
    required int surgeMultiplierBps,
    required int gstRateBps,

    /// Needed to offer other slots when rescheduling: slots are per zone,
    /// and a move across zones is refused because the travel fee and the
    /// washer pool are both zone-derived.
    String? zoneId,
    String? serviceName,
    String? vehicleLabel,
    String? addressLine,
    String? washerName,
    String? customerNotes,
    int? rating,
  }) = _Booking;

  const Booking._();

  factory Booking.fromJson(Map<String, dynamic> json) =>
      _$BookingFromJson(json);

  bool get isUpcoming =>
      !status.isTerminal && status != BookingStatus.completed;
  bool get needsPayment => status == BookingStatus.pendingPayment;
  bool get holdsWasher => status.holdsWasher;

  /// What the customer should understand is happening, in their words.
  String get statusLabel => switch (status) {
    BookingStatus.draft => 'Not submitted',
    BookingStatus.pendingPayment => 'Awaiting payment',
    BookingStatus.confirmed => 'Confirmed',
    BookingStatus.assigned => 'Washer assigned',
    BookingStatus.washerEnRoute => 'On the way',
    BookingStatus.washerArrived => 'Arrived',
    BookingStatus.inProgress => 'Washing now',
    BookingStatus.completed => 'Completed',
    BookingStatus.closed => 'Completed',
    BookingStatus.cancelledByCustomer => 'Cancelled',
    BookingStatus.cancelledByOps => 'Cancelled by us',
    BookingStatus.noShowCustomer => 'Missed',
    BookingStatus.noShowWasher => 'Washer did not arrive',
    BookingStatus.failedPayment => 'Payment failed',
    BookingStatus.disputed => 'Under review',
  };
}
