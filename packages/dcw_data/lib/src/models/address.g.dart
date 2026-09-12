// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'address.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Address _$AddressFromJson(Map<String, dynamic> json) => _Address(
  id: json['id'] as String,
  userId: json['user_id'] as String,
  line1: json['line1'] as String,
  city: json['city'] as String,
  state: json['state'] as String,
  pincode: json['pincode'] as String,
  location: const LatLngConverter().fromJson(
    json['location'] as Map<String, dynamic>,
  ),
  label: json['label'] as String?,
  line2: json['line2'] as String?,
  landmark: json['landmark'] as String?,
  parkingNotes: json['parking_notes'] as String?,
  gateAccessNotes: json['gate_access_notes'] as String?,
  isDefault: json['is_default'] as bool? ?? false,
);

Map<String, dynamic> _$AddressToJson(_Address instance) => <String, dynamic>{
  'id': instance.id,
  'user_id': instance.userId,
  'line1': instance.line1,
  'city': instance.city,
  'state': instance.state,
  'pincode': instance.pincode,
  'location': const LatLngConverter().toJson(instance.location),
  'label': ?instance.label,
  'line2': ?instance.line2,
  'landmark': ?instance.landmark,
  'parking_notes': ?instance.parkingNotes,
  'gate_access_notes': ?instance.gateAccessNotes,
  'is_default': instance.isDefault,
};
