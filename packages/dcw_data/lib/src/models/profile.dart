import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/src/converters/json_converters.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'profile.freezed.dart';
part 'profile.g.dart';

/// A person.
///
/// `id` is the internal uuid every foreign key points at; `firebaseUid` is the
/// authentication subject. Keeping both is what lets the schema use narrow
/// uuid keys while Firebase owns identity. See DECISIONS.md D004.
@freezed
abstract class Profile with _$Profile {
  const factory Profile({
    required String id,
    required String firebaseUid,
    required String phone,
    @UserRoleConverter() required UserRole role,
    String? fullName,
    String? email,
    String? avatarUrl,
    String? referralCode,
    @Default('en_IN') String locale,
    DateTime? createdAt,
  }) = _Profile;

  const Profile._();

  factory Profile.fromJson(Map<String, dynamic> json) =>
      _$ProfileFromJson(json);

  /// Whether this person has finished the details the app needs before they
  /// can book anything.
  bool get isComplete => (fullName ?? '').trim().length >= 2;

  /// Phone with the middle digits hidden, for anywhere it might be logged.
  String get maskedPhone => Validators.maskPhone(phone);
}
