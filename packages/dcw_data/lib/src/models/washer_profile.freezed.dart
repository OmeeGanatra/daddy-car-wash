// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'washer_profile.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$WasherProfile {

 String get userId;@WasherStatusConverter() WasherStatus get status;@SupplyModelConverter() SupplyModel get supplyModel;@KycStatusConverter() KycStatus get kycStatus; List<VehicleClass> get capabilities; double? get ratingAvg; int get ratingCount; int get jobsCompleted; String? get kitId;
/// Create a copy of WasherProfile
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WasherProfileCopyWith<WasherProfile> get copyWith => _$WasherProfileCopyWithImpl<WasherProfile>(this as WasherProfile, _$identity);

  /// Serializes this WasherProfile to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WasherProfile&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.status, status) || other.status == status)&&(identical(other.supplyModel, supplyModel) || other.supplyModel == supplyModel)&&(identical(other.kycStatus, kycStatus) || other.kycStatus == kycStatus)&&const DeepCollectionEquality().equals(other.capabilities, capabilities)&&(identical(other.ratingAvg, ratingAvg) || other.ratingAvg == ratingAvg)&&(identical(other.ratingCount, ratingCount) || other.ratingCount == ratingCount)&&(identical(other.jobsCompleted, jobsCompleted) || other.jobsCompleted == jobsCompleted)&&(identical(other.kitId, kitId) || other.kitId == kitId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,userId,status,supplyModel,kycStatus,const DeepCollectionEquality().hash(capabilities),ratingAvg,ratingCount,jobsCompleted,kitId);

@override
String toString() {
  return 'WasherProfile(userId: $userId, status: $status, supplyModel: $supplyModel, kycStatus: $kycStatus, capabilities: $capabilities, ratingAvg: $ratingAvg, ratingCount: $ratingCount, jobsCompleted: $jobsCompleted, kitId: $kitId)';
}


}

/// @nodoc
abstract mixin class $WasherProfileCopyWith<$Res>  {
  factory $WasherProfileCopyWith(WasherProfile value, $Res Function(WasherProfile) _then) = _$WasherProfileCopyWithImpl;
@useResult
$Res call({
 String userId,@WasherStatusConverter() WasherStatus status,@SupplyModelConverter() SupplyModel supplyModel,@KycStatusConverter() KycStatus kycStatus, List<VehicleClass> capabilities, double? ratingAvg, int ratingCount, int jobsCompleted, String? kitId
});




}
/// @nodoc
class _$WasherProfileCopyWithImpl<$Res>
    implements $WasherProfileCopyWith<$Res> {
  _$WasherProfileCopyWithImpl(this._self, this._then);

  final WasherProfile _self;
  final $Res Function(WasherProfile) _then;

/// Create a copy of WasherProfile
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? userId = null,Object? status = null,Object? supplyModel = null,Object? kycStatus = null,Object? capabilities = null,Object? ratingAvg = freezed,Object? ratingCount = null,Object? jobsCompleted = null,Object? kitId = freezed,}) {
  return _then(_self.copyWith(
userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as WasherStatus,supplyModel: null == supplyModel ? _self.supplyModel : supplyModel // ignore: cast_nullable_to_non_nullable
as SupplyModel,kycStatus: null == kycStatus ? _self.kycStatus : kycStatus // ignore: cast_nullable_to_non_nullable
as KycStatus,capabilities: null == capabilities ? _self.capabilities : capabilities // ignore: cast_nullable_to_non_nullable
as List<VehicleClass>,ratingAvg: freezed == ratingAvg ? _self.ratingAvg : ratingAvg // ignore: cast_nullable_to_non_nullable
as double?,ratingCount: null == ratingCount ? _self.ratingCount : ratingCount // ignore: cast_nullable_to_non_nullable
as int,jobsCompleted: null == jobsCompleted ? _self.jobsCompleted : jobsCompleted // ignore: cast_nullable_to_non_nullable
as int,kitId: freezed == kitId ? _self.kitId : kitId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [WasherProfile].
extension WasherProfilePatterns on WasherProfile {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _WasherProfile value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _WasherProfile() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _WasherProfile value)  $default,){
final _that = this;
switch (_that) {
case _WasherProfile():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _WasherProfile value)?  $default,){
final _that = this;
switch (_that) {
case _WasherProfile() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String userId, @WasherStatusConverter()  WasherStatus status, @SupplyModelConverter()  SupplyModel supplyModel, @KycStatusConverter()  KycStatus kycStatus,  List<VehicleClass> capabilities,  double? ratingAvg,  int ratingCount,  int jobsCompleted,  String? kitId)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _WasherProfile() when $default != null:
return $default(_that.userId,_that.status,_that.supplyModel,_that.kycStatus,_that.capabilities,_that.ratingAvg,_that.ratingCount,_that.jobsCompleted,_that.kitId);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String userId, @WasherStatusConverter()  WasherStatus status, @SupplyModelConverter()  SupplyModel supplyModel, @KycStatusConverter()  KycStatus kycStatus,  List<VehicleClass> capabilities,  double? ratingAvg,  int ratingCount,  int jobsCompleted,  String? kitId)  $default,) {final _that = this;
switch (_that) {
case _WasherProfile():
return $default(_that.userId,_that.status,_that.supplyModel,_that.kycStatus,_that.capabilities,_that.ratingAvg,_that.ratingCount,_that.jobsCompleted,_that.kitId);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String userId, @WasherStatusConverter()  WasherStatus status, @SupplyModelConverter()  SupplyModel supplyModel, @KycStatusConverter()  KycStatus kycStatus,  List<VehicleClass> capabilities,  double? ratingAvg,  int ratingCount,  int jobsCompleted,  String? kitId)?  $default,) {final _that = this;
switch (_that) {
case _WasherProfile() when $default != null:
return $default(_that.userId,_that.status,_that.supplyModel,_that.kycStatus,_that.capabilities,_that.ratingAvg,_that.ratingCount,_that.jobsCompleted,_that.kitId);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _WasherProfile extends WasherProfile {
  const _WasherProfile({required this.userId, @WasherStatusConverter() required this.status, @SupplyModelConverter() required this.supplyModel, @KycStatusConverter() required this.kycStatus, final  List<VehicleClass> capabilities = const <VehicleClass>[], this.ratingAvg, this.ratingCount = 0, this.jobsCompleted = 0, this.kitId}): _capabilities = capabilities,super._();
  factory _WasherProfile.fromJson(Map<String, dynamic> json) => _$WasherProfileFromJson(json);

@override final  String userId;
@override@WasherStatusConverter() final  WasherStatus status;
@override@SupplyModelConverter() final  SupplyModel supplyModel;
@override@KycStatusConverter() final  KycStatus kycStatus;
 final  List<VehicleClass> _capabilities;
@override@JsonKey() List<VehicleClass> get capabilities {
  if (_capabilities is EqualUnmodifiableListView) return _capabilities;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_capabilities);
}

@override final  double? ratingAvg;
@override@JsonKey() final  int ratingCount;
@override@JsonKey() final  int jobsCompleted;
@override final  String? kitId;

/// Create a copy of WasherProfile
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$WasherProfileCopyWith<_WasherProfile> get copyWith => __$WasherProfileCopyWithImpl<_WasherProfile>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$WasherProfileToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _WasherProfile&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.status, status) || other.status == status)&&(identical(other.supplyModel, supplyModel) || other.supplyModel == supplyModel)&&(identical(other.kycStatus, kycStatus) || other.kycStatus == kycStatus)&&const DeepCollectionEquality().equals(other._capabilities, _capabilities)&&(identical(other.ratingAvg, ratingAvg) || other.ratingAvg == ratingAvg)&&(identical(other.ratingCount, ratingCount) || other.ratingCount == ratingCount)&&(identical(other.jobsCompleted, jobsCompleted) || other.jobsCompleted == jobsCompleted)&&(identical(other.kitId, kitId) || other.kitId == kitId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,userId,status,supplyModel,kycStatus,const DeepCollectionEquality().hash(_capabilities),ratingAvg,ratingCount,jobsCompleted,kitId);

@override
String toString() {
  return 'WasherProfile(userId: $userId, status: $status, supplyModel: $supplyModel, kycStatus: $kycStatus, capabilities: $capabilities, ratingAvg: $ratingAvg, ratingCount: $ratingCount, jobsCompleted: $jobsCompleted, kitId: $kitId)';
}


}

/// @nodoc
abstract mixin class _$WasherProfileCopyWith<$Res> implements $WasherProfileCopyWith<$Res> {
  factory _$WasherProfileCopyWith(_WasherProfile value, $Res Function(_WasherProfile) _then) = __$WasherProfileCopyWithImpl;
@override @useResult
$Res call({
 String userId,@WasherStatusConverter() WasherStatus status,@SupplyModelConverter() SupplyModel supplyModel,@KycStatusConverter() KycStatus kycStatus, List<VehicleClass> capabilities, double? ratingAvg, int ratingCount, int jobsCompleted, String? kitId
});




}
/// @nodoc
class __$WasherProfileCopyWithImpl<$Res>
    implements _$WasherProfileCopyWith<$Res> {
  __$WasherProfileCopyWithImpl(this._self, this._then);

  final _WasherProfile _self;
  final $Res Function(_WasherProfile) _then;

/// Create a copy of WasherProfile
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? userId = null,Object? status = null,Object? supplyModel = null,Object? kycStatus = null,Object? capabilities = null,Object? ratingAvg = freezed,Object? ratingCount = null,Object? jobsCompleted = null,Object? kitId = freezed,}) {
  return _then(_WasherProfile(
userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as WasherStatus,supplyModel: null == supplyModel ? _self.supplyModel : supplyModel // ignore: cast_nullable_to_non_nullable
as SupplyModel,kycStatus: null == kycStatus ? _self.kycStatus : kycStatus // ignore: cast_nullable_to_non_nullable
as KycStatus,capabilities: null == capabilities ? _self._capabilities : capabilities // ignore: cast_nullable_to_non_nullable
as List<VehicleClass>,ratingAvg: freezed == ratingAvg ? _self.ratingAvg : ratingAvg // ignore: cast_nullable_to_non_nullable
as double?,ratingCount: null == ratingCount ? _self.ratingCount : ratingCount // ignore: cast_nullable_to_non_nullable
as int,jobsCompleted: null == jobsCompleted ? _self.jobsCompleted : jobsCompleted // ignore: cast_nullable_to_non_nullable
as int,kitId: freezed == kitId ? _self.kitId : kitId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
