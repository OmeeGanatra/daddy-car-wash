// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'earnings.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$JobEarning {

 String get id; String get bookingId;@SupplyModelConverter() SupplyModel get supplyModel;@PaiseConverter() Paise get grossPaise;@PaiseConverter() Paise get commissionPaise;@PaiseConverter() Paise get incentivePaise;@PaiseConverter() Paise get tcsPaise;@PaiseConverter() Paise get tds194oPaise;@PaiseConverter() Paise get gstOnCommissionPaise;@PaiseConverter() Paise get netPaise; DateTime get createdAt; String? get payoutId; String? get bookingCode;
/// Create a copy of JobEarning
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$JobEarningCopyWith<JobEarning> get copyWith => _$JobEarningCopyWithImpl<JobEarning>(this as JobEarning, _$identity);

  /// Serializes this JobEarning to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is JobEarning&&(identical(other.id, id) || other.id == id)&&(identical(other.bookingId, bookingId) || other.bookingId == bookingId)&&(identical(other.supplyModel, supplyModel) || other.supplyModel == supplyModel)&&(identical(other.grossPaise, grossPaise) || other.grossPaise == grossPaise)&&(identical(other.commissionPaise, commissionPaise) || other.commissionPaise == commissionPaise)&&(identical(other.incentivePaise, incentivePaise) || other.incentivePaise == incentivePaise)&&(identical(other.tcsPaise, tcsPaise) || other.tcsPaise == tcsPaise)&&(identical(other.tds194oPaise, tds194oPaise) || other.tds194oPaise == tds194oPaise)&&(identical(other.gstOnCommissionPaise, gstOnCommissionPaise) || other.gstOnCommissionPaise == gstOnCommissionPaise)&&(identical(other.netPaise, netPaise) || other.netPaise == netPaise)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.payoutId, payoutId) || other.payoutId == payoutId)&&(identical(other.bookingCode, bookingCode) || other.bookingCode == bookingCode));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,bookingId,supplyModel,grossPaise,commissionPaise,incentivePaise,tcsPaise,tds194oPaise,gstOnCommissionPaise,netPaise,createdAt,payoutId,bookingCode);

@override
String toString() {
  return 'JobEarning(id: $id, bookingId: $bookingId, supplyModel: $supplyModel, grossPaise: $grossPaise, commissionPaise: $commissionPaise, incentivePaise: $incentivePaise, tcsPaise: $tcsPaise, tds194oPaise: $tds194oPaise, gstOnCommissionPaise: $gstOnCommissionPaise, netPaise: $netPaise, createdAt: $createdAt, payoutId: $payoutId, bookingCode: $bookingCode)';
}


}

/// @nodoc
abstract mixin class $JobEarningCopyWith<$Res>  {
  factory $JobEarningCopyWith(JobEarning value, $Res Function(JobEarning) _then) = _$JobEarningCopyWithImpl;
@useResult
$Res call({
 String id, String bookingId,@SupplyModelConverter() SupplyModel supplyModel,@PaiseConverter() Paise grossPaise,@PaiseConverter() Paise commissionPaise,@PaiseConverter() Paise incentivePaise,@PaiseConverter() Paise tcsPaise,@PaiseConverter() Paise tds194oPaise,@PaiseConverter() Paise gstOnCommissionPaise,@PaiseConverter() Paise netPaise, DateTime createdAt, String? payoutId, String? bookingCode
});




}
/// @nodoc
class _$JobEarningCopyWithImpl<$Res>
    implements $JobEarningCopyWith<$Res> {
  _$JobEarningCopyWithImpl(this._self, this._then);

  final JobEarning _self;
  final $Res Function(JobEarning) _then;

/// Create a copy of JobEarning
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? bookingId = null,Object? supplyModel = null,Object? grossPaise = null,Object? commissionPaise = null,Object? incentivePaise = null,Object? tcsPaise = null,Object? tds194oPaise = null,Object? gstOnCommissionPaise = null,Object? netPaise = null,Object? createdAt = null,Object? payoutId = freezed,Object? bookingCode = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,bookingId: null == bookingId ? _self.bookingId : bookingId // ignore: cast_nullable_to_non_nullable
as String,supplyModel: null == supplyModel ? _self.supplyModel : supplyModel // ignore: cast_nullable_to_non_nullable
as SupplyModel,grossPaise: null == grossPaise ? _self.grossPaise : grossPaise // ignore: cast_nullable_to_non_nullable
as Paise,commissionPaise: null == commissionPaise ? _self.commissionPaise : commissionPaise // ignore: cast_nullable_to_non_nullable
as Paise,incentivePaise: null == incentivePaise ? _self.incentivePaise : incentivePaise // ignore: cast_nullable_to_non_nullable
as Paise,tcsPaise: null == tcsPaise ? _self.tcsPaise : tcsPaise // ignore: cast_nullable_to_non_nullable
as Paise,tds194oPaise: null == tds194oPaise ? _self.tds194oPaise : tds194oPaise // ignore: cast_nullable_to_non_nullable
as Paise,gstOnCommissionPaise: null == gstOnCommissionPaise ? _self.gstOnCommissionPaise : gstOnCommissionPaise // ignore: cast_nullable_to_non_nullable
as Paise,netPaise: null == netPaise ? _self.netPaise : netPaise // ignore: cast_nullable_to_non_nullable
as Paise,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,payoutId: freezed == payoutId ? _self.payoutId : payoutId // ignore: cast_nullable_to_non_nullable
as String?,bookingCode: freezed == bookingCode ? _self.bookingCode : bookingCode // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [JobEarning].
extension JobEarningPatterns on JobEarning {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _JobEarning value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _JobEarning() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _JobEarning value)  $default,){
final _that = this;
switch (_that) {
case _JobEarning():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _JobEarning value)?  $default,){
final _that = this;
switch (_that) {
case _JobEarning() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String bookingId, @SupplyModelConverter()  SupplyModel supplyModel, @PaiseConverter()  Paise grossPaise, @PaiseConverter()  Paise commissionPaise, @PaiseConverter()  Paise incentivePaise, @PaiseConverter()  Paise tcsPaise, @PaiseConverter()  Paise tds194oPaise, @PaiseConverter()  Paise gstOnCommissionPaise, @PaiseConverter()  Paise netPaise,  DateTime createdAt,  String? payoutId,  String? bookingCode)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _JobEarning() when $default != null:
return $default(_that.id,_that.bookingId,_that.supplyModel,_that.grossPaise,_that.commissionPaise,_that.incentivePaise,_that.tcsPaise,_that.tds194oPaise,_that.gstOnCommissionPaise,_that.netPaise,_that.createdAt,_that.payoutId,_that.bookingCode);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String bookingId, @SupplyModelConverter()  SupplyModel supplyModel, @PaiseConverter()  Paise grossPaise, @PaiseConverter()  Paise commissionPaise, @PaiseConverter()  Paise incentivePaise, @PaiseConverter()  Paise tcsPaise, @PaiseConverter()  Paise tds194oPaise, @PaiseConverter()  Paise gstOnCommissionPaise, @PaiseConverter()  Paise netPaise,  DateTime createdAt,  String? payoutId,  String? bookingCode)  $default,) {final _that = this;
switch (_that) {
case _JobEarning():
return $default(_that.id,_that.bookingId,_that.supplyModel,_that.grossPaise,_that.commissionPaise,_that.incentivePaise,_that.tcsPaise,_that.tds194oPaise,_that.gstOnCommissionPaise,_that.netPaise,_that.createdAt,_that.payoutId,_that.bookingCode);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String bookingId, @SupplyModelConverter()  SupplyModel supplyModel, @PaiseConverter()  Paise grossPaise, @PaiseConverter()  Paise commissionPaise, @PaiseConverter()  Paise incentivePaise, @PaiseConverter()  Paise tcsPaise, @PaiseConverter()  Paise tds194oPaise, @PaiseConverter()  Paise gstOnCommissionPaise, @PaiseConverter()  Paise netPaise,  DateTime createdAt,  String? payoutId,  String? bookingCode)?  $default,) {final _that = this;
switch (_that) {
case _JobEarning() when $default != null:
return $default(_that.id,_that.bookingId,_that.supplyModel,_that.grossPaise,_that.commissionPaise,_that.incentivePaise,_that.tcsPaise,_that.tds194oPaise,_that.gstOnCommissionPaise,_that.netPaise,_that.createdAt,_that.payoutId,_that.bookingCode);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _JobEarning extends JobEarning {
  const _JobEarning({required this.id, required this.bookingId, @SupplyModelConverter() required this.supplyModel, @PaiseConverter() required this.grossPaise, @PaiseConverter() required this.commissionPaise, @PaiseConverter() required this.incentivePaise, @PaiseConverter() required this.tcsPaise, @PaiseConverter() required this.tds194oPaise, @PaiseConverter() required this.gstOnCommissionPaise, @PaiseConverter() required this.netPaise, required this.createdAt, this.payoutId, this.bookingCode}): super._();
  factory _JobEarning.fromJson(Map<String, dynamic> json) => _$JobEarningFromJson(json);

@override final  String id;
@override final  String bookingId;
@override@SupplyModelConverter() final  SupplyModel supplyModel;
@override@PaiseConverter() final  Paise grossPaise;
@override@PaiseConverter() final  Paise commissionPaise;
@override@PaiseConverter() final  Paise incentivePaise;
@override@PaiseConverter() final  Paise tcsPaise;
@override@PaiseConverter() final  Paise tds194oPaise;
@override@PaiseConverter() final  Paise gstOnCommissionPaise;
@override@PaiseConverter() final  Paise netPaise;
@override final  DateTime createdAt;
@override final  String? payoutId;
@override final  String? bookingCode;

/// Create a copy of JobEarning
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$JobEarningCopyWith<_JobEarning> get copyWith => __$JobEarningCopyWithImpl<_JobEarning>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$JobEarningToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _JobEarning&&(identical(other.id, id) || other.id == id)&&(identical(other.bookingId, bookingId) || other.bookingId == bookingId)&&(identical(other.supplyModel, supplyModel) || other.supplyModel == supplyModel)&&(identical(other.grossPaise, grossPaise) || other.grossPaise == grossPaise)&&(identical(other.commissionPaise, commissionPaise) || other.commissionPaise == commissionPaise)&&(identical(other.incentivePaise, incentivePaise) || other.incentivePaise == incentivePaise)&&(identical(other.tcsPaise, tcsPaise) || other.tcsPaise == tcsPaise)&&(identical(other.tds194oPaise, tds194oPaise) || other.tds194oPaise == tds194oPaise)&&(identical(other.gstOnCommissionPaise, gstOnCommissionPaise) || other.gstOnCommissionPaise == gstOnCommissionPaise)&&(identical(other.netPaise, netPaise) || other.netPaise == netPaise)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.payoutId, payoutId) || other.payoutId == payoutId)&&(identical(other.bookingCode, bookingCode) || other.bookingCode == bookingCode));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,bookingId,supplyModel,grossPaise,commissionPaise,incentivePaise,tcsPaise,tds194oPaise,gstOnCommissionPaise,netPaise,createdAt,payoutId,bookingCode);

@override
String toString() {
  return 'JobEarning(id: $id, bookingId: $bookingId, supplyModel: $supplyModel, grossPaise: $grossPaise, commissionPaise: $commissionPaise, incentivePaise: $incentivePaise, tcsPaise: $tcsPaise, tds194oPaise: $tds194oPaise, gstOnCommissionPaise: $gstOnCommissionPaise, netPaise: $netPaise, createdAt: $createdAt, payoutId: $payoutId, bookingCode: $bookingCode)';
}


}

/// @nodoc
abstract mixin class _$JobEarningCopyWith<$Res> implements $JobEarningCopyWith<$Res> {
  factory _$JobEarningCopyWith(_JobEarning value, $Res Function(_JobEarning) _then) = __$JobEarningCopyWithImpl;
@override @useResult
$Res call({
 String id, String bookingId,@SupplyModelConverter() SupplyModel supplyModel,@PaiseConverter() Paise grossPaise,@PaiseConverter() Paise commissionPaise,@PaiseConverter() Paise incentivePaise,@PaiseConverter() Paise tcsPaise,@PaiseConverter() Paise tds194oPaise,@PaiseConverter() Paise gstOnCommissionPaise,@PaiseConverter() Paise netPaise, DateTime createdAt, String? payoutId, String? bookingCode
});




}
/// @nodoc
class __$JobEarningCopyWithImpl<$Res>
    implements _$JobEarningCopyWith<$Res> {
  __$JobEarningCopyWithImpl(this._self, this._then);

  final _JobEarning _self;
  final $Res Function(_JobEarning) _then;

/// Create a copy of JobEarning
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? bookingId = null,Object? supplyModel = null,Object? grossPaise = null,Object? commissionPaise = null,Object? incentivePaise = null,Object? tcsPaise = null,Object? tds194oPaise = null,Object? gstOnCommissionPaise = null,Object? netPaise = null,Object? createdAt = null,Object? payoutId = freezed,Object? bookingCode = freezed,}) {
  return _then(_JobEarning(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,bookingId: null == bookingId ? _self.bookingId : bookingId // ignore: cast_nullable_to_non_nullable
as String,supplyModel: null == supplyModel ? _self.supplyModel : supplyModel // ignore: cast_nullable_to_non_nullable
as SupplyModel,grossPaise: null == grossPaise ? _self.grossPaise : grossPaise // ignore: cast_nullable_to_non_nullable
as Paise,commissionPaise: null == commissionPaise ? _self.commissionPaise : commissionPaise // ignore: cast_nullable_to_non_nullable
as Paise,incentivePaise: null == incentivePaise ? _self.incentivePaise : incentivePaise // ignore: cast_nullable_to_non_nullable
as Paise,tcsPaise: null == tcsPaise ? _self.tcsPaise : tcsPaise // ignore: cast_nullable_to_non_nullable
as Paise,tds194oPaise: null == tds194oPaise ? _self.tds194oPaise : tds194oPaise // ignore: cast_nullable_to_non_nullable
as Paise,gstOnCommissionPaise: null == gstOnCommissionPaise ? _self.gstOnCommissionPaise : gstOnCommissionPaise // ignore: cast_nullable_to_non_nullable
as Paise,netPaise: null == netPaise ? _self.netPaise : netPaise // ignore: cast_nullable_to_non_nullable
as Paise,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,payoutId: freezed == payoutId ? _self.payoutId : payoutId // ignore: cast_nullable_to_non_nullable
as String?,bookingCode: freezed == bookingCode ? _self.bookingCode : bookingCode // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$LedgerEntry {

 String get id; String get direction;@PaiseConverter() Paise get amountPaise;@PaiseConverter() Paise get balanceAfterPaise; String get reason; DateTime get createdAt; String? get bookingId;
/// Create a copy of LedgerEntry
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LedgerEntryCopyWith<LedgerEntry> get copyWith => _$LedgerEntryCopyWithImpl<LedgerEntry>(this as LedgerEntry, _$identity);

  /// Serializes this LedgerEntry to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is LedgerEntry&&(identical(other.id, id) || other.id == id)&&(identical(other.direction, direction) || other.direction == direction)&&(identical(other.amountPaise, amountPaise) || other.amountPaise == amountPaise)&&(identical(other.balanceAfterPaise, balanceAfterPaise) || other.balanceAfterPaise == balanceAfterPaise)&&(identical(other.reason, reason) || other.reason == reason)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.bookingId, bookingId) || other.bookingId == bookingId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,direction,amountPaise,balanceAfterPaise,reason,createdAt,bookingId);

@override
String toString() {
  return 'LedgerEntry(id: $id, direction: $direction, amountPaise: $amountPaise, balanceAfterPaise: $balanceAfterPaise, reason: $reason, createdAt: $createdAt, bookingId: $bookingId)';
}


}

/// @nodoc
abstract mixin class $LedgerEntryCopyWith<$Res>  {
  factory $LedgerEntryCopyWith(LedgerEntry value, $Res Function(LedgerEntry) _then) = _$LedgerEntryCopyWithImpl;
@useResult
$Res call({
 String id, String direction,@PaiseConverter() Paise amountPaise,@PaiseConverter() Paise balanceAfterPaise, String reason, DateTime createdAt, String? bookingId
});




}
/// @nodoc
class _$LedgerEntryCopyWithImpl<$Res>
    implements $LedgerEntryCopyWith<$Res> {
  _$LedgerEntryCopyWithImpl(this._self, this._then);

  final LedgerEntry _self;
  final $Res Function(LedgerEntry) _then;

/// Create a copy of LedgerEntry
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? direction = null,Object? amountPaise = null,Object? balanceAfterPaise = null,Object? reason = null,Object? createdAt = null,Object? bookingId = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,direction: null == direction ? _self.direction : direction // ignore: cast_nullable_to_non_nullable
as String,amountPaise: null == amountPaise ? _self.amountPaise : amountPaise // ignore: cast_nullable_to_non_nullable
as Paise,balanceAfterPaise: null == balanceAfterPaise ? _self.balanceAfterPaise : balanceAfterPaise // ignore: cast_nullable_to_non_nullable
as Paise,reason: null == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,bookingId: freezed == bookingId ? _self.bookingId : bookingId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [LedgerEntry].
extension LedgerEntryPatterns on LedgerEntry {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _LedgerEntry value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _LedgerEntry() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _LedgerEntry value)  $default,){
final _that = this;
switch (_that) {
case _LedgerEntry():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _LedgerEntry value)?  $default,){
final _that = this;
switch (_that) {
case _LedgerEntry() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String direction, @PaiseConverter()  Paise amountPaise, @PaiseConverter()  Paise balanceAfterPaise,  String reason,  DateTime createdAt,  String? bookingId)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _LedgerEntry() when $default != null:
return $default(_that.id,_that.direction,_that.amountPaise,_that.balanceAfterPaise,_that.reason,_that.createdAt,_that.bookingId);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String direction, @PaiseConverter()  Paise amountPaise, @PaiseConverter()  Paise balanceAfterPaise,  String reason,  DateTime createdAt,  String? bookingId)  $default,) {final _that = this;
switch (_that) {
case _LedgerEntry():
return $default(_that.id,_that.direction,_that.amountPaise,_that.balanceAfterPaise,_that.reason,_that.createdAt,_that.bookingId);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String direction, @PaiseConverter()  Paise amountPaise, @PaiseConverter()  Paise balanceAfterPaise,  String reason,  DateTime createdAt,  String? bookingId)?  $default,) {final _that = this;
switch (_that) {
case _LedgerEntry() when $default != null:
return $default(_that.id,_that.direction,_that.amountPaise,_that.balanceAfterPaise,_that.reason,_that.createdAt,_that.bookingId);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _LedgerEntry extends LedgerEntry {
  const _LedgerEntry({required this.id, required this.direction, @PaiseConverter() required this.amountPaise, @PaiseConverter() required this.balanceAfterPaise, required this.reason, required this.createdAt, this.bookingId}): super._();
  factory _LedgerEntry.fromJson(Map<String, dynamic> json) => _$LedgerEntryFromJson(json);

@override final  String id;
@override final  String direction;
@override@PaiseConverter() final  Paise amountPaise;
@override@PaiseConverter() final  Paise balanceAfterPaise;
@override final  String reason;
@override final  DateTime createdAt;
@override final  String? bookingId;

/// Create a copy of LedgerEntry
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$LedgerEntryCopyWith<_LedgerEntry> get copyWith => __$LedgerEntryCopyWithImpl<_LedgerEntry>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$LedgerEntryToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _LedgerEntry&&(identical(other.id, id) || other.id == id)&&(identical(other.direction, direction) || other.direction == direction)&&(identical(other.amountPaise, amountPaise) || other.amountPaise == amountPaise)&&(identical(other.balanceAfterPaise, balanceAfterPaise) || other.balanceAfterPaise == balanceAfterPaise)&&(identical(other.reason, reason) || other.reason == reason)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.bookingId, bookingId) || other.bookingId == bookingId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,direction,amountPaise,balanceAfterPaise,reason,createdAt,bookingId);

@override
String toString() {
  return 'LedgerEntry(id: $id, direction: $direction, amountPaise: $amountPaise, balanceAfterPaise: $balanceAfterPaise, reason: $reason, createdAt: $createdAt, bookingId: $bookingId)';
}


}

/// @nodoc
abstract mixin class _$LedgerEntryCopyWith<$Res> implements $LedgerEntryCopyWith<$Res> {
  factory _$LedgerEntryCopyWith(_LedgerEntry value, $Res Function(_LedgerEntry) _then) = __$LedgerEntryCopyWithImpl;
@override @useResult
$Res call({
 String id, String direction,@PaiseConverter() Paise amountPaise,@PaiseConverter() Paise balanceAfterPaise, String reason, DateTime createdAt, String? bookingId
});




}
/// @nodoc
class __$LedgerEntryCopyWithImpl<$Res>
    implements _$LedgerEntryCopyWith<$Res> {
  __$LedgerEntryCopyWithImpl(this._self, this._then);

  final _LedgerEntry _self;
  final $Res Function(_LedgerEntry) _then;

/// Create a copy of LedgerEntry
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? direction = null,Object? amountPaise = null,Object? balanceAfterPaise = null,Object? reason = null,Object? createdAt = null,Object? bookingId = freezed,}) {
  return _then(_LedgerEntry(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,direction: null == direction ? _self.direction : direction // ignore: cast_nullable_to_non_nullable
as String,amountPaise: null == amountPaise ? _self.amountPaise : amountPaise // ignore: cast_nullable_to_non_nullable
as Paise,balanceAfterPaise: null == balanceAfterPaise ? _self.balanceAfterPaise : balanceAfterPaise // ignore: cast_nullable_to_non_nullable
as Paise,reason: null == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,bookingId: freezed == bookingId ? _self.bookingId : bookingId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$Payout {

 String get id; DateTime get periodStart; DateTime get periodEnd;@PaiseConverter() Paise get amountPaise; String get status; DateTime get createdAt; String? get utr; String? get failureReason; DateTime? get processedAt;
/// Create a copy of Payout
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PayoutCopyWith<Payout> get copyWith => _$PayoutCopyWithImpl<Payout>(this as Payout, _$identity);

  /// Serializes this Payout to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Payout&&(identical(other.id, id) || other.id == id)&&(identical(other.periodStart, periodStart) || other.periodStart == periodStart)&&(identical(other.periodEnd, periodEnd) || other.periodEnd == periodEnd)&&(identical(other.amountPaise, amountPaise) || other.amountPaise == amountPaise)&&(identical(other.status, status) || other.status == status)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.utr, utr) || other.utr == utr)&&(identical(other.failureReason, failureReason) || other.failureReason == failureReason)&&(identical(other.processedAt, processedAt) || other.processedAt == processedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,periodStart,periodEnd,amountPaise,status,createdAt,utr,failureReason,processedAt);

@override
String toString() {
  return 'Payout(id: $id, periodStart: $periodStart, periodEnd: $periodEnd, amountPaise: $amountPaise, status: $status, createdAt: $createdAt, utr: $utr, failureReason: $failureReason, processedAt: $processedAt)';
}


}

/// @nodoc
abstract mixin class $PayoutCopyWith<$Res>  {
  factory $PayoutCopyWith(Payout value, $Res Function(Payout) _then) = _$PayoutCopyWithImpl;
@useResult
$Res call({
 String id, DateTime periodStart, DateTime periodEnd,@PaiseConverter() Paise amountPaise, String status, DateTime createdAt, String? utr, String? failureReason, DateTime? processedAt
});




}
/// @nodoc
class _$PayoutCopyWithImpl<$Res>
    implements $PayoutCopyWith<$Res> {
  _$PayoutCopyWithImpl(this._self, this._then);

  final Payout _self;
  final $Res Function(Payout) _then;

/// Create a copy of Payout
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? periodStart = null,Object? periodEnd = null,Object? amountPaise = null,Object? status = null,Object? createdAt = null,Object? utr = freezed,Object? failureReason = freezed,Object? processedAt = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,periodStart: null == periodStart ? _self.periodStart : periodStart // ignore: cast_nullable_to_non_nullable
as DateTime,periodEnd: null == periodEnd ? _self.periodEnd : periodEnd // ignore: cast_nullable_to_non_nullable
as DateTime,amountPaise: null == amountPaise ? _self.amountPaise : amountPaise // ignore: cast_nullable_to_non_nullable
as Paise,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,utr: freezed == utr ? _self.utr : utr // ignore: cast_nullable_to_non_nullable
as String?,failureReason: freezed == failureReason ? _self.failureReason : failureReason // ignore: cast_nullable_to_non_nullable
as String?,processedAt: freezed == processedAt ? _self.processedAt : processedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [Payout].
extension PayoutPatterns on Payout {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Payout value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Payout() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Payout value)  $default,){
final _that = this;
switch (_that) {
case _Payout():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Payout value)?  $default,){
final _that = this;
switch (_that) {
case _Payout() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  DateTime periodStart,  DateTime periodEnd, @PaiseConverter()  Paise amountPaise,  String status,  DateTime createdAt,  String? utr,  String? failureReason,  DateTime? processedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Payout() when $default != null:
return $default(_that.id,_that.periodStart,_that.periodEnd,_that.amountPaise,_that.status,_that.createdAt,_that.utr,_that.failureReason,_that.processedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  DateTime periodStart,  DateTime periodEnd, @PaiseConverter()  Paise amountPaise,  String status,  DateTime createdAt,  String? utr,  String? failureReason,  DateTime? processedAt)  $default,) {final _that = this;
switch (_that) {
case _Payout():
return $default(_that.id,_that.periodStart,_that.periodEnd,_that.amountPaise,_that.status,_that.createdAt,_that.utr,_that.failureReason,_that.processedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  DateTime periodStart,  DateTime periodEnd, @PaiseConverter()  Paise amountPaise,  String status,  DateTime createdAt,  String? utr,  String? failureReason,  DateTime? processedAt)?  $default,) {final _that = this;
switch (_that) {
case _Payout() when $default != null:
return $default(_that.id,_that.periodStart,_that.periodEnd,_that.amountPaise,_that.status,_that.createdAt,_that.utr,_that.failureReason,_that.processedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Payout extends Payout {
  const _Payout({required this.id, required this.periodStart, required this.periodEnd, @PaiseConverter() required this.amountPaise, required this.status, required this.createdAt, this.utr, this.failureReason, this.processedAt}): super._();
  factory _Payout.fromJson(Map<String, dynamic> json) => _$PayoutFromJson(json);

@override final  String id;
@override final  DateTime periodStart;
@override final  DateTime periodEnd;
@override@PaiseConverter() final  Paise amountPaise;
@override final  String status;
@override final  DateTime createdAt;
@override final  String? utr;
@override final  String? failureReason;
@override final  DateTime? processedAt;

/// Create a copy of Payout
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PayoutCopyWith<_Payout> get copyWith => __$PayoutCopyWithImpl<_Payout>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PayoutToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _Payout&&(identical(other.id, id) || other.id == id)&&(identical(other.periodStart, periodStart) || other.periodStart == periodStart)&&(identical(other.periodEnd, periodEnd) || other.periodEnd == periodEnd)&&(identical(other.amountPaise, amountPaise) || other.amountPaise == amountPaise)&&(identical(other.status, status) || other.status == status)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.utr, utr) || other.utr == utr)&&(identical(other.failureReason, failureReason) || other.failureReason == failureReason)&&(identical(other.processedAt, processedAt) || other.processedAt == processedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,periodStart,periodEnd,amountPaise,status,createdAt,utr,failureReason,processedAt);

@override
String toString() {
  return 'Payout(id: $id, periodStart: $periodStart, periodEnd: $periodEnd, amountPaise: $amountPaise, status: $status, createdAt: $createdAt, utr: $utr, failureReason: $failureReason, processedAt: $processedAt)';
}


}

/// @nodoc
abstract mixin class _$PayoutCopyWith<$Res> implements $PayoutCopyWith<$Res> {
  factory _$PayoutCopyWith(_Payout value, $Res Function(_Payout) _then) = __$PayoutCopyWithImpl;
@override @useResult
$Res call({
 String id, DateTime periodStart, DateTime periodEnd,@PaiseConverter() Paise amountPaise, String status, DateTime createdAt, String? utr, String? failureReason, DateTime? processedAt
});




}
/// @nodoc
class __$PayoutCopyWithImpl<$Res>
    implements _$PayoutCopyWith<$Res> {
  __$PayoutCopyWithImpl(this._self, this._then);

  final _Payout _self;
  final $Res Function(_Payout) _then;

/// Create a copy of Payout
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? periodStart = null,Object? periodEnd = null,Object? amountPaise = null,Object? status = null,Object? createdAt = null,Object? utr = freezed,Object? failureReason = freezed,Object? processedAt = freezed,}) {
  return _then(_Payout(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,periodStart: null == periodStart ? _self.periodStart : periodStart // ignore: cast_nullable_to_non_nullable
as DateTime,periodEnd: null == periodEnd ? _self.periodEnd : periodEnd // ignore: cast_nullable_to_non_nullable
as DateTime,amountPaise: null == amountPaise ? _self.amountPaise : amountPaise // ignore: cast_nullable_to_non_nullable
as Paise,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,utr: freezed == utr ? _self.utr : utr // ignore: cast_nullable_to_non_nullable
as String?,failureReason: freezed == failureReason ? _self.failureReason : failureReason // ignore: cast_nullable_to_non_nullable
as String?,processedAt: freezed == processedAt ? _self.processedAt : processedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}


/// @nodoc
mixin _$SupportTicket {

 String get id; String get subject; String get status; String get priority; String get category; DateTime get createdAt; DateTime get updatedAt; String? get bookingId; String? get bookingCode; List<TicketMessage> get messages;
/// Create a copy of SupportTicket
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SupportTicketCopyWith<SupportTicket> get copyWith => _$SupportTicketCopyWithImpl<SupportTicket>(this as SupportTicket, _$identity);

  /// Serializes this SupportTicket to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SupportTicket&&(identical(other.id, id) || other.id == id)&&(identical(other.subject, subject) || other.subject == subject)&&(identical(other.status, status) || other.status == status)&&(identical(other.priority, priority) || other.priority == priority)&&(identical(other.category, category) || other.category == category)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt)&&(identical(other.bookingId, bookingId) || other.bookingId == bookingId)&&(identical(other.bookingCode, bookingCode) || other.bookingCode == bookingCode)&&const DeepCollectionEquality().equals(other.messages, messages));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,subject,status,priority,category,createdAt,updatedAt,bookingId,bookingCode,const DeepCollectionEquality().hash(messages));

@override
String toString() {
  return 'SupportTicket(id: $id, subject: $subject, status: $status, priority: $priority, category: $category, createdAt: $createdAt, updatedAt: $updatedAt, bookingId: $bookingId, bookingCode: $bookingCode, messages: $messages)';
}


}

/// @nodoc
abstract mixin class $SupportTicketCopyWith<$Res>  {
  factory $SupportTicketCopyWith(SupportTicket value, $Res Function(SupportTicket) _then) = _$SupportTicketCopyWithImpl;
@useResult
$Res call({
 String id, String subject, String status, String priority, String category, DateTime createdAt, DateTime updatedAt, String? bookingId, String? bookingCode, List<TicketMessage> messages
});




}
/// @nodoc
class _$SupportTicketCopyWithImpl<$Res>
    implements $SupportTicketCopyWith<$Res> {
  _$SupportTicketCopyWithImpl(this._self, this._then);

  final SupportTicket _self;
  final $Res Function(SupportTicket) _then;

/// Create a copy of SupportTicket
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? subject = null,Object? status = null,Object? priority = null,Object? category = null,Object? createdAt = null,Object? updatedAt = null,Object? bookingId = freezed,Object? bookingCode = freezed,Object? messages = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,subject: null == subject ? _self.subject : subject // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,priority: null == priority ? _self.priority : priority // ignore: cast_nullable_to_non_nullable
as String,category: null == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,bookingId: freezed == bookingId ? _self.bookingId : bookingId // ignore: cast_nullable_to_non_nullable
as String?,bookingCode: freezed == bookingCode ? _self.bookingCode : bookingCode // ignore: cast_nullable_to_non_nullable
as String?,messages: null == messages ? _self.messages : messages // ignore: cast_nullable_to_non_nullable
as List<TicketMessage>,
  ));
}

}


/// Adds pattern-matching-related methods to [SupportTicket].
extension SupportTicketPatterns on SupportTicket {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SupportTicket value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SupportTicket() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SupportTicket value)  $default,){
final _that = this;
switch (_that) {
case _SupportTicket():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SupportTicket value)?  $default,){
final _that = this;
switch (_that) {
case _SupportTicket() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String subject,  String status,  String priority,  String category,  DateTime createdAt,  DateTime updatedAt,  String? bookingId,  String? bookingCode,  List<TicketMessage> messages)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SupportTicket() when $default != null:
return $default(_that.id,_that.subject,_that.status,_that.priority,_that.category,_that.createdAt,_that.updatedAt,_that.bookingId,_that.bookingCode,_that.messages);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String subject,  String status,  String priority,  String category,  DateTime createdAt,  DateTime updatedAt,  String? bookingId,  String? bookingCode,  List<TicketMessage> messages)  $default,) {final _that = this;
switch (_that) {
case _SupportTicket():
return $default(_that.id,_that.subject,_that.status,_that.priority,_that.category,_that.createdAt,_that.updatedAt,_that.bookingId,_that.bookingCode,_that.messages);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String subject,  String status,  String priority,  String category,  DateTime createdAt,  DateTime updatedAt,  String? bookingId,  String? bookingCode,  List<TicketMessage> messages)?  $default,) {final _that = this;
switch (_that) {
case _SupportTicket() when $default != null:
return $default(_that.id,_that.subject,_that.status,_that.priority,_that.category,_that.createdAt,_that.updatedAt,_that.bookingId,_that.bookingCode,_that.messages);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _SupportTicket extends SupportTicket {
  const _SupportTicket({required this.id, required this.subject, required this.status, required this.priority, required this.category, required this.createdAt, required this.updatedAt, this.bookingId, this.bookingCode, final  List<TicketMessage> messages = const <TicketMessage>[]}): _messages = messages,super._();
  factory _SupportTicket.fromJson(Map<String, dynamic> json) => _$SupportTicketFromJson(json);

@override final  String id;
@override final  String subject;
@override final  String status;
@override final  String priority;
@override final  String category;
@override final  DateTime createdAt;
@override final  DateTime updatedAt;
@override final  String? bookingId;
@override final  String? bookingCode;
 final  List<TicketMessage> _messages;
@override@JsonKey() List<TicketMessage> get messages {
  if (_messages is EqualUnmodifiableListView) return _messages;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_messages);
}


/// Create a copy of SupportTicket
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SupportTicketCopyWith<_SupportTicket> get copyWith => __$SupportTicketCopyWithImpl<_SupportTicket>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SupportTicketToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _SupportTicket&&(identical(other.id, id) || other.id == id)&&(identical(other.subject, subject) || other.subject == subject)&&(identical(other.status, status) || other.status == status)&&(identical(other.priority, priority) || other.priority == priority)&&(identical(other.category, category) || other.category == category)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt)&&(identical(other.bookingId, bookingId) || other.bookingId == bookingId)&&(identical(other.bookingCode, bookingCode) || other.bookingCode == bookingCode)&&const DeepCollectionEquality().equals(other._messages, _messages));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,subject,status,priority,category,createdAt,updatedAt,bookingId,bookingCode,const DeepCollectionEquality().hash(_messages));

@override
String toString() {
  return 'SupportTicket(id: $id, subject: $subject, status: $status, priority: $priority, category: $category, createdAt: $createdAt, updatedAt: $updatedAt, bookingId: $bookingId, bookingCode: $bookingCode, messages: $messages)';
}


}

/// @nodoc
abstract mixin class _$SupportTicketCopyWith<$Res> implements $SupportTicketCopyWith<$Res> {
  factory _$SupportTicketCopyWith(_SupportTicket value, $Res Function(_SupportTicket) _then) = __$SupportTicketCopyWithImpl;
@override @useResult
$Res call({
 String id, String subject, String status, String priority, String category, DateTime createdAt, DateTime updatedAt, String? bookingId, String? bookingCode, List<TicketMessage> messages
});




}
/// @nodoc
class __$SupportTicketCopyWithImpl<$Res>
    implements _$SupportTicketCopyWith<$Res> {
  __$SupportTicketCopyWithImpl(this._self, this._then);

  final _SupportTicket _self;
  final $Res Function(_SupportTicket) _then;

/// Create a copy of SupportTicket
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? subject = null,Object? status = null,Object? priority = null,Object? category = null,Object? createdAt = null,Object? updatedAt = null,Object? bookingId = freezed,Object? bookingCode = freezed,Object? messages = null,}) {
  return _then(_SupportTicket(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,subject: null == subject ? _self.subject : subject // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,priority: null == priority ? _self.priority : priority // ignore: cast_nullable_to_non_nullable
as String,category: null == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,bookingId: freezed == bookingId ? _self.bookingId : bookingId // ignore: cast_nullable_to_non_nullable
as String?,bookingCode: freezed == bookingCode ? _self.bookingCode : bookingCode // ignore: cast_nullable_to_non_nullable
as String?,messages: null == messages ? _self._messages : messages // ignore: cast_nullable_to_non_nullable
as List<TicketMessage>,
  ));
}


}


/// @nodoc
mixin _$TicketMessage {

 String get id; String get senderId; String get body; DateTime get createdAt; String? get senderName;
/// Create a copy of TicketMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TicketMessageCopyWith<TicketMessage> get copyWith => _$TicketMessageCopyWithImpl<TicketMessage>(this as TicketMessage, _$identity);

  /// Serializes this TicketMessage to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TicketMessage&&(identical(other.id, id) || other.id == id)&&(identical(other.senderId, senderId) || other.senderId == senderId)&&(identical(other.body, body) || other.body == body)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.senderName, senderName) || other.senderName == senderName));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,senderId,body,createdAt,senderName);

@override
String toString() {
  return 'TicketMessage(id: $id, senderId: $senderId, body: $body, createdAt: $createdAt, senderName: $senderName)';
}


}

/// @nodoc
abstract mixin class $TicketMessageCopyWith<$Res>  {
  factory $TicketMessageCopyWith(TicketMessage value, $Res Function(TicketMessage) _then) = _$TicketMessageCopyWithImpl;
@useResult
$Res call({
 String id, String senderId, String body, DateTime createdAt, String? senderName
});




}
/// @nodoc
class _$TicketMessageCopyWithImpl<$Res>
    implements $TicketMessageCopyWith<$Res> {
  _$TicketMessageCopyWithImpl(this._self, this._then);

  final TicketMessage _self;
  final $Res Function(TicketMessage) _then;

/// Create a copy of TicketMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? senderId = null,Object? body = null,Object? createdAt = null,Object? senderName = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,senderId: null == senderId ? _self.senderId : senderId // ignore: cast_nullable_to_non_nullable
as String,body: null == body ? _self.body : body // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,senderName: freezed == senderName ? _self.senderName : senderName // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [TicketMessage].
extension TicketMessagePatterns on TicketMessage {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TicketMessage value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TicketMessage() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TicketMessage value)  $default,){
final _that = this;
switch (_that) {
case _TicketMessage():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TicketMessage value)?  $default,){
final _that = this;
switch (_that) {
case _TicketMessage() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String senderId,  String body,  DateTime createdAt,  String? senderName)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TicketMessage() when $default != null:
return $default(_that.id,_that.senderId,_that.body,_that.createdAt,_that.senderName);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String senderId,  String body,  DateTime createdAt,  String? senderName)  $default,) {final _that = this;
switch (_that) {
case _TicketMessage():
return $default(_that.id,_that.senderId,_that.body,_that.createdAt,_that.senderName);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String senderId,  String body,  DateTime createdAt,  String? senderName)?  $default,) {final _that = this;
switch (_that) {
case _TicketMessage() when $default != null:
return $default(_that.id,_that.senderId,_that.body,_that.createdAt,_that.senderName);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _TicketMessage implements TicketMessage {
  const _TicketMessage({required this.id, required this.senderId, required this.body, required this.createdAt, this.senderName});
  factory _TicketMessage.fromJson(Map<String, dynamic> json) => _$TicketMessageFromJson(json);

@override final  String id;
@override final  String senderId;
@override final  String body;
@override final  DateTime createdAt;
@override final  String? senderName;

/// Create a copy of TicketMessage
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TicketMessageCopyWith<_TicketMessage> get copyWith => __$TicketMessageCopyWithImpl<_TicketMessage>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$TicketMessageToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _TicketMessage&&(identical(other.id, id) || other.id == id)&&(identical(other.senderId, senderId) || other.senderId == senderId)&&(identical(other.body, body) || other.body == body)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.senderName, senderName) || other.senderName == senderName));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,senderId,body,createdAt,senderName);

@override
String toString() {
  return 'TicketMessage(id: $id, senderId: $senderId, body: $body, createdAt: $createdAt, senderName: $senderName)';
}


}

/// @nodoc
abstract mixin class _$TicketMessageCopyWith<$Res> implements $TicketMessageCopyWith<$Res> {
  factory _$TicketMessageCopyWith(_TicketMessage value, $Res Function(_TicketMessage) _then) = __$TicketMessageCopyWithImpl;
@override @useResult
$Res call({
 String id, String senderId, String body, DateTime createdAt, String? senderName
});




}
/// @nodoc
class __$TicketMessageCopyWithImpl<$Res>
    implements _$TicketMessageCopyWith<$Res> {
  __$TicketMessageCopyWithImpl(this._self, this._then);

  final _TicketMessage _self;
  final $Res Function(_TicketMessage) _then;

/// Create a copy of TicketMessage
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? senderId = null,Object? body = null,Object? createdAt = null,Object? senderName = freezed,}) {
  return _then(_TicketMessage(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,senderId: null == senderId ? _self.senderId : senderId // ignore: cast_nullable_to_non_nullable
as String,body: null == body ? _self.body : body // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,senderName: freezed == senderName ? _self.senderName : senderName // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$Invoice {

 String get id; String get bookingId; String get documentType; String get invoiceNumber; String get financialYear; String get supplierName; String get recipientName; String get placeOfSupply; String get hsnSac;@PaiseConverter() Paise get taxablePaise;@PaiseConverter() Paise get cgstPaise;@PaiseConverter() Paise get sgstPaise;@PaiseConverter() Paise get igstPaise;@PaiseConverter() Paise get roundOffPaise;@PaiseConverter() Paise get totalPaise; bool get reverseCharge; DateTime get issuedAt; String? get supplierGstin; String? get supplierAddress; String? get recipientGstin; String? get cancelledByInvoiceId;
/// Create a copy of Invoice
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$InvoiceCopyWith<Invoice> get copyWith => _$InvoiceCopyWithImpl<Invoice>(this as Invoice, _$identity);

  /// Serializes this Invoice to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Invoice&&(identical(other.id, id) || other.id == id)&&(identical(other.bookingId, bookingId) || other.bookingId == bookingId)&&(identical(other.documentType, documentType) || other.documentType == documentType)&&(identical(other.invoiceNumber, invoiceNumber) || other.invoiceNumber == invoiceNumber)&&(identical(other.financialYear, financialYear) || other.financialYear == financialYear)&&(identical(other.supplierName, supplierName) || other.supplierName == supplierName)&&(identical(other.recipientName, recipientName) || other.recipientName == recipientName)&&(identical(other.placeOfSupply, placeOfSupply) || other.placeOfSupply == placeOfSupply)&&(identical(other.hsnSac, hsnSac) || other.hsnSac == hsnSac)&&(identical(other.taxablePaise, taxablePaise) || other.taxablePaise == taxablePaise)&&(identical(other.cgstPaise, cgstPaise) || other.cgstPaise == cgstPaise)&&(identical(other.sgstPaise, sgstPaise) || other.sgstPaise == sgstPaise)&&(identical(other.igstPaise, igstPaise) || other.igstPaise == igstPaise)&&(identical(other.roundOffPaise, roundOffPaise) || other.roundOffPaise == roundOffPaise)&&(identical(other.totalPaise, totalPaise) || other.totalPaise == totalPaise)&&(identical(other.reverseCharge, reverseCharge) || other.reverseCharge == reverseCharge)&&(identical(other.issuedAt, issuedAt) || other.issuedAt == issuedAt)&&(identical(other.supplierGstin, supplierGstin) || other.supplierGstin == supplierGstin)&&(identical(other.supplierAddress, supplierAddress) || other.supplierAddress == supplierAddress)&&(identical(other.recipientGstin, recipientGstin) || other.recipientGstin == recipientGstin)&&(identical(other.cancelledByInvoiceId, cancelledByInvoiceId) || other.cancelledByInvoiceId == cancelledByInvoiceId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hashAll([runtimeType,id,bookingId,documentType,invoiceNumber,financialYear,supplierName,recipientName,placeOfSupply,hsnSac,taxablePaise,cgstPaise,sgstPaise,igstPaise,roundOffPaise,totalPaise,reverseCharge,issuedAt,supplierGstin,supplierAddress,recipientGstin,cancelledByInvoiceId]);

@override
String toString() {
  return 'Invoice(id: $id, bookingId: $bookingId, documentType: $documentType, invoiceNumber: $invoiceNumber, financialYear: $financialYear, supplierName: $supplierName, recipientName: $recipientName, placeOfSupply: $placeOfSupply, hsnSac: $hsnSac, taxablePaise: $taxablePaise, cgstPaise: $cgstPaise, sgstPaise: $sgstPaise, igstPaise: $igstPaise, roundOffPaise: $roundOffPaise, totalPaise: $totalPaise, reverseCharge: $reverseCharge, issuedAt: $issuedAt, supplierGstin: $supplierGstin, supplierAddress: $supplierAddress, recipientGstin: $recipientGstin, cancelledByInvoiceId: $cancelledByInvoiceId)';
}


}

/// @nodoc
abstract mixin class $InvoiceCopyWith<$Res>  {
  factory $InvoiceCopyWith(Invoice value, $Res Function(Invoice) _then) = _$InvoiceCopyWithImpl;
@useResult
$Res call({
 String id, String bookingId, String documentType, String invoiceNumber, String financialYear, String supplierName, String recipientName, String placeOfSupply, String hsnSac,@PaiseConverter() Paise taxablePaise,@PaiseConverter() Paise cgstPaise,@PaiseConverter() Paise sgstPaise,@PaiseConverter() Paise igstPaise,@PaiseConverter() Paise roundOffPaise,@PaiseConverter() Paise totalPaise, bool reverseCharge, DateTime issuedAt, String? supplierGstin, String? supplierAddress, String? recipientGstin, String? cancelledByInvoiceId
});




}
/// @nodoc
class _$InvoiceCopyWithImpl<$Res>
    implements $InvoiceCopyWith<$Res> {
  _$InvoiceCopyWithImpl(this._self, this._then);

  final Invoice _self;
  final $Res Function(Invoice) _then;

/// Create a copy of Invoice
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? bookingId = null,Object? documentType = null,Object? invoiceNumber = null,Object? financialYear = null,Object? supplierName = null,Object? recipientName = null,Object? placeOfSupply = null,Object? hsnSac = null,Object? taxablePaise = null,Object? cgstPaise = null,Object? sgstPaise = null,Object? igstPaise = null,Object? roundOffPaise = null,Object? totalPaise = null,Object? reverseCharge = null,Object? issuedAt = null,Object? supplierGstin = freezed,Object? supplierAddress = freezed,Object? recipientGstin = freezed,Object? cancelledByInvoiceId = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,bookingId: null == bookingId ? _self.bookingId : bookingId // ignore: cast_nullable_to_non_nullable
as String,documentType: null == documentType ? _self.documentType : documentType // ignore: cast_nullable_to_non_nullable
as String,invoiceNumber: null == invoiceNumber ? _self.invoiceNumber : invoiceNumber // ignore: cast_nullable_to_non_nullable
as String,financialYear: null == financialYear ? _self.financialYear : financialYear // ignore: cast_nullable_to_non_nullable
as String,supplierName: null == supplierName ? _self.supplierName : supplierName // ignore: cast_nullable_to_non_nullable
as String,recipientName: null == recipientName ? _self.recipientName : recipientName // ignore: cast_nullable_to_non_nullable
as String,placeOfSupply: null == placeOfSupply ? _self.placeOfSupply : placeOfSupply // ignore: cast_nullable_to_non_nullable
as String,hsnSac: null == hsnSac ? _self.hsnSac : hsnSac // ignore: cast_nullable_to_non_nullable
as String,taxablePaise: null == taxablePaise ? _self.taxablePaise : taxablePaise // ignore: cast_nullable_to_non_nullable
as Paise,cgstPaise: null == cgstPaise ? _self.cgstPaise : cgstPaise // ignore: cast_nullable_to_non_nullable
as Paise,sgstPaise: null == sgstPaise ? _self.sgstPaise : sgstPaise // ignore: cast_nullable_to_non_nullable
as Paise,igstPaise: null == igstPaise ? _self.igstPaise : igstPaise // ignore: cast_nullable_to_non_nullable
as Paise,roundOffPaise: null == roundOffPaise ? _self.roundOffPaise : roundOffPaise // ignore: cast_nullable_to_non_nullable
as Paise,totalPaise: null == totalPaise ? _self.totalPaise : totalPaise // ignore: cast_nullable_to_non_nullable
as Paise,reverseCharge: null == reverseCharge ? _self.reverseCharge : reverseCharge // ignore: cast_nullable_to_non_nullable
as bool,issuedAt: null == issuedAt ? _self.issuedAt : issuedAt // ignore: cast_nullable_to_non_nullable
as DateTime,supplierGstin: freezed == supplierGstin ? _self.supplierGstin : supplierGstin // ignore: cast_nullable_to_non_nullable
as String?,supplierAddress: freezed == supplierAddress ? _self.supplierAddress : supplierAddress // ignore: cast_nullable_to_non_nullable
as String?,recipientGstin: freezed == recipientGstin ? _self.recipientGstin : recipientGstin // ignore: cast_nullable_to_non_nullable
as String?,cancelledByInvoiceId: freezed == cancelledByInvoiceId ? _self.cancelledByInvoiceId : cancelledByInvoiceId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [Invoice].
extension InvoicePatterns on Invoice {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Invoice value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Invoice() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Invoice value)  $default,){
final _that = this;
switch (_that) {
case _Invoice():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Invoice value)?  $default,){
final _that = this;
switch (_that) {
case _Invoice() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String bookingId,  String documentType,  String invoiceNumber,  String financialYear,  String supplierName,  String recipientName,  String placeOfSupply,  String hsnSac, @PaiseConverter()  Paise taxablePaise, @PaiseConverter()  Paise cgstPaise, @PaiseConverter()  Paise sgstPaise, @PaiseConverter()  Paise igstPaise, @PaiseConverter()  Paise roundOffPaise, @PaiseConverter()  Paise totalPaise,  bool reverseCharge,  DateTime issuedAt,  String? supplierGstin,  String? supplierAddress,  String? recipientGstin,  String? cancelledByInvoiceId)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Invoice() when $default != null:
return $default(_that.id,_that.bookingId,_that.documentType,_that.invoiceNumber,_that.financialYear,_that.supplierName,_that.recipientName,_that.placeOfSupply,_that.hsnSac,_that.taxablePaise,_that.cgstPaise,_that.sgstPaise,_that.igstPaise,_that.roundOffPaise,_that.totalPaise,_that.reverseCharge,_that.issuedAt,_that.supplierGstin,_that.supplierAddress,_that.recipientGstin,_that.cancelledByInvoiceId);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String bookingId,  String documentType,  String invoiceNumber,  String financialYear,  String supplierName,  String recipientName,  String placeOfSupply,  String hsnSac, @PaiseConverter()  Paise taxablePaise, @PaiseConverter()  Paise cgstPaise, @PaiseConverter()  Paise sgstPaise, @PaiseConverter()  Paise igstPaise, @PaiseConverter()  Paise roundOffPaise, @PaiseConverter()  Paise totalPaise,  bool reverseCharge,  DateTime issuedAt,  String? supplierGstin,  String? supplierAddress,  String? recipientGstin,  String? cancelledByInvoiceId)  $default,) {final _that = this;
switch (_that) {
case _Invoice():
return $default(_that.id,_that.bookingId,_that.documentType,_that.invoiceNumber,_that.financialYear,_that.supplierName,_that.recipientName,_that.placeOfSupply,_that.hsnSac,_that.taxablePaise,_that.cgstPaise,_that.sgstPaise,_that.igstPaise,_that.roundOffPaise,_that.totalPaise,_that.reverseCharge,_that.issuedAt,_that.supplierGstin,_that.supplierAddress,_that.recipientGstin,_that.cancelledByInvoiceId);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String bookingId,  String documentType,  String invoiceNumber,  String financialYear,  String supplierName,  String recipientName,  String placeOfSupply,  String hsnSac, @PaiseConverter()  Paise taxablePaise, @PaiseConverter()  Paise cgstPaise, @PaiseConverter()  Paise sgstPaise, @PaiseConverter()  Paise igstPaise, @PaiseConverter()  Paise roundOffPaise, @PaiseConverter()  Paise totalPaise,  bool reverseCharge,  DateTime issuedAt,  String? supplierGstin,  String? supplierAddress,  String? recipientGstin,  String? cancelledByInvoiceId)?  $default,) {final _that = this;
switch (_that) {
case _Invoice() when $default != null:
return $default(_that.id,_that.bookingId,_that.documentType,_that.invoiceNumber,_that.financialYear,_that.supplierName,_that.recipientName,_that.placeOfSupply,_that.hsnSac,_that.taxablePaise,_that.cgstPaise,_that.sgstPaise,_that.igstPaise,_that.roundOffPaise,_that.totalPaise,_that.reverseCharge,_that.issuedAt,_that.supplierGstin,_that.supplierAddress,_that.recipientGstin,_that.cancelledByInvoiceId);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Invoice extends Invoice {
  const _Invoice({required this.id, required this.bookingId, required this.documentType, required this.invoiceNumber, required this.financialYear, required this.supplierName, required this.recipientName, required this.placeOfSupply, required this.hsnSac, @PaiseConverter() required this.taxablePaise, @PaiseConverter() required this.cgstPaise, @PaiseConverter() required this.sgstPaise, @PaiseConverter() required this.igstPaise, @PaiseConverter() required this.roundOffPaise, @PaiseConverter() required this.totalPaise, required this.reverseCharge, required this.issuedAt, this.supplierGstin, this.supplierAddress, this.recipientGstin, this.cancelledByInvoiceId}): super._();
  factory _Invoice.fromJson(Map<String, dynamic> json) => _$InvoiceFromJson(json);

@override final  String id;
@override final  String bookingId;
@override final  String documentType;
@override final  String invoiceNumber;
@override final  String financialYear;
@override final  String supplierName;
@override final  String recipientName;
@override final  String placeOfSupply;
@override final  String hsnSac;
@override@PaiseConverter() final  Paise taxablePaise;
@override@PaiseConverter() final  Paise cgstPaise;
@override@PaiseConverter() final  Paise sgstPaise;
@override@PaiseConverter() final  Paise igstPaise;
@override@PaiseConverter() final  Paise roundOffPaise;
@override@PaiseConverter() final  Paise totalPaise;
@override final  bool reverseCharge;
@override final  DateTime issuedAt;
@override final  String? supplierGstin;
@override final  String? supplierAddress;
@override final  String? recipientGstin;
@override final  String? cancelledByInvoiceId;

/// Create a copy of Invoice
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$InvoiceCopyWith<_Invoice> get copyWith => __$InvoiceCopyWithImpl<_Invoice>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$InvoiceToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _Invoice&&(identical(other.id, id) || other.id == id)&&(identical(other.bookingId, bookingId) || other.bookingId == bookingId)&&(identical(other.documentType, documentType) || other.documentType == documentType)&&(identical(other.invoiceNumber, invoiceNumber) || other.invoiceNumber == invoiceNumber)&&(identical(other.financialYear, financialYear) || other.financialYear == financialYear)&&(identical(other.supplierName, supplierName) || other.supplierName == supplierName)&&(identical(other.recipientName, recipientName) || other.recipientName == recipientName)&&(identical(other.placeOfSupply, placeOfSupply) || other.placeOfSupply == placeOfSupply)&&(identical(other.hsnSac, hsnSac) || other.hsnSac == hsnSac)&&(identical(other.taxablePaise, taxablePaise) || other.taxablePaise == taxablePaise)&&(identical(other.cgstPaise, cgstPaise) || other.cgstPaise == cgstPaise)&&(identical(other.sgstPaise, sgstPaise) || other.sgstPaise == sgstPaise)&&(identical(other.igstPaise, igstPaise) || other.igstPaise == igstPaise)&&(identical(other.roundOffPaise, roundOffPaise) || other.roundOffPaise == roundOffPaise)&&(identical(other.totalPaise, totalPaise) || other.totalPaise == totalPaise)&&(identical(other.reverseCharge, reverseCharge) || other.reverseCharge == reverseCharge)&&(identical(other.issuedAt, issuedAt) || other.issuedAt == issuedAt)&&(identical(other.supplierGstin, supplierGstin) || other.supplierGstin == supplierGstin)&&(identical(other.supplierAddress, supplierAddress) || other.supplierAddress == supplierAddress)&&(identical(other.recipientGstin, recipientGstin) || other.recipientGstin == recipientGstin)&&(identical(other.cancelledByInvoiceId, cancelledByInvoiceId) || other.cancelledByInvoiceId == cancelledByInvoiceId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hashAll([runtimeType,id,bookingId,documentType,invoiceNumber,financialYear,supplierName,recipientName,placeOfSupply,hsnSac,taxablePaise,cgstPaise,sgstPaise,igstPaise,roundOffPaise,totalPaise,reverseCharge,issuedAt,supplierGstin,supplierAddress,recipientGstin,cancelledByInvoiceId]);

@override
String toString() {
  return 'Invoice(id: $id, bookingId: $bookingId, documentType: $documentType, invoiceNumber: $invoiceNumber, financialYear: $financialYear, supplierName: $supplierName, recipientName: $recipientName, placeOfSupply: $placeOfSupply, hsnSac: $hsnSac, taxablePaise: $taxablePaise, cgstPaise: $cgstPaise, sgstPaise: $sgstPaise, igstPaise: $igstPaise, roundOffPaise: $roundOffPaise, totalPaise: $totalPaise, reverseCharge: $reverseCharge, issuedAt: $issuedAt, supplierGstin: $supplierGstin, supplierAddress: $supplierAddress, recipientGstin: $recipientGstin, cancelledByInvoiceId: $cancelledByInvoiceId)';
}


}

/// @nodoc
abstract mixin class _$InvoiceCopyWith<$Res> implements $InvoiceCopyWith<$Res> {
  factory _$InvoiceCopyWith(_Invoice value, $Res Function(_Invoice) _then) = __$InvoiceCopyWithImpl;
@override @useResult
$Res call({
 String id, String bookingId, String documentType, String invoiceNumber, String financialYear, String supplierName, String recipientName, String placeOfSupply, String hsnSac,@PaiseConverter() Paise taxablePaise,@PaiseConverter() Paise cgstPaise,@PaiseConverter() Paise sgstPaise,@PaiseConverter() Paise igstPaise,@PaiseConverter() Paise roundOffPaise,@PaiseConverter() Paise totalPaise, bool reverseCharge, DateTime issuedAt, String? supplierGstin, String? supplierAddress, String? recipientGstin, String? cancelledByInvoiceId
});




}
/// @nodoc
class __$InvoiceCopyWithImpl<$Res>
    implements _$InvoiceCopyWith<$Res> {
  __$InvoiceCopyWithImpl(this._self, this._then);

  final _Invoice _self;
  final $Res Function(_Invoice) _then;

/// Create a copy of Invoice
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? bookingId = null,Object? documentType = null,Object? invoiceNumber = null,Object? financialYear = null,Object? supplierName = null,Object? recipientName = null,Object? placeOfSupply = null,Object? hsnSac = null,Object? taxablePaise = null,Object? cgstPaise = null,Object? sgstPaise = null,Object? igstPaise = null,Object? roundOffPaise = null,Object? totalPaise = null,Object? reverseCharge = null,Object? issuedAt = null,Object? supplierGstin = freezed,Object? supplierAddress = freezed,Object? recipientGstin = freezed,Object? cancelledByInvoiceId = freezed,}) {
  return _then(_Invoice(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,bookingId: null == bookingId ? _self.bookingId : bookingId // ignore: cast_nullable_to_non_nullable
as String,documentType: null == documentType ? _self.documentType : documentType // ignore: cast_nullable_to_non_nullable
as String,invoiceNumber: null == invoiceNumber ? _self.invoiceNumber : invoiceNumber // ignore: cast_nullable_to_non_nullable
as String,financialYear: null == financialYear ? _self.financialYear : financialYear // ignore: cast_nullable_to_non_nullable
as String,supplierName: null == supplierName ? _self.supplierName : supplierName // ignore: cast_nullable_to_non_nullable
as String,recipientName: null == recipientName ? _self.recipientName : recipientName // ignore: cast_nullable_to_non_nullable
as String,placeOfSupply: null == placeOfSupply ? _self.placeOfSupply : placeOfSupply // ignore: cast_nullable_to_non_nullable
as String,hsnSac: null == hsnSac ? _self.hsnSac : hsnSac // ignore: cast_nullable_to_non_nullable
as String,taxablePaise: null == taxablePaise ? _self.taxablePaise : taxablePaise // ignore: cast_nullable_to_non_nullable
as Paise,cgstPaise: null == cgstPaise ? _self.cgstPaise : cgstPaise // ignore: cast_nullable_to_non_nullable
as Paise,sgstPaise: null == sgstPaise ? _self.sgstPaise : sgstPaise // ignore: cast_nullable_to_non_nullable
as Paise,igstPaise: null == igstPaise ? _self.igstPaise : igstPaise // ignore: cast_nullable_to_non_nullable
as Paise,roundOffPaise: null == roundOffPaise ? _self.roundOffPaise : roundOffPaise // ignore: cast_nullable_to_non_nullable
as Paise,totalPaise: null == totalPaise ? _self.totalPaise : totalPaise // ignore: cast_nullable_to_non_nullable
as Paise,reverseCharge: null == reverseCharge ? _self.reverseCharge : reverseCharge // ignore: cast_nullable_to_non_nullable
as bool,issuedAt: null == issuedAt ? _self.issuedAt : issuedAt // ignore: cast_nullable_to_non_nullable
as DateTime,supplierGstin: freezed == supplierGstin ? _self.supplierGstin : supplierGstin // ignore: cast_nullable_to_non_nullable
as String?,supplierAddress: freezed == supplierAddress ? _self.supplierAddress : supplierAddress // ignore: cast_nullable_to_non_nullable
as String?,recipientGstin: freezed == recipientGstin ? _self.recipientGstin : recipientGstin // ignore: cast_nullable_to_non_nullable
as String?,cancelledByInvoiceId: freezed == cancelledByInvoiceId ? _self.cancelledByInvoiceId : cancelledByInvoiceId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
