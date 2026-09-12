// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'quote.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_QuoteAddonLine _$QuoteAddonLineFromJson(Map<String, dynamic> json) =>
    _QuoteAddonLine(
      addonId: json['addon_id'] as String,
      label: json['label'] as String,
      amount: const PaiseConverter().fromJson((json['amount'] as num).toInt()),
    );

Map<String, dynamic> _$QuoteAddonLineToJson(_QuoteAddonLine instance) =>
    <String, dynamic>{
      'addon_id': instance.addonId,
      'label': instance.label,
      'amount': const PaiseConverter().toJson(instance.amount),
    };

_Quote _$QuoteFromJson(Map<String, dynamic> json) => _Quote(
  serviceId: json['service_id'] as String,
  serviceName: json['service_name'] as String,
  durationMinutes: (json['duration_minutes'] as num).toInt(),
  vehicleId: json['vehicle_id'] as String,
  addressId: json['address_id'] as String,
  zoneId: json['zone_id'] as String,
  zoneName: json['zone_name'] as String,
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
  addons:
      (json['addons'] as List<dynamic>?)
          ?.map((e) => QuoteAddonLine.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <QuoteAddonLine>[],
  couponCode: json['coupon_code'] as String?,
  couponId: json['coupon_id'] as String?,
  couponError: json['coupon_error'] as String?,
  vehicleLabel: json['vehicle_label'] as String?,
);

Map<String, dynamic> _$QuoteToJson(_Quote instance) => <String, dynamic>{
  'service_id': instance.serviceId,
  'service_name': instance.serviceName,
  'duration_minutes': instance.durationMinutes,
  'vehicle_id': instance.vehicleId,
  'address_id': instance.addressId,
  'zone_id': instance.zoneId,
  'zone_name': instance.zoneName,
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
  'addons': instance.addons,
  'coupon_code': ?instance.couponCode,
  'coupon_id': ?instance.couponId,
  'coupon_error': ?instance.couponError,
  'vehicle_label': ?instance.vehicleLabel,
};
