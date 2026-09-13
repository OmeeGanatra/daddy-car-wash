// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'booking.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Booking _$BookingFromJson(Map<String, dynamic> json) => _Booking(
  id: json['id'] as String,
  bookingCode: json['booking_code'] as String,
  status: const BookingStatusConverter().fromJson(json['status'] as String),
  scheduledStart: DateTime.parse(json['scheduled_start'] as String),
  scheduledEnd: DateTime.parse(json['scheduled_end'] as String),
  paymentMode: const PaymentModeConverter().fromJson(
    json['payment_mode'] as String,
  ),
  paymentStatus: const PaymentStatusConverter().fromJson(
    json['payment_status'] as String,
  ),
  basePricePaise: const PaiseConverter().fromJson(
    (json['base_price_paise'] as num).toInt(),
  ),
  addonsPricePaise: const PaiseConverter().fromJson(
    (json['addons_price_paise'] as num).toInt(),
  ),
  travelFeePaise: const PaiseConverter().fromJson(
    (json['travel_fee_paise'] as num).toInt(),
  ),
  surgeUpliftPaise: const PaiseConverter().fromJson(
    (json['surge_uplift_paise'] as num).toInt(),
  ),
  discountPaise: const PaiseConverter().fromJson(
    (json['discount_paise'] as num).toInt(),
  ),
  subtotalPaise: const PaiseConverter().fromJson(
    (json['subtotal_paise'] as num).toInt(),
  ),
  gstPaise: const PaiseConverter().fromJson((json['gst_paise'] as num).toInt()),
  roundOffPaise: const PaiseConverter().fromJson(
    (json['round_off_paise'] as num).toInt(),
  ),
  totalPaise: const PaiseConverter().fromJson(
    (json['total_paise'] as num).toInt(),
  ),
  surgeMultiplierBps: (json['surge_multiplier_bps'] as num).toInt(),
  gstRateBps: (json['gst_rate_bps'] as num).toInt(),
  zoneId: json['zone_id'] as String?,
  serviceName: json['service_name'] as String?,
  vehicleLabel: json['vehicle_label'] as String?,
  addressLine: json['address_line'] as String?,
  washerName: json['washer_name'] as String?,
  customerNotes: json['customer_notes'] as String?,
  rating: (json['rating'] as num?)?.toInt(),
);

Map<String, dynamic> _$BookingToJson(_Booking instance) => <String, dynamic>{
  'id': instance.id,
  'booking_code': instance.bookingCode,
  'status': const BookingStatusConverter().toJson(instance.status),
  'scheduled_start': instance.scheduledStart.toIso8601String(),
  'scheduled_end': instance.scheduledEnd.toIso8601String(),
  'payment_mode': const PaymentModeConverter().toJson(instance.paymentMode),
  'payment_status': const PaymentStatusConverter().toJson(
    instance.paymentStatus,
  ),
  'base_price_paise': const PaiseConverter().toJson(instance.basePricePaise),
  'addons_price_paise': const PaiseConverter().toJson(
    instance.addonsPricePaise,
  ),
  'travel_fee_paise': const PaiseConverter().toJson(instance.travelFeePaise),
  'surge_uplift_paise': const PaiseConverter().toJson(
    instance.surgeUpliftPaise,
  ),
  'discount_paise': const PaiseConverter().toJson(instance.discountPaise),
  'subtotal_paise': const PaiseConverter().toJson(instance.subtotalPaise),
  'gst_paise': const PaiseConverter().toJson(instance.gstPaise),
  'round_off_paise': const PaiseConverter().toJson(instance.roundOffPaise),
  'total_paise': const PaiseConverter().toJson(instance.totalPaise),
  'surge_multiplier_bps': instance.surgeMultiplierBps,
  'gst_rate_bps': instance.gstRateBps,
  'zone_id': ?instance.zoneId,
  'service_name': ?instance.serviceName,
  'vehicle_label': ?instance.vehicleLabel,
  'address_line': ?instance.addressLine,
  'washer_name': ?instance.washerName,
  'customer_notes': ?instance.customerNotes,
  'rating': ?instance.rating,
};
