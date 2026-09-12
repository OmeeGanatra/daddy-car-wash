// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'washer_profile.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_WasherProfile _$WasherProfileFromJson(Map<String, dynamic> json) =>
    _WasherProfile(
      userId: json['user_id'] as String,
      status: const WasherStatusConverter().fromJson(json['status'] as String),
      supplyModel: const SupplyModelConverter().fromJson(
        json['supply_model'] as String,
      ),
      kycStatus: const KycStatusConverter().fromJson(
        json['kyc_status'] as String,
      ),
      capabilities:
          (json['capabilities'] as List<dynamic>?)
              ?.map((e) => $enumDecode(_$VehicleClassEnumMap, e))
              .toList() ??
          const <VehicleClass>[],
      ratingAvg: (json['rating_avg'] as num?)?.toDouble(),
      ratingCount: (json['rating_count'] as num?)?.toInt() ?? 0,
      jobsCompleted: (json['jobs_completed'] as num?)?.toInt() ?? 0,
      kitId: json['kit_id'] as String?,
    );

Map<String, dynamic> _$WasherProfileToJson(_WasherProfile instance) =>
    <String, dynamic>{
      'user_id': instance.userId,
      'status': const WasherStatusConverter().toJson(instance.status),
      'supply_model': const SupplyModelConverter().toJson(instance.supplyModel),
      'kyc_status': const KycStatusConverter().toJson(instance.kycStatus),
      'capabilities': instance.capabilities
          .map((e) => _$VehicleClassEnumMap[e]!)
          .toList(),
      'rating_avg': ?instance.ratingAvg,
      'rating_count': instance.ratingCount,
      'jobs_completed': instance.jobsCompleted,
      'kit_id': ?instance.kitId,
    };

const _$VehicleClassEnumMap = {
  VehicleClass.hatchback: 'hatchback',
  VehicleClass.sedan: 'sedan',
  VehicleClass.suv: 'suv',
  VehicleClass.luxury: 'luxury',
  VehicleClass.bike: 'bike',
};
