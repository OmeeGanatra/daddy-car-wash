// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'vehicle.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Vehicle _$VehicleFromJson(Map<String, dynamic> json) => _Vehicle(
  id: json['id'] as String,
  userId: json['user_id'] as String,
  make: json['make'] as String,
  model: json['model'] as String,
  registrationNo: json['registration_no'] as String,
  vehicleClass: const VehicleClassConverter().fromJson(
    json['vehicle_class'] as String,
  ),
  year: (json['year'] as num?)?.toInt(),
  color: json['color'] as String?,
  photoUrl: json['photo_url'] as String?,
  isDefault: json['is_default'] as bool? ?? false,
);

Map<String, dynamic> _$VehicleToJson(_Vehicle instance) => <String, dynamic>{
  'id': instance.id,
  'user_id': instance.userId,
  'make': instance.make,
  'model': instance.model,
  'registration_no': instance.registrationNo,
  'vehicle_class': const VehicleClassConverter().toJson(instance.vehicleClass),
  'year': ?instance.year,
  'color': ?instance.color,
  'photo_url': ?instance.photoUrl,
  'is_default': instance.isDefault,
};
