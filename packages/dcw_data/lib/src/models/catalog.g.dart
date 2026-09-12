// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'catalog.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ServiceOffering _$ServiceOfferingFromJson(Map<String, dynamic> json) =>
    _ServiceOffering(
      id: json['id'] as String,
      name: json['name'] as String,
      slug: json['slug'] as String,
      durationMinutes: (json['duration_minutes'] as num).toInt(),
      basePrice: const PaiseConverter().fromJson(
        (json['base_price'] as num).toInt(),
      ),
      description: json['description'] as String?,
      imageUrl: json['image_url'] as String?,
      waterLitresEstimate: (json['water_litres_estimate'] as num?)?.toDouble(),
      sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
    );

Map<String, dynamic> _$ServiceOfferingToJson(_ServiceOffering instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'slug': instance.slug,
      'duration_minutes': instance.durationMinutes,
      'base_price': const PaiseConverter().toJson(instance.basePrice),
      'description': ?instance.description,
      'image_url': ?instance.imageUrl,
      'water_litres_estimate': ?instance.waterLitresEstimate,
      'sort_order': instance.sortOrder,
    };

_AddonOffering _$AddonOfferingFromJson(Map<String, dynamic> json) =>
    _AddonOffering(
      id: json['id'] as String,
      name: json['name'] as String,
      slug: json['slug'] as String,
      price: const PaiseConverter().fromJson((json['price'] as num).toInt()),
      description: json['description'] as String?,
      durationMinutes: (json['duration_minutes'] as num?)?.toInt() ?? 0,
    );

Map<String, dynamic> _$AddonOfferingToJson(_AddonOffering instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'slug': instance.slug,
      'price': const PaiseConverter().toJson(instance.price),
      'description': ?instance.description,
      'duration_minutes': instance.durationMinutes,
    };

_BookingSlot _$BookingSlotFromJson(Map<String, dynamic> json) => _BookingSlot(
  id: json['id'] as String,
  slotDate: DateTime.parse(json['slot_date'] as String),
  startTime: json['start_time'] as String,
  endTime: json['end_time'] as String,
  capacity: (json['capacity'] as num).toInt(),
  bookedCount: (json['booked_count'] as num).toInt(),
);

Map<String, dynamic> _$BookingSlotToJson(_BookingSlot instance) =>
    <String, dynamic>{
      'id': instance.id,
      'slot_date': instance.slotDate.toIso8601String(),
      'start_time': instance.startTime,
      'end_time': instance.endTime,
      'capacity': instance.capacity,
      'booked_count': instance.bookedCount,
    };
