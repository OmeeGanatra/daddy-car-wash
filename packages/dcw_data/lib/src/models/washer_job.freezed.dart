// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'washer_job.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$WasherJob {

 String get bookingId; String get bookingCode;@BookingStatusConverter() BookingStatus get status; DateTime get scheduledStart; DateTime get scheduledEnd;@PaymentModeConverter() PaymentMode get paymentMode;@PaiseConverter() Paise get totalPaise; String get serviceName; int get durationMinutes; String get make; String get model;@VehicleClassConverter() VehicleClass get vehicleClass; String? get color; String? get customerNotes; String? get line1; String? get line2; String? get parkingNotes; String? get gateAccessNotes; String? get registrationNo;@NullableLatLngConverter() LatLng? get location; String? get landmark; String? get pincode; String? get city;
/// Create a copy of WasherJob
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WasherJobCopyWith<WasherJob> get copyWith => _$WasherJobCopyWithImpl<WasherJob>(this as WasherJob, _$identity);

  /// Serializes this WasherJob to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WasherJob&&(identical(other.bookingId, bookingId) || other.bookingId == bookingId)&&(identical(other.bookingCode, bookingCode) || other.bookingCode == bookingCode)&&(identical(other.status, status) || other.status == status)&&(identical(other.scheduledStart, scheduledStart) || other.scheduledStart == scheduledStart)&&(identical(other.scheduledEnd, scheduledEnd) || other.scheduledEnd == scheduledEnd)&&(identical(other.paymentMode, paymentMode) || other.paymentMode == paymentMode)&&(identical(other.totalPaise, totalPaise) || other.totalPaise == totalPaise)&&(identical(other.serviceName, serviceName) || other.serviceName == serviceName)&&(identical(other.durationMinutes, durationMinutes) || other.durationMinutes == durationMinutes)&&(identical(other.make, make) || other.make == make)&&(identical(other.model, model) || other.model == model)&&(identical(other.vehicleClass, vehicleClass) || other.vehicleClass == vehicleClass)&&(identical(other.color, color) || other.color == color)&&(identical(other.customerNotes, customerNotes) || other.customerNotes == customerNotes)&&(identical(other.line1, line1) || other.line1 == line1)&&(identical(other.line2, line2) || other.line2 == line2)&&(identical(other.parkingNotes, parkingNotes) || other.parkingNotes == parkingNotes)&&(identical(other.gateAccessNotes, gateAccessNotes) || other.gateAccessNotes == gateAccessNotes)&&(identical(other.registrationNo, registrationNo) || other.registrationNo == registrationNo)&&(identical(other.location, location) || other.location == location)&&(identical(other.landmark, landmark) || other.landmark == landmark)&&(identical(other.pincode, pincode) || other.pincode == pincode)&&(identical(other.city, city) || other.city == city));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hashAll([runtimeType,bookingId,bookingCode,status,scheduledStart,scheduledEnd,paymentMode,totalPaise,serviceName,durationMinutes,make,model,vehicleClass,color,customerNotes,line1,line2,parkingNotes,gateAccessNotes,registrationNo,location,landmark,pincode,city]);

@override
String toString() {
  return 'WasherJob(bookingId: $bookingId, bookingCode: $bookingCode, status: $status, scheduledStart: $scheduledStart, scheduledEnd: $scheduledEnd, paymentMode: $paymentMode, totalPaise: $totalPaise, serviceName: $serviceName, durationMinutes: $durationMinutes, make: $make, model: $model, vehicleClass: $vehicleClass, color: $color, customerNotes: $customerNotes, line1: $line1, line2: $line2, parkingNotes: $parkingNotes, gateAccessNotes: $gateAccessNotes, registrationNo: $registrationNo, location: $location, landmark: $landmark, pincode: $pincode, city: $city)';
}


}

/// @nodoc
abstract mixin class $WasherJobCopyWith<$Res>  {
  factory $WasherJobCopyWith(WasherJob value, $Res Function(WasherJob) _then) = _$WasherJobCopyWithImpl;
@useResult
$Res call({
 String bookingId, String bookingCode,@BookingStatusConverter() BookingStatus status, DateTime scheduledStart, DateTime scheduledEnd,@PaymentModeConverter() PaymentMode paymentMode,@PaiseConverter() Paise totalPaise, String serviceName, int durationMinutes, String make, String model,@VehicleClassConverter() VehicleClass vehicleClass, String? color, String? customerNotes, String? line1, String? line2, String? parkingNotes, String? gateAccessNotes, String? registrationNo,@NullableLatLngConverter() LatLng? location, String? landmark, String? pincode, String? city
});




}
/// @nodoc
class _$WasherJobCopyWithImpl<$Res>
    implements $WasherJobCopyWith<$Res> {
  _$WasherJobCopyWithImpl(this._self, this._then);

  final WasherJob _self;
  final $Res Function(WasherJob) _then;

/// Create a copy of WasherJob
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? bookingId = null,Object? bookingCode = null,Object? status = null,Object? scheduledStart = null,Object? scheduledEnd = null,Object? paymentMode = null,Object? totalPaise = null,Object? serviceName = null,Object? durationMinutes = null,Object? make = null,Object? model = null,Object? vehicleClass = null,Object? color = freezed,Object? customerNotes = freezed,Object? line1 = freezed,Object? line2 = freezed,Object? parkingNotes = freezed,Object? gateAccessNotes = freezed,Object? registrationNo = freezed,Object? location = freezed,Object? landmark = freezed,Object? pincode = freezed,Object? city = freezed,}) {
  return _then(_self.copyWith(
bookingId: null == bookingId ? _self.bookingId : bookingId // ignore: cast_nullable_to_non_nullable
as String,bookingCode: null == bookingCode ? _self.bookingCode : bookingCode // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as BookingStatus,scheduledStart: null == scheduledStart ? _self.scheduledStart : scheduledStart // ignore: cast_nullable_to_non_nullable
as DateTime,scheduledEnd: null == scheduledEnd ? _self.scheduledEnd : scheduledEnd // ignore: cast_nullable_to_non_nullable
as DateTime,paymentMode: null == paymentMode ? _self.paymentMode : paymentMode // ignore: cast_nullable_to_non_nullable
as PaymentMode,totalPaise: null == totalPaise ? _self.totalPaise : totalPaise // ignore: cast_nullable_to_non_nullable
as Paise,serviceName: null == serviceName ? _self.serviceName : serviceName // ignore: cast_nullable_to_non_nullable
as String,durationMinutes: null == durationMinutes ? _self.durationMinutes : durationMinutes // ignore: cast_nullable_to_non_nullable
as int,make: null == make ? _self.make : make // ignore: cast_nullable_to_non_nullable
as String,model: null == model ? _self.model : model // ignore: cast_nullable_to_non_nullable
as String,vehicleClass: null == vehicleClass ? _self.vehicleClass : vehicleClass // ignore: cast_nullable_to_non_nullable
as VehicleClass,color: freezed == color ? _self.color : color // ignore: cast_nullable_to_non_nullable
as String?,customerNotes: freezed == customerNotes ? _self.customerNotes : customerNotes // ignore: cast_nullable_to_non_nullable
as String?,line1: freezed == line1 ? _self.line1 : line1 // ignore: cast_nullable_to_non_nullable
as String?,line2: freezed == line2 ? _self.line2 : line2 // ignore: cast_nullable_to_non_nullable
as String?,parkingNotes: freezed == parkingNotes ? _self.parkingNotes : parkingNotes // ignore: cast_nullable_to_non_nullable
as String?,gateAccessNotes: freezed == gateAccessNotes ? _self.gateAccessNotes : gateAccessNotes // ignore: cast_nullable_to_non_nullable
as String?,registrationNo: freezed == registrationNo ? _self.registrationNo : registrationNo // ignore: cast_nullable_to_non_nullable
as String?,location: freezed == location ? _self.location : location // ignore: cast_nullable_to_non_nullable
as LatLng?,landmark: freezed == landmark ? _self.landmark : landmark // ignore: cast_nullable_to_non_nullable
as String?,pincode: freezed == pincode ? _self.pincode : pincode // ignore: cast_nullable_to_non_nullable
as String?,city: freezed == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [WasherJob].
extension WasherJobPatterns on WasherJob {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _WasherJob value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _WasherJob() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _WasherJob value)  $default,){
final _that = this;
switch (_that) {
case _WasherJob():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _WasherJob value)?  $default,){
final _that = this;
switch (_that) {
case _WasherJob() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String bookingId,  String bookingCode, @BookingStatusConverter()  BookingStatus status,  DateTime scheduledStart,  DateTime scheduledEnd, @PaymentModeConverter()  PaymentMode paymentMode, @PaiseConverter()  Paise totalPaise,  String serviceName,  int durationMinutes,  String make,  String model, @VehicleClassConverter()  VehicleClass vehicleClass,  String? color,  String? customerNotes,  String? line1,  String? line2,  String? parkingNotes,  String? gateAccessNotes,  String? registrationNo, @NullableLatLngConverter()  LatLng? location,  String? landmark,  String? pincode,  String? city)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _WasherJob() when $default != null:
return $default(_that.bookingId,_that.bookingCode,_that.status,_that.scheduledStart,_that.scheduledEnd,_that.paymentMode,_that.totalPaise,_that.serviceName,_that.durationMinutes,_that.make,_that.model,_that.vehicleClass,_that.color,_that.customerNotes,_that.line1,_that.line2,_that.parkingNotes,_that.gateAccessNotes,_that.registrationNo,_that.location,_that.landmark,_that.pincode,_that.city);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String bookingId,  String bookingCode, @BookingStatusConverter()  BookingStatus status,  DateTime scheduledStart,  DateTime scheduledEnd, @PaymentModeConverter()  PaymentMode paymentMode, @PaiseConverter()  Paise totalPaise,  String serviceName,  int durationMinutes,  String make,  String model, @VehicleClassConverter()  VehicleClass vehicleClass,  String? color,  String? customerNotes,  String? line1,  String? line2,  String? parkingNotes,  String? gateAccessNotes,  String? registrationNo, @NullableLatLngConverter()  LatLng? location,  String? landmark,  String? pincode,  String? city)  $default,) {final _that = this;
switch (_that) {
case _WasherJob():
return $default(_that.bookingId,_that.bookingCode,_that.status,_that.scheduledStart,_that.scheduledEnd,_that.paymentMode,_that.totalPaise,_that.serviceName,_that.durationMinutes,_that.make,_that.model,_that.vehicleClass,_that.color,_that.customerNotes,_that.line1,_that.line2,_that.parkingNotes,_that.gateAccessNotes,_that.registrationNo,_that.location,_that.landmark,_that.pincode,_that.city);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String bookingId,  String bookingCode, @BookingStatusConverter()  BookingStatus status,  DateTime scheduledStart,  DateTime scheduledEnd, @PaymentModeConverter()  PaymentMode paymentMode, @PaiseConverter()  Paise totalPaise,  String serviceName,  int durationMinutes,  String make,  String model, @VehicleClassConverter()  VehicleClass vehicleClass,  String? color,  String? customerNotes,  String? line1,  String? line2,  String? parkingNotes,  String? gateAccessNotes,  String? registrationNo, @NullableLatLngConverter()  LatLng? location,  String? landmark,  String? pincode,  String? city)?  $default,) {final _that = this;
switch (_that) {
case _WasherJob() when $default != null:
return $default(_that.bookingId,_that.bookingCode,_that.status,_that.scheduledStart,_that.scheduledEnd,_that.paymentMode,_that.totalPaise,_that.serviceName,_that.durationMinutes,_that.make,_that.model,_that.vehicleClass,_that.color,_that.customerNotes,_that.line1,_that.line2,_that.parkingNotes,_that.gateAccessNotes,_that.registrationNo,_that.location,_that.landmark,_that.pincode,_that.city);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _WasherJob extends WasherJob {
  const _WasherJob({required this.bookingId, required this.bookingCode, @BookingStatusConverter() required this.status, required this.scheduledStart, required this.scheduledEnd, @PaymentModeConverter() required this.paymentMode, @PaiseConverter() required this.totalPaise, required this.serviceName, required this.durationMinutes, required this.make, required this.model, @VehicleClassConverter() required this.vehicleClass, this.color, this.customerNotes, this.line1, this.line2, this.parkingNotes, this.gateAccessNotes, this.registrationNo, @NullableLatLngConverter() this.location, this.landmark, this.pincode, this.city}): super._();
  factory _WasherJob.fromJson(Map<String, dynamic> json) => _$WasherJobFromJson(json);

@override final  String bookingId;
@override final  String bookingCode;
@override@BookingStatusConverter() final  BookingStatus status;
@override final  DateTime scheduledStart;
@override final  DateTime scheduledEnd;
@override@PaymentModeConverter() final  PaymentMode paymentMode;
@override@PaiseConverter() final  Paise totalPaise;
@override final  String serviceName;
@override final  int durationMinutes;
@override final  String make;
@override final  String model;
@override@VehicleClassConverter() final  VehicleClass vehicleClass;
@override final  String? color;
@override final  String? customerNotes;
@override final  String? line1;
@override final  String? line2;
@override final  String? parkingNotes;
@override final  String? gateAccessNotes;
@override final  String? registrationNo;
@override@NullableLatLngConverter() final  LatLng? location;
@override final  String? landmark;
@override final  String? pincode;
@override final  String? city;

/// Create a copy of WasherJob
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$WasherJobCopyWith<_WasherJob> get copyWith => __$WasherJobCopyWithImpl<_WasherJob>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$WasherJobToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _WasherJob&&(identical(other.bookingId, bookingId) || other.bookingId == bookingId)&&(identical(other.bookingCode, bookingCode) || other.bookingCode == bookingCode)&&(identical(other.status, status) || other.status == status)&&(identical(other.scheduledStart, scheduledStart) || other.scheduledStart == scheduledStart)&&(identical(other.scheduledEnd, scheduledEnd) || other.scheduledEnd == scheduledEnd)&&(identical(other.paymentMode, paymentMode) || other.paymentMode == paymentMode)&&(identical(other.totalPaise, totalPaise) || other.totalPaise == totalPaise)&&(identical(other.serviceName, serviceName) || other.serviceName == serviceName)&&(identical(other.durationMinutes, durationMinutes) || other.durationMinutes == durationMinutes)&&(identical(other.make, make) || other.make == make)&&(identical(other.model, model) || other.model == model)&&(identical(other.vehicleClass, vehicleClass) || other.vehicleClass == vehicleClass)&&(identical(other.color, color) || other.color == color)&&(identical(other.customerNotes, customerNotes) || other.customerNotes == customerNotes)&&(identical(other.line1, line1) || other.line1 == line1)&&(identical(other.line2, line2) || other.line2 == line2)&&(identical(other.parkingNotes, parkingNotes) || other.parkingNotes == parkingNotes)&&(identical(other.gateAccessNotes, gateAccessNotes) || other.gateAccessNotes == gateAccessNotes)&&(identical(other.registrationNo, registrationNo) || other.registrationNo == registrationNo)&&(identical(other.location, location) || other.location == location)&&(identical(other.landmark, landmark) || other.landmark == landmark)&&(identical(other.pincode, pincode) || other.pincode == pincode)&&(identical(other.city, city) || other.city == city));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hashAll([runtimeType,bookingId,bookingCode,status,scheduledStart,scheduledEnd,paymentMode,totalPaise,serviceName,durationMinutes,make,model,vehicleClass,color,customerNotes,line1,line2,parkingNotes,gateAccessNotes,registrationNo,location,landmark,pincode,city]);

@override
String toString() {
  return 'WasherJob(bookingId: $bookingId, bookingCode: $bookingCode, status: $status, scheduledStart: $scheduledStart, scheduledEnd: $scheduledEnd, paymentMode: $paymentMode, totalPaise: $totalPaise, serviceName: $serviceName, durationMinutes: $durationMinutes, make: $make, model: $model, vehicleClass: $vehicleClass, color: $color, customerNotes: $customerNotes, line1: $line1, line2: $line2, parkingNotes: $parkingNotes, gateAccessNotes: $gateAccessNotes, registrationNo: $registrationNo, location: $location, landmark: $landmark, pincode: $pincode, city: $city)';
}


}

/// @nodoc
abstract mixin class _$WasherJobCopyWith<$Res> implements $WasherJobCopyWith<$Res> {
  factory _$WasherJobCopyWith(_WasherJob value, $Res Function(_WasherJob) _then) = __$WasherJobCopyWithImpl;
@override @useResult
$Res call({
 String bookingId, String bookingCode,@BookingStatusConverter() BookingStatus status, DateTime scheduledStart, DateTime scheduledEnd,@PaymentModeConverter() PaymentMode paymentMode,@PaiseConverter() Paise totalPaise, String serviceName, int durationMinutes, String make, String model,@VehicleClassConverter() VehicleClass vehicleClass, String? color, String? customerNotes, String? line1, String? line2, String? parkingNotes, String? gateAccessNotes, String? registrationNo,@NullableLatLngConverter() LatLng? location, String? landmark, String? pincode, String? city
});




}
/// @nodoc
class __$WasherJobCopyWithImpl<$Res>
    implements _$WasherJobCopyWith<$Res> {
  __$WasherJobCopyWithImpl(this._self, this._then);

  final _WasherJob _self;
  final $Res Function(_WasherJob) _then;

/// Create a copy of WasherJob
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? bookingId = null,Object? bookingCode = null,Object? status = null,Object? scheduledStart = null,Object? scheduledEnd = null,Object? paymentMode = null,Object? totalPaise = null,Object? serviceName = null,Object? durationMinutes = null,Object? make = null,Object? model = null,Object? vehicleClass = null,Object? color = freezed,Object? customerNotes = freezed,Object? line1 = freezed,Object? line2 = freezed,Object? parkingNotes = freezed,Object? gateAccessNotes = freezed,Object? registrationNo = freezed,Object? location = freezed,Object? landmark = freezed,Object? pincode = freezed,Object? city = freezed,}) {
  return _then(_WasherJob(
bookingId: null == bookingId ? _self.bookingId : bookingId // ignore: cast_nullable_to_non_nullable
as String,bookingCode: null == bookingCode ? _self.bookingCode : bookingCode // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as BookingStatus,scheduledStart: null == scheduledStart ? _self.scheduledStart : scheduledStart // ignore: cast_nullable_to_non_nullable
as DateTime,scheduledEnd: null == scheduledEnd ? _self.scheduledEnd : scheduledEnd // ignore: cast_nullable_to_non_nullable
as DateTime,paymentMode: null == paymentMode ? _self.paymentMode : paymentMode // ignore: cast_nullable_to_non_nullable
as PaymentMode,totalPaise: null == totalPaise ? _self.totalPaise : totalPaise // ignore: cast_nullable_to_non_nullable
as Paise,serviceName: null == serviceName ? _self.serviceName : serviceName // ignore: cast_nullable_to_non_nullable
as String,durationMinutes: null == durationMinutes ? _self.durationMinutes : durationMinutes // ignore: cast_nullable_to_non_nullable
as int,make: null == make ? _self.make : make // ignore: cast_nullable_to_non_nullable
as String,model: null == model ? _self.model : model // ignore: cast_nullable_to_non_nullable
as String,vehicleClass: null == vehicleClass ? _self.vehicleClass : vehicleClass // ignore: cast_nullable_to_non_nullable
as VehicleClass,color: freezed == color ? _self.color : color // ignore: cast_nullable_to_non_nullable
as String?,customerNotes: freezed == customerNotes ? _self.customerNotes : customerNotes // ignore: cast_nullable_to_non_nullable
as String?,line1: freezed == line1 ? _self.line1 : line1 // ignore: cast_nullable_to_non_nullable
as String?,line2: freezed == line2 ? _self.line2 : line2 // ignore: cast_nullable_to_non_nullable
as String?,parkingNotes: freezed == parkingNotes ? _self.parkingNotes : parkingNotes // ignore: cast_nullable_to_non_nullable
as String?,gateAccessNotes: freezed == gateAccessNotes ? _self.gateAccessNotes : gateAccessNotes // ignore: cast_nullable_to_non_nullable
as String?,registrationNo: freezed == registrationNo ? _self.registrationNo : registrationNo // ignore: cast_nullable_to_non_nullable
as String?,location: freezed == location ? _self.location : location // ignore: cast_nullable_to_non_nullable
as LatLng?,landmark: freezed == landmark ? _self.landmark : landmark // ignore: cast_nullable_to_non_nullable
as String?,pincode: freezed == pincode ? _self.pincode : pincode // ignore: cast_nullable_to_non_nullable
as String?,city: freezed == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc
mixin _$JobOffer {

 String get id; String get bookingId; DateTime get offeredAt; DateTime get expiresAt; WasherJob get job;
/// Create a copy of JobOffer
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$JobOfferCopyWith<JobOffer> get copyWith => _$JobOfferCopyWithImpl<JobOffer>(this as JobOffer, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is JobOffer&&(identical(other.id, id) || other.id == id)&&(identical(other.bookingId, bookingId) || other.bookingId == bookingId)&&(identical(other.offeredAt, offeredAt) || other.offeredAt == offeredAt)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt)&&(identical(other.job, job) || other.job == job));
}


@override
int get hashCode => Object.hash(runtimeType,id,bookingId,offeredAt,expiresAt,job);

@override
String toString() {
  return 'JobOffer(id: $id, bookingId: $bookingId, offeredAt: $offeredAt, expiresAt: $expiresAt, job: $job)';
}


}

/// @nodoc
abstract mixin class $JobOfferCopyWith<$Res>  {
  factory $JobOfferCopyWith(JobOffer value, $Res Function(JobOffer) _then) = _$JobOfferCopyWithImpl;
@useResult
$Res call({
 String id, String bookingId, DateTime offeredAt, DateTime expiresAt, WasherJob job
});


$WasherJobCopyWith<$Res> get job;

}
/// @nodoc
class _$JobOfferCopyWithImpl<$Res>
    implements $JobOfferCopyWith<$Res> {
  _$JobOfferCopyWithImpl(this._self, this._then);

  final JobOffer _self;
  final $Res Function(JobOffer) _then;

/// Create a copy of JobOffer
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? bookingId = null,Object? offeredAt = null,Object? expiresAt = null,Object? job = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,bookingId: null == bookingId ? _self.bookingId : bookingId // ignore: cast_nullable_to_non_nullable
as String,offeredAt: null == offeredAt ? _self.offeredAt : offeredAt // ignore: cast_nullable_to_non_nullable
as DateTime,expiresAt: null == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as DateTime,job: null == job ? _self.job : job // ignore: cast_nullable_to_non_nullable
as WasherJob,
  ));
}
/// Create a copy of JobOffer
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$WasherJobCopyWith<$Res> get job {
  
  return $WasherJobCopyWith<$Res>(_self.job, (value) {
    return _then(_self.copyWith(job: value));
  });
}
}


/// Adds pattern-matching-related methods to [JobOffer].
extension JobOfferPatterns on JobOffer {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _JobOffer value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _JobOffer() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _JobOffer value)  $default,){
final _that = this;
switch (_that) {
case _JobOffer():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _JobOffer value)?  $default,){
final _that = this;
switch (_that) {
case _JobOffer() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String bookingId,  DateTime offeredAt,  DateTime expiresAt,  WasherJob job)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _JobOffer() when $default != null:
return $default(_that.id,_that.bookingId,_that.offeredAt,_that.expiresAt,_that.job);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String bookingId,  DateTime offeredAt,  DateTime expiresAt,  WasherJob job)  $default,) {final _that = this;
switch (_that) {
case _JobOffer():
return $default(_that.id,_that.bookingId,_that.offeredAt,_that.expiresAt,_that.job);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String bookingId,  DateTime offeredAt,  DateTime expiresAt,  WasherJob job)?  $default,) {final _that = this;
switch (_that) {
case _JobOffer() when $default != null:
return $default(_that.id,_that.bookingId,_that.offeredAt,_that.expiresAt,_that.job);case _:
  return null;

}
}

}

/// @nodoc


class _JobOffer extends JobOffer {
  const _JobOffer({required this.id, required this.bookingId, required this.offeredAt, required this.expiresAt, required this.job}): super._();
  

@override final  String id;
@override final  String bookingId;
@override final  DateTime offeredAt;
@override final  DateTime expiresAt;
@override final  WasherJob job;

/// Create a copy of JobOffer
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$JobOfferCopyWith<_JobOffer> get copyWith => __$JobOfferCopyWithImpl<_JobOffer>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _JobOffer&&(identical(other.id, id) || other.id == id)&&(identical(other.bookingId, bookingId) || other.bookingId == bookingId)&&(identical(other.offeredAt, offeredAt) || other.offeredAt == offeredAt)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt)&&(identical(other.job, job) || other.job == job));
}


@override
int get hashCode => Object.hash(runtimeType,id,bookingId,offeredAt,expiresAt,job);

@override
String toString() {
  return 'JobOffer(id: $id, bookingId: $bookingId, offeredAt: $offeredAt, expiresAt: $expiresAt, job: $job)';
}


}

/// @nodoc
abstract mixin class _$JobOfferCopyWith<$Res> implements $JobOfferCopyWith<$Res> {
  factory _$JobOfferCopyWith(_JobOffer value, $Res Function(_JobOffer) _then) = __$JobOfferCopyWithImpl;
@override @useResult
$Res call({
 String id, String bookingId, DateTime offeredAt, DateTime expiresAt, WasherJob job
});


@override $WasherJobCopyWith<$Res> get job;

}
/// @nodoc
class __$JobOfferCopyWithImpl<$Res>
    implements _$JobOfferCopyWith<$Res> {
  __$JobOfferCopyWithImpl(this._self, this._then);

  final _JobOffer _self;
  final $Res Function(_JobOffer) _then;

/// Create a copy of JobOffer
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? bookingId = null,Object? offeredAt = null,Object? expiresAt = null,Object? job = null,}) {
  return _then(_JobOffer(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,bookingId: null == bookingId ? _self.bookingId : bookingId // ignore: cast_nullable_to_non_nullable
as String,offeredAt: null == offeredAt ? _self.offeredAt : offeredAt // ignore: cast_nullable_to_non_nullable
as DateTime,expiresAt: null == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as DateTime,job: null == job ? _self.job : job // ignore: cast_nullable_to_non_nullable
as WasherJob,
  ));
}

/// Create a copy of JobOffer
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$WasherJobCopyWith<$Res> get job {
  
  return $WasherJobCopyWith<$Res>(_self.job, (value) {
    return _then(_self.copyWith(job: value));
  });
}
}


/// @nodoc
mixin _$ChecklistEntry {

 String get id; String get bookingId; String get labelSnapshot; bool get isMandatory; bool get isDone;
/// Create a copy of ChecklistEntry
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ChecklistEntryCopyWith<ChecklistEntry> get copyWith => _$ChecklistEntryCopyWithImpl<ChecklistEntry>(this as ChecklistEntry, _$identity);

  /// Serializes this ChecklistEntry to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ChecklistEntry&&(identical(other.id, id) || other.id == id)&&(identical(other.bookingId, bookingId) || other.bookingId == bookingId)&&(identical(other.labelSnapshot, labelSnapshot) || other.labelSnapshot == labelSnapshot)&&(identical(other.isMandatory, isMandatory) || other.isMandatory == isMandatory)&&(identical(other.isDone, isDone) || other.isDone == isDone));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,bookingId,labelSnapshot,isMandatory,isDone);

@override
String toString() {
  return 'ChecklistEntry(id: $id, bookingId: $bookingId, labelSnapshot: $labelSnapshot, isMandatory: $isMandatory, isDone: $isDone)';
}


}

/// @nodoc
abstract mixin class $ChecklistEntryCopyWith<$Res>  {
  factory $ChecklistEntryCopyWith(ChecklistEntry value, $Res Function(ChecklistEntry) _then) = _$ChecklistEntryCopyWithImpl;
@useResult
$Res call({
 String id, String bookingId, String labelSnapshot, bool isMandatory, bool isDone
});




}
/// @nodoc
class _$ChecklistEntryCopyWithImpl<$Res>
    implements $ChecklistEntryCopyWith<$Res> {
  _$ChecklistEntryCopyWithImpl(this._self, this._then);

  final ChecklistEntry _self;
  final $Res Function(ChecklistEntry) _then;

/// Create a copy of ChecklistEntry
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? bookingId = null,Object? labelSnapshot = null,Object? isMandatory = null,Object? isDone = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,bookingId: null == bookingId ? _self.bookingId : bookingId // ignore: cast_nullable_to_non_nullable
as String,labelSnapshot: null == labelSnapshot ? _self.labelSnapshot : labelSnapshot // ignore: cast_nullable_to_non_nullable
as String,isMandatory: null == isMandatory ? _self.isMandatory : isMandatory // ignore: cast_nullable_to_non_nullable
as bool,isDone: null == isDone ? _self.isDone : isDone // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [ChecklistEntry].
extension ChecklistEntryPatterns on ChecklistEntry {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ChecklistEntry value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ChecklistEntry() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ChecklistEntry value)  $default,){
final _that = this;
switch (_that) {
case _ChecklistEntry():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ChecklistEntry value)?  $default,){
final _that = this;
switch (_that) {
case _ChecklistEntry() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String bookingId,  String labelSnapshot,  bool isMandatory,  bool isDone)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ChecklistEntry() when $default != null:
return $default(_that.id,_that.bookingId,_that.labelSnapshot,_that.isMandatory,_that.isDone);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String bookingId,  String labelSnapshot,  bool isMandatory,  bool isDone)  $default,) {final _that = this;
switch (_that) {
case _ChecklistEntry():
return $default(_that.id,_that.bookingId,_that.labelSnapshot,_that.isMandatory,_that.isDone);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String bookingId,  String labelSnapshot,  bool isMandatory,  bool isDone)?  $default,) {final _that = this;
switch (_that) {
case _ChecklistEntry() when $default != null:
return $default(_that.id,_that.bookingId,_that.labelSnapshot,_that.isMandatory,_that.isDone);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ChecklistEntry implements ChecklistEntry {
  const _ChecklistEntry({required this.id, required this.bookingId, required this.labelSnapshot, required this.isMandatory, required this.isDone});
  factory _ChecklistEntry.fromJson(Map<String, dynamic> json) => _$ChecklistEntryFromJson(json);

@override final  String id;
@override final  String bookingId;
@override final  String labelSnapshot;
@override final  bool isMandatory;
@override final  bool isDone;

/// Create a copy of ChecklistEntry
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ChecklistEntryCopyWith<_ChecklistEntry> get copyWith => __$ChecklistEntryCopyWithImpl<_ChecklistEntry>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ChecklistEntryToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ChecklistEntry&&(identical(other.id, id) || other.id == id)&&(identical(other.bookingId, bookingId) || other.bookingId == bookingId)&&(identical(other.labelSnapshot, labelSnapshot) || other.labelSnapshot == labelSnapshot)&&(identical(other.isMandatory, isMandatory) || other.isMandatory == isMandatory)&&(identical(other.isDone, isDone) || other.isDone == isDone));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,bookingId,labelSnapshot,isMandatory,isDone);

@override
String toString() {
  return 'ChecklistEntry(id: $id, bookingId: $bookingId, labelSnapshot: $labelSnapshot, isMandatory: $isMandatory, isDone: $isDone)';
}


}

/// @nodoc
abstract mixin class _$ChecklistEntryCopyWith<$Res> implements $ChecklistEntryCopyWith<$Res> {
  factory _$ChecklistEntryCopyWith(_ChecklistEntry value, $Res Function(_ChecklistEntry) _then) = __$ChecklistEntryCopyWithImpl;
@override @useResult
$Res call({
 String id, String bookingId, String labelSnapshot, bool isMandatory, bool isDone
});




}
/// @nodoc
class __$ChecklistEntryCopyWithImpl<$Res>
    implements _$ChecklistEntryCopyWith<$Res> {
  __$ChecklistEntryCopyWithImpl(this._self, this._then);

  final _ChecklistEntry _self;
  final $Res Function(_ChecklistEntry) _then;

/// Create a copy of ChecklistEntry
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? bookingId = null,Object? labelSnapshot = null,Object? isMandatory = null,Object? isDone = null,}) {
  return _then(_ChecklistEntry(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,bookingId: null == bookingId ? _self.bookingId : bookingId // ignore: cast_nullable_to_non_nullable
as String,labelSnapshot: null == labelSnapshot ? _self.labelSnapshot : labelSnapshot // ignore: cast_nullable_to_non_nullable
as String,isMandatory: null == isMandatory ? _self.isMandatory : isMandatory // ignore: cast_nullable_to_non_nullable
as bool,isDone: null == isDone ? _self.isDone : isDone // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}


/// @nodoc
mixin _$JobPhoto {

 String get id; String get bookingId;@PhotoPhaseConverter() PhotoPhase get phase;@PhotoAngleConverter() PhotoAngle get angle; String get storagePath;
/// Create a copy of JobPhoto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$JobPhotoCopyWith<JobPhoto> get copyWith => _$JobPhotoCopyWithImpl<JobPhoto>(this as JobPhoto, _$identity);

  /// Serializes this JobPhoto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is JobPhoto&&(identical(other.id, id) || other.id == id)&&(identical(other.bookingId, bookingId) || other.bookingId == bookingId)&&(identical(other.phase, phase) || other.phase == phase)&&(identical(other.angle, angle) || other.angle == angle)&&(identical(other.storagePath, storagePath) || other.storagePath == storagePath));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,bookingId,phase,angle,storagePath);

@override
String toString() {
  return 'JobPhoto(id: $id, bookingId: $bookingId, phase: $phase, angle: $angle, storagePath: $storagePath)';
}


}

/// @nodoc
abstract mixin class $JobPhotoCopyWith<$Res>  {
  factory $JobPhotoCopyWith(JobPhoto value, $Res Function(JobPhoto) _then) = _$JobPhotoCopyWithImpl;
@useResult
$Res call({
 String id, String bookingId,@PhotoPhaseConverter() PhotoPhase phase,@PhotoAngleConverter() PhotoAngle angle, String storagePath
});




}
/// @nodoc
class _$JobPhotoCopyWithImpl<$Res>
    implements $JobPhotoCopyWith<$Res> {
  _$JobPhotoCopyWithImpl(this._self, this._then);

  final JobPhoto _self;
  final $Res Function(JobPhoto) _then;

/// Create a copy of JobPhoto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? bookingId = null,Object? phase = null,Object? angle = null,Object? storagePath = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,bookingId: null == bookingId ? _self.bookingId : bookingId // ignore: cast_nullable_to_non_nullable
as String,phase: null == phase ? _self.phase : phase // ignore: cast_nullable_to_non_nullable
as PhotoPhase,angle: null == angle ? _self.angle : angle // ignore: cast_nullable_to_non_nullable
as PhotoAngle,storagePath: null == storagePath ? _self.storagePath : storagePath // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [JobPhoto].
extension JobPhotoPatterns on JobPhoto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _JobPhoto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _JobPhoto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _JobPhoto value)  $default,){
final _that = this;
switch (_that) {
case _JobPhoto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _JobPhoto value)?  $default,){
final _that = this;
switch (_that) {
case _JobPhoto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String bookingId, @PhotoPhaseConverter()  PhotoPhase phase, @PhotoAngleConverter()  PhotoAngle angle,  String storagePath)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _JobPhoto() when $default != null:
return $default(_that.id,_that.bookingId,_that.phase,_that.angle,_that.storagePath);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String bookingId, @PhotoPhaseConverter()  PhotoPhase phase, @PhotoAngleConverter()  PhotoAngle angle,  String storagePath)  $default,) {final _that = this;
switch (_that) {
case _JobPhoto():
return $default(_that.id,_that.bookingId,_that.phase,_that.angle,_that.storagePath);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String bookingId, @PhotoPhaseConverter()  PhotoPhase phase, @PhotoAngleConverter()  PhotoAngle angle,  String storagePath)?  $default,) {final _that = this;
switch (_that) {
case _JobPhoto() when $default != null:
return $default(_that.id,_that.bookingId,_that.phase,_that.angle,_that.storagePath);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _JobPhoto implements JobPhoto {
  const _JobPhoto({required this.id, required this.bookingId, @PhotoPhaseConverter() required this.phase, @PhotoAngleConverter() required this.angle, required this.storagePath});
  factory _JobPhoto.fromJson(Map<String, dynamic> json) => _$JobPhotoFromJson(json);

@override final  String id;
@override final  String bookingId;
@override@PhotoPhaseConverter() final  PhotoPhase phase;
@override@PhotoAngleConverter() final  PhotoAngle angle;
@override final  String storagePath;

/// Create a copy of JobPhoto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$JobPhotoCopyWith<_JobPhoto> get copyWith => __$JobPhotoCopyWithImpl<_JobPhoto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$JobPhotoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _JobPhoto&&(identical(other.id, id) || other.id == id)&&(identical(other.bookingId, bookingId) || other.bookingId == bookingId)&&(identical(other.phase, phase) || other.phase == phase)&&(identical(other.angle, angle) || other.angle == angle)&&(identical(other.storagePath, storagePath) || other.storagePath == storagePath));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,bookingId,phase,angle,storagePath);

@override
String toString() {
  return 'JobPhoto(id: $id, bookingId: $bookingId, phase: $phase, angle: $angle, storagePath: $storagePath)';
}


}

/// @nodoc
abstract mixin class _$JobPhotoCopyWith<$Res> implements $JobPhotoCopyWith<$Res> {
  factory _$JobPhotoCopyWith(_JobPhoto value, $Res Function(_JobPhoto) _then) = __$JobPhotoCopyWithImpl;
@override @useResult
$Res call({
 String id, String bookingId,@PhotoPhaseConverter() PhotoPhase phase,@PhotoAngleConverter() PhotoAngle angle, String storagePath
});




}
/// @nodoc
class __$JobPhotoCopyWithImpl<$Res>
    implements _$JobPhotoCopyWith<$Res> {
  __$JobPhotoCopyWithImpl(this._self, this._then);

  final _JobPhoto _self;
  final $Res Function(_JobPhoto) _then;

/// Create a copy of JobPhoto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? bookingId = null,Object? phase = null,Object? angle = null,Object? storagePath = null,}) {
  return _then(_JobPhoto(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,bookingId: null == bookingId ? _self.bookingId : bookingId // ignore: cast_nullable_to_non_nullable
as String,phase: null == phase ? _self.phase : phase // ignore: cast_nullable_to_non_nullable
as PhotoPhase,angle: null == angle ? _self.angle : angle // ignore: cast_nullable_to_non_nullable
as PhotoAngle,storagePath: null == storagePath ? _self.storagePath : storagePath // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
