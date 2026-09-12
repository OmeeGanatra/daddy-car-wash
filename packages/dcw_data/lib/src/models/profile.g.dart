// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'profile.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Profile _$ProfileFromJson(Map<String, dynamic> json) => _Profile(
  id: json['id'] as String,
  firebaseUid: json['firebase_uid'] as String,
  phone: json['phone'] as String,
  role: const UserRoleConverter().fromJson(json['role'] as String),
  fullName: json['full_name'] as String?,
  email: json['email'] as String?,
  avatarUrl: json['avatar_url'] as String?,
  referralCode: json['referral_code'] as String?,
  locale: json['locale'] as String? ?? 'en_IN',
  createdAt: json['created_at'] == null
      ? null
      : DateTime.parse(json['created_at'] as String),
);

Map<String, dynamic> _$ProfileToJson(_Profile instance) => <String, dynamic>{
  'id': instance.id,
  'firebase_uid': instance.firebaseUid,
  'phone': instance.phone,
  'role': const UserRoleConverter().toJson(instance.role),
  'full_name': ?instance.fullName,
  'email': ?instance.email,
  'avatar_url': ?instance.avatarUrl,
  'referral_code': ?instance.referralCode,
  'locale': instance.locale,
  'created_at': ?instance.createdAt?.toIso8601String(),
};
