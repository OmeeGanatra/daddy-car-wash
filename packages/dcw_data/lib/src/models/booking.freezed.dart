// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'booking.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$Booking {

 String get id; String get bookingCode;@BookingStatusConverter() BookingStatus get status; DateTime get scheduledStart; DateTime get scheduledEnd;@PaymentModeConverter() PaymentMode get paymentMode;@PaymentStatusConverter() PaymentStatus get paymentStatus;@PaiseConverter() Paise get basePricePaise;@PaiseConverter() Paise get addonsPricePaise;@PaiseConverter() Paise get travelFeePaise;@PaiseConverter() Paise get surgeUpliftPaise;@PaiseConverter() Paise get discountPaise;@PaiseConverter() Paise get subtotalPaise;@PaiseConverter() Paise get gstPaise;@PaiseConverter() Paise get roundOffPaise;@PaiseConverter() Paise get totalPaise; int get surgeMultiplierBps; int get gstRateBps;/// Needed to offer other slots when rescheduling: slots are per zone,
/// and a move across zones is refused because the travel fee and the
/// washer pool are both zone-derived.
 String? get zoneId; String? get serviceName; String? get vehicleLabel; String? get addressLine; String? get washerName; String? get customerNotes; int? get rating;
/// Create a copy of Booking
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BookingCopyWith<Booking> get copyWith => _$BookingCopyWithImpl<Booking>(this as Booking, _$identity);

  /// Serializes this Booking to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Booking&&(identical(other.id, id) || other.id == id)&&(identical(other.bookingCode, bookingCode) || other.bookingCode == bookingCode)&&(identical(other.status, status) || other.status == status)&&(identical(other.scheduledStart, scheduledStart) || other.scheduledStart == scheduledStart)&&(identical(other.scheduledEnd, scheduledEnd) || other.scheduledEnd == scheduledEnd)&&(identical(other.paymentMode, paymentMode) || other.paymentMode == paymentMode)&&(identical(other.paymentStatus, paymentStatus) || other.paymentStatus == paymentStatus)&&(identical(other.basePricePaise, basePricePaise) || other.basePricePaise == basePricePaise)&&(identical(other.addonsPricePaise, addonsPricePaise) || other.addonsPricePaise == addonsPricePaise)&&(identical(other.travelFeePaise, travelFeePaise) || other.travelFeePaise == travelFeePaise)&&(identical(other.surgeUpliftPaise, surgeUpliftPaise) || other.surgeUpliftPaise == surgeUpliftPaise)&&(identical(other.discountPaise, discountPaise) || other.discountPaise == discountPaise)&&(identical(other.subtotalPaise, subtotalPaise) || other.subtotalPaise == subtotalPaise)&&(identical(other.gstPaise, gstPaise) || other.gstPaise == gstPaise)&&(identical(other.roundOffPaise, roundOffPaise) || other.roundOffPaise == roundOffPaise)&&(identical(other.totalPaise, totalPaise) || other.totalPaise == totalPaise)&&(identical(other.surgeMultiplierBps, surgeMultiplierBps) || other.surgeMultiplierBps == surgeMultiplierBps)&&(identical(other.gstRateBps, gstRateBps) || other.gstRateBps == gstRateBps)&&(identical(other.zoneId, zoneId) || other.zoneId == zoneId)&&(identical(other.serviceName, serviceName) || other.serviceName == serviceName)&&(identical(other.vehicleLabel, vehicleLabel) || other.vehicleLabel == vehicleLabel)&&(identical(other.addressLine, addressLine) || other.addressLine == addressLine)&&(identical(other.washerName, washerName) || other.washerName == washerName)&&(identical(other.customerNotes, customerNotes) || other.customerNotes == customerNotes)&&(identical(other.rating, rating) || other.rating == rating));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hashAll([runtimeType,id,bookingCode,status,scheduledStart,scheduledEnd,paymentMode,paymentStatus,basePricePaise,addonsPricePaise,travelFeePaise,surgeUpliftPaise,discountPaise,subtotalPaise,gstPaise,roundOffPaise,totalPaise,surgeMultiplierBps,gstRateBps,zoneId,serviceName,vehicleLabel,addressLine,washerName,customerNotes,rating]);

@override
String toString() {
  return 'Booking(id: $id, bookingCode: $bookingCode, status: $status, scheduledStart: $scheduledStart, scheduledEnd: $scheduledEnd, paymentMode: $paymentMode, paymentStatus: $paymentStatus, basePricePaise: $basePricePaise, addonsPricePaise: $addonsPricePaise, travelFeePaise: $travelFeePaise, surgeUpliftPaise: $surgeUpliftPaise, discountPaise: $discountPaise, subtotalPaise: $subtotalPaise, gstPaise: $gstPaise, roundOffPaise: $roundOffPaise, totalPaise: $totalPaise, surgeMultiplierBps: $surgeMultiplierBps, gstRateBps: $gstRateBps, zoneId: $zoneId, serviceName: $serviceName, vehicleLabel: $vehicleLabel, addressLine: $addressLine, washerName: $washerName, customerNotes: $customerNotes, rating: $rating)';
}


}

/// @nodoc
abstract mixin class $BookingCopyWith<$Res>  {
  factory $BookingCopyWith(Booking value, $Res Function(Booking) _then) = _$BookingCopyWithImpl;
@useResult
$Res call({
 String id, String bookingCode,@BookingStatusConverter() BookingStatus status, DateTime scheduledStart, DateTime scheduledEnd,@PaymentModeConverter() PaymentMode paymentMode,@PaymentStatusConverter() PaymentStatus paymentStatus,@PaiseConverter() Paise basePricePaise,@PaiseConverter() Paise addonsPricePaise,@PaiseConverter() Paise travelFeePaise,@PaiseConverter() Paise surgeUpliftPaise,@PaiseConverter() Paise discountPaise,@PaiseConverter() Paise subtotalPaise,@PaiseConverter() Paise gstPaise,@PaiseConverter() Paise roundOffPaise,@PaiseConverter() Paise totalPaise, int surgeMultiplierBps, int gstRateBps, String? zoneId, String? serviceName, String? vehicleLabel, String? addressLine, String? washerName, String? customerNotes, int? rating
});




}
/// @nodoc
class _$BookingCopyWithImpl<$Res>
    implements $BookingCopyWith<$Res> {
  _$BookingCopyWithImpl(this._self, this._then);

  final Booking _self;
  final $Res Function(Booking) _then;

/// Create a copy of Booking
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? bookingCode = null,Object? status = null,Object? scheduledStart = null,Object? scheduledEnd = null,Object? paymentMode = null,Object? paymentStatus = null,Object? basePricePaise = null,Object? addonsPricePaise = null,Object? travelFeePaise = null,Object? surgeUpliftPaise = null,Object? discountPaise = null,Object? subtotalPaise = null,Object? gstPaise = null,Object? roundOffPaise = null,Object? totalPaise = null,Object? surgeMultiplierBps = null,Object? gstRateBps = null,Object? zoneId = freezed,Object? serviceName = freezed,Object? vehicleLabel = freezed,Object? addressLine = freezed,Object? washerName = freezed,Object? customerNotes = freezed,Object? rating = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,bookingCode: null == bookingCode ? _self.bookingCode : bookingCode // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as BookingStatus,scheduledStart: null == scheduledStart ? _self.scheduledStart : scheduledStart // ignore: cast_nullable_to_non_nullable
as DateTime,scheduledEnd: null == scheduledEnd ? _self.scheduledEnd : scheduledEnd // ignore: cast_nullable_to_non_nullable
as DateTime,paymentMode: null == paymentMode ? _self.paymentMode : paymentMode // ignore: cast_nullable_to_non_nullable
as PaymentMode,paymentStatus: null == paymentStatus ? _self.paymentStatus : paymentStatus // ignore: cast_nullable_to_non_nullable
as PaymentStatus,basePricePaise: null == basePricePaise ? _self.basePricePaise : basePricePaise // ignore: cast_nullable_to_non_nullable
as Paise,addonsPricePaise: null == addonsPricePaise ? _self.addonsPricePaise : addonsPricePaise // ignore: cast_nullable_to_non_nullable
as Paise,travelFeePaise: null == travelFeePaise ? _self.travelFeePaise : travelFeePaise // ignore: cast_nullable_to_non_nullable
as Paise,surgeUpliftPaise: null == surgeUpliftPaise ? _self.surgeUpliftPaise : surgeUpliftPaise // ignore: cast_nullable_to_non_nullable
as Paise,discountPaise: null == discountPaise ? _self.discountPaise : discountPaise // ignore: cast_nullable_to_non_nullable
as Paise,subtotalPaise: null == subtotalPaise ? _self.subtotalPaise : subtotalPaise // ignore: cast_nullable_to_non_nullable
as Paise,gstPaise: null == gstPaise ? _self.gstPaise : gstPaise // ignore: cast_nullable_to_non_nullable
as Paise,roundOffPaise: null == roundOffPaise ? _self.roundOffPaise : roundOffPaise // ignore: cast_nullable_to_non_nullable
as Paise,totalPaise: null == totalPaise ? _self.totalPaise : totalPaise // ignore: cast_nullable_to_non_nullable
as Paise,surgeMultiplierBps: null == surgeMultiplierBps ? _self.surgeMultiplierBps : surgeMultiplierBps // ignore: cast_nullable_to_non_nullable
as int,gstRateBps: null == gstRateBps ? _self.gstRateBps : gstRateBps // ignore: cast_nullable_to_non_nullable
as int,zoneId: freezed == zoneId ? _self.zoneId : zoneId // ignore: cast_nullable_to_non_nullable
as String?,serviceName: freezed == serviceName ? _self.serviceName : serviceName // ignore: cast_nullable_to_non_nullable
as String?,vehicleLabel: freezed == vehicleLabel ? _self.vehicleLabel : vehicleLabel // ignore: cast_nullable_to_non_nullable
as String?,addressLine: freezed == addressLine ? _self.addressLine : addressLine // ignore: cast_nullable_to_non_nullable
as String?,washerName: freezed == washerName ? _self.washerName : washerName // ignore: cast_nullable_to_non_nullable
as String?,customerNotes: freezed == customerNotes ? _self.customerNotes : customerNotes // ignore: cast_nullable_to_non_nullable
as String?,rating: freezed == rating ? _self.rating : rating // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [Booking].
extension BookingPatterns on Booking {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Booking value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Booking() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Booking value)  $default,){
final _that = this;
switch (_that) {
case _Booking():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Booking value)?  $default,){
final _that = this;
switch (_that) {
case _Booking() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String bookingCode, @BookingStatusConverter()  BookingStatus status,  DateTime scheduledStart,  DateTime scheduledEnd, @PaymentModeConverter()  PaymentMode paymentMode, @PaymentStatusConverter()  PaymentStatus paymentStatus, @PaiseConverter()  Paise basePricePaise, @PaiseConverter()  Paise addonsPricePaise, @PaiseConverter()  Paise travelFeePaise, @PaiseConverter()  Paise surgeUpliftPaise, @PaiseConverter()  Paise discountPaise, @PaiseConverter()  Paise subtotalPaise, @PaiseConverter()  Paise gstPaise, @PaiseConverter()  Paise roundOffPaise, @PaiseConverter()  Paise totalPaise,  int surgeMultiplierBps,  int gstRateBps,  String? zoneId,  String? serviceName,  String? vehicleLabel,  String? addressLine,  String? washerName,  String? customerNotes,  int? rating)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Booking() when $default != null:
return $default(_that.id,_that.bookingCode,_that.status,_that.scheduledStart,_that.scheduledEnd,_that.paymentMode,_that.paymentStatus,_that.basePricePaise,_that.addonsPricePaise,_that.travelFeePaise,_that.surgeUpliftPaise,_that.discountPaise,_that.subtotalPaise,_that.gstPaise,_that.roundOffPaise,_that.totalPaise,_that.surgeMultiplierBps,_that.gstRateBps,_that.zoneId,_that.serviceName,_that.vehicleLabel,_that.addressLine,_that.washerName,_that.customerNotes,_that.rating);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String bookingCode, @BookingStatusConverter()  BookingStatus status,  DateTime scheduledStart,  DateTime scheduledEnd, @PaymentModeConverter()  PaymentMode paymentMode, @PaymentStatusConverter()  PaymentStatus paymentStatus, @PaiseConverter()  Paise basePricePaise, @PaiseConverter()  Paise addonsPricePaise, @PaiseConverter()  Paise travelFeePaise, @PaiseConverter()  Paise surgeUpliftPaise, @PaiseConverter()  Paise discountPaise, @PaiseConverter()  Paise subtotalPaise, @PaiseConverter()  Paise gstPaise, @PaiseConverter()  Paise roundOffPaise, @PaiseConverter()  Paise totalPaise,  int surgeMultiplierBps,  int gstRateBps,  String? zoneId,  String? serviceName,  String? vehicleLabel,  String? addressLine,  String? washerName,  String? customerNotes,  int? rating)  $default,) {final _that = this;
switch (_that) {
case _Booking():
return $default(_that.id,_that.bookingCode,_that.status,_that.scheduledStart,_that.scheduledEnd,_that.paymentMode,_that.paymentStatus,_that.basePricePaise,_that.addonsPricePaise,_that.travelFeePaise,_that.surgeUpliftPaise,_that.discountPaise,_that.subtotalPaise,_that.gstPaise,_that.roundOffPaise,_that.totalPaise,_that.surgeMultiplierBps,_that.gstRateBps,_that.zoneId,_that.serviceName,_that.vehicleLabel,_that.addressLine,_that.washerName,_that.customerNotes,_that.rating);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String bookingCode, @BookingStatusConverter()  BookingStatus status,  DateTime scheduledStart,  DateTime scheduledEnd, @PaymentModeConverter()  PaymentMode paymentMode, @PaymentStatusConverter()  PaymentStatus paymentStatus, @PaiseConverter()  Paise basePricePaise, @PaiseConverter()  Paise addonsPricePaise, @PaiseConverter()  Paise travelFeePaise, @PaiseConverter()  Paise surgeUpliftPaise, @PaiseConverter()  Paise discountPaise, @PaiseConverter()  Paise subtotalPaise, @PaiseConverter()  Paise gstPaise, @PaiseConverter()  Paise roundOffPaise, @PaiseConverter()  Paise totalPaise,  int surgeMultiplierBps,  int gstRateBps,  String? zoneId,  String? serviceName,  String? vehicleLabel,  String? addressLine,  String? washerName,  String? customerNotes,  int? rating)?  $default,) {final _that = this;
switch (_that) {
case _Booking() when $default != null:
return $default(_that.id,_that.bookingCode,_that.status,_that.scheduledStart,_that.scheduledEnd,_that.paymentMode,_that.paymentStatus,_that.basePricePaise,_that.addonsPricePaise,_that.travelFeePaise,_that.surgeUpliftPaise,_that.discountPaise,_that.subtotalPaise,_that.gstPaise,_that.roundOffPaise,_that.totalPaise,_that.surgeMultiplierBps,_that.gstRateBps,_that.zoneId,_that.serviceName,_that.vehicleLabel,_that.addressLine,_that.washerName,_that.customerNotes,_that.rating);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Booking extends Booking {
  const _Booking({required this.id, required this.bookingCode, @BookingStatusConverter() required this.status, required this.scheduledStart, required this.scheduledEnd, @PaymentModeConverter() required this.paymentMode, @PaymentStatusConverter() required this.paymentStatus, @PaiseConverter() required this.basePricePaise, @PaiseConverter() required this.addonsPricePaise, @PaiseConverter() required this.travelFeePaise, @PaiseConverter() required this.surgeUpliftPaise, @PaiseConverter() required this.discountPaise, @PaiseConverter() required this.subtotalPaise, @PaiseConverter() required this.gstPaise, @PaiseConverter() required this.roundOffPaise, @PaiseConverter() required this.totalPaise, required this.surgeMultiplierBps, required this.gstRateBps, this.zoneId, this.serviceName, this.vehicleLabel, this.addressLine, this.washerName, this.customerNotes, this.rating}): super._();
  factory _Booking.fromJson(Map<String, dynamic> json) => _$BookingFromJson(json);

@override final  String id;
@override final  String bookingCode;
@override@BookingStatusConverter() final  BookingStatus status;
@override final  DateTime scheduledStart;
@override final  DateTime scheduledEnd;
@override@PaymentModeConverter() final  PaymentMode paymentMode;
@override@PaymentStatusConverter() final  PaymentStatus paymentStatus;
@override@PaiseConverter() final  Paise basePricePaise;
@override@PaiseConverter() final  Paise addonsPricePaise;
@override@PaiseConverter() final  Paise travelFeePaise;
@override@PaiseConverter() final  Paise surgeUpliftPaise;
@override@PaiseConverter() final  Paise discountPaise;
@override@PaiseConverter() final  Paise subtotalPaise;
@override@PaiseConverter() final  Paise gstPaise;
@override@PaiseConverter() final  Paise roundOffPaise;
@override@PaiseConverter() final  Paise totalPaise;
@override final  int surgeMultiplierBps;
@override final  int gstRateBps;
/// Needed to offer other slots when rescheduling: slots are per zone,
/// and a move across zones is refused because the travel fee and the
/// washer pool are both zone-derived.
@override final  String? zoneId;
@override final  String? serviceName;
@override final  String? vehicleLabel;
@override final  String? addressLine;
@override final  String? washerName;
@override final  String? customerNotes;
@override final  int? rating;

/// Create a copy of Booking
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BookingCopyWith<_Booking> get copyWith => __$BookingCopyWithImpl<_Booking>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$BookingToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _Booking&&(identical(other.id, id) || other.id == id)&&(identical(other.bookingCode, bookingCode) || other.bookingCode == bookingCode)&&(identical(other.status, status) || other.status == status)&&(identical(other.scheduledStart, scheduledStart) || other.scheduledStart == scheduledStart)&&(identical(other.scheduledEnd, scheduledEnd) || other.scheduledEnd == scheduledEnd)&&(identical(other.paymentMode, paymentMode) || other.paymentMode == paymentMode)&&(identical(other.paymentStatus, paymentStatus) || other.paymentStatus == paymentStatus)&&(identical(other.basePricePaise, basePricePaise) || other.basePricePaise == basePricePaise)&&(identical(other.addonsPricePaise, addonsPricePaise) || other.addonsPricePaise == addonsPricePaise)&&(identical(other.travelFeePaise, travelFeePaise) || other.travelFeePaise == travelFeePaise)&&(identical(other.surgeUpliftPaise, surgeUpliftPaise) || other.surgeUpliftPaise == surgeUpliftPaise)&&(identical(other.discountPaise, discountPaise) || other.discountPaise == discountPaise)&&(identical(other.subtotalPaise, subtotalPaise) || other.subtotalPaise == subtotalPaise)&&(identical(other.gstPaise, gstPaise) || other.gstPaise == gstPaise)&&(identical(other.roundOffPaise, roundOffPaise) || other.roundOffPaise == roundOffPaise)&&(identical(other.totalPaise, totalPaise) || other.totalPaise == totalPaise)&&(identical(other.surgeMultiplierBps, surgeMultiplierBps) || other.surgeMultiplierBps == surgeMultiplierBps)&&(identical(other.gstRateBps, gstRateBps) || other.gstRateBps == gstRateBps)&&(identical(other.zoneId, zoneId) || other.zoneId == zoneId)&&(identical(other.serviceName, serviceName) || other.serviceName == serviceName)&&(identical(other.vehicleLabel, vehicleLabel) || other.vehicleLabel == vehicleLabel)&&(identical(other.addressLine, addressLine) || other.addressLine == addressLine)&&(identical(other.washerName, washerName) || other.washerName == washerName)&&(identical(other.customerNotes, customerNotes) || other.customerNotes == customerNotes)&&(identical(other.rating, rating) || other.rating == rating));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hashAll([runtimeType,id,bookingCode,status,scheduledStart,scheduledEnd,paymentMode,paymentStatus,basePricePaise,addonsPricePaise,travelFeePaise,surgeUpliftPaise,discountPaise,subtotalPaise,gstPaise,roundOffPaise,totalPaise,surgeMultiplierBps,gstRateBps,zoneId,serviceName,vehicleLabel,addressLine,washerName,customerNotes,rating]);

@override
String toString() {
  return 'Booking(id: $id, bookingCode: $bookingCode, status: $status, scheduledStart: $scheduledStart, scheduledEnd: $scheduledEnd, paymentMode: $paymentMode, paymentStatus: $paymentStatus, basePricePaise: $basePricePaise, addonsPricePaise: $addonsPricePaise, travelFeePaise: $travelFeePaise, surgeUpliftPaise: $surgeUpliftPaise, discountPaise: $discountPaise, subtotalPaise: $subtotalPaise, gstPaise: $gstPaise, roundOffPaise: $roundOffPaise, totalPaise: $totalPaise, surgeMultiplierBps: $surgeMultiplierBps, gstRateBps: $gstRateBps, zoneId: $zoneId, serviceName: $serviceName, vehicleLabel: $vehicleLabel, addressLine: $addressLine, washerName: $washerName, customerNotes: $customerNotes, rating: $rating)';
}


}

/// @nodoc
abstract mixin class _$BookingCopyWith<$Res> implements $BookingCopyWith<$Res> {
  factory _$BookingCopyWith(_Booking value, $Res Function(_Booking) _then) = __$BookingCopyWithImpl;
@override @useResult
$Res call({
 String id, String bookingCode,@BookingStatusConverter() BookingStatus status, DateTime scheduledStart, DateTime scheduledEnd,@PaymentModeConverter() PaymentMode paymentMode,@PaymentStatusConverter() PaymentStatus paymentStatus,@PaiseConverter() Paise basePricePaise,@PaiseConverter() Paise addonsPricePaise,@PaiseConverter() Paise travelFeePaise,@PaiseConverter() Paise surgeUpliftPaise,@PaiseConverter() Paise discountPaise,@PaiseConverter() Paise subtotalPaise,@PaiseConverter() Paise gstPaise,@PaiseConverter() Paise roundOffPaise,@PaiseConverter() Paise totalPaise, int surgeMultiplierBps, int gstRateBps, String? zoneId, String? serviceName, String? vehicleLabel, String? addressLine, String? washerName, String? customerNotes, int? rating
});




}
/// @nodoc
class __$BookingCopyWithImpl<$Res>
    implements _$BookingCopyWith<$Res> {
  __$BookingCopyWithImpl(this._self, this._then);

  final _Booking _self;
  final $Res Function(_Booking) _then;

/// Create a copy of Booking
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? bookingCode = null,Object? status = null,Object? scheduledStart = null,Object? scheduledEnd = null,Object? paymentMode = null,Object? paymentStatus = null,Object? basePricePaise = null,Object? addonsPricePaise = null,Object? travelFeePaise = null,Object? surgeUpliftPaise = null,Object? discountPaise = null,Object? subtotalPaise = null,Object? gstPaise = null,Object? roundOffPaise = null,Object? totalPaise = null,Object? surgeMultiplierBps = null,Object? gstRateBps = null,Object? zoneId = freezed,Object? serviceName = freezed,Object? vehicleLabel = freezed,Object? addressLine = freezed,Object? washerName = freezed,Object? customerNotes = freezed,Object? rating = freezed,}) {
  return _then(_Booking(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,bookingCode: null == bookingCode ? _self.bookingCode : bookingCode // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as BookingStatus,scheduledStart: null == scheduledStart ? _self.scheduledStart : scheduledStart // ignore: cast_nullable_to_non_nullable
as DateTime,scheduledEnd: null == scheduledEnd ? _self.scheduledEnd : scheduledEnd // ignore: cast_nullable_to_non_nullable
as DateTime,paymentMode: null == paymentMode ? _self.paymentMode : paymentMode // ignore: cast_nullable_to_non_nullable
as PaymentMode,paymentStatus: null == paymentStatus ? _self.paymentStatus : paymentStatus // ignore: cast_nullable_to_non_nullable
as PaymentStatus,basePricePaise: null == basePricePaise ? _self.basePricePaise : basePricePaise // ignore: cast_nullable_to_non_nullable
as Paise,addonsPricePaise: null == addonsPricePaise ? _self.addonsPricePaise : addonsPricePaise // ignore: cast_nullable_to_non_nullable
as Paise,travelFeePaise: null == travelFeePaise ? _self.travelFeePaise : travelFeePaise // ignore: cast_nullable_to_non_nullable
as Paise,surgeUpliftPaise: null == surgeUpliftPaise ? _self.surgeUpliftPaise : surgeUpliftPaise // ignore: cast_nullable_to_non_nullable
as Paise,discountPaise: null == discountPaise ? _self.discountPaise : discountPaise // ignore: cast_nullable_to_non_nullable
as Paise,subtotalPaise: null == subtotalPaise ? _self.subtotalPaise : subtotalPaise // ignore: cast_nullable_to_non_nullable
as Paise,gstPaise: null == gstPaise ? _self.gstPaise : gstPaise // ignore: cast_nullable_to_non_nullable
as Paise,roundOffPaise: null == roundOffPaise ? _self.roundOffPaise : roundOffPaise // ignore: cast_nullable_to_non_nullable
as Paise,totalPaise: null == totalPaise ? _self.totalPaise : totalPaise // ignore: cast_nullable_to_non_nullable
as Paise,surgeMultiplierBps: null == surgeMultiplierBps ? _self.surgeMultiplierBps : surgeMultiplierBps // ignore: cast_nullable_to_non_nullable
as int,gstRateBps: null == gstRateBps ? _self.gstRateBps : gstRateBps // ignore: cast_nullable_to_non_nullable
as int,zoneId: freezed == zoneId ? _self.zoneId : zoneId // ignore: cast_nullable_to_non_nullable
as String?,serviceName: freezed == serviceName ? _self.serviceName : serviceName // ignore: cast_nullable_to_non_nullable
as String?,vehicleLabel: freezed == vehicleLabel ? _self.vehicleLabel : vehicleLabel // ignore: cast_nullable_to_non_nullable
as String?,addressLine: freezed == addressLine ? _self.addressLine : addressLine // ignore: cast_nullable_to_non_nullable
as String?,washerName: freezed == washerName ? _self.washerName : washerName // ignore: cast_nullable_to_non_nullable
as String?,customerNotes: freezed == customerNotes ? _self.customerNotes : customerNotes // ignore: cast_nullable_to_non_nullable
as String?,rating: freezed == rating ? _self.rating : rating // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}

// dart format on
