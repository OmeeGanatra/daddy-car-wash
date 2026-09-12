// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'quote.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$QuoteAddonLine {

 String get addonId; String get label;@PaiseConverter() Paise get amount;
/// Create a copy of QuoteAddonLine
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$QuoteAddonLineCopyWith<QuoteAddonLine> get copyWith => _$QuoteAddonLineCopyWithImpl<QuoteAddonLine>(this as QuoteAddonLine, _$identity);

  /// Serializes this QuoteAddonLine to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is QuoteAddonLine&&(identical(other.addonId, addonId) || other.addonId == addonId)&&(identical(other.label, label) || other.label == label)&&(identical(other.amount, amount) || other.amount == amount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,addonId,label,amount);

@override
String toString() {
  return 'QuoteAddonLine(addonId: $addonId, label: $label, amount: $amount)';
}


}

/// @nodoc
abstract mixin class $QuoteAddonLineCopyWith<$Res>  {
  factory $QuoteAddonLineCopyWith(QuoteAddonLine value, $Res Function(QuoteAddonLine) _then) = _$QuoteAddonLineCopyWithImpl;
@useResult
$Res call({
 String addonId, String label,@PaiseConverter() Paise amount
});




}
/// @nodoc
class _$QuoteAddonLineCopyWithImpl<$Res>
    implements $QuoteAddonLineCopyWith<$Res> {
  _$QuoteAddonLineCopyWithImpl(this._self, this._then);

  final QuoteAddonLine _self;
  final $Res Function(QuoteAddonLine) _then;

/// Create a copy of QuoteAddonLine
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? addonId = null,Object? label = null,Object? amount = null,}) {
  return _then(_self.copyWith(
addonId: null == addonId ? _self.addonId : addonId // ignore: cast_nullable_to_non_nullable
as String,label: null == label ? _self.label : label // ignore: cast_nullable_to_non_nullable
as String,amount: null == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as Paise,
  ));
}

}


/// Adds pattern-matching-related methods to [QuoteAddonLine].
extension QuoteAddonLinePatterns on QuoteAddonLine {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _QuoteAddonLine value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _QuoteAddonLine() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _QuoteAddonLine value)  $default,){
final _that = this;
switch (_that) {
case _QuoteAddonLine():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _QuoteAddonLine value)?  $default,){
final _that = this;
switch (_that) {
case _QuoteAddonLine() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String addonId,  String label, @PaiseConverter()  Paise amount)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _QuoteAddonLine() when $default != null:
return $default(_that.addonId,_that.label,_that.amount);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String addonId,  String label, @PaiseConverter()  Paise amount)  $default,) {final _that = this;
switch (_that) {
case _QuoteAddonLine():
return $default(_that.addonId,_that.label,_that.amount);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String addonId,  String label, @PaiseConverter()  Paise amount)?  $default,) {final _that = this;
switch (_that) {
case _QuoteAddonLine() when $default != null:
return $default(_that.addonId,_that.label,_that.amount);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _QuoteAddonLine implements QuoteAddonLine {
  const _QuoteAddonLine({required this.addonId, required this.label, @PaiseConverter() required this.amount});
  factory _QuoteAddonLine.fromJson(Map<String, dynamic> json) => _$QuoteAddonLineFromJson(json);

@override final  String addonId;
@override final  String label;
@override@PaiseConverter() final  Paise amount;

/// Create a copy of QuoteAddonLine
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$QuoteAddonLineCopyWith<_QuoteAddonLine> get copyWith => __$QuoteAddonLineCopyWithImpl<_QuoteAddonLine>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$QuoteAddonLineToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _QuoteAddonLine&&(identical(other.addonId, addonId) || other.addonId == addonId)&&(identical(other.label, label) || other.label == label)&&(identical(other.amount, amount) || other.amount == amount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,addonId,label,amount);

@override
String toString() {
  return 'QuoteAddonLine(addonId: $addonId, label: $label, amount: $amount)';
}


}

/// @nodoc
abstract mixin class _$QuoteAddonLineCopyWith<$Res> implements $QuoteAddonLineCopyWith<$Res> {
  factory _$QuoteAddonLineCopyWith(_QuoteAddonLine value, $Res Function(_QuoteAddonLine) _then) = __$QuoteAddonLineCopyWithImpl;
@override @useResult
$Res call({
 String addonId, String label,@PaiseConverter() Paise amount
});




}
/// @nodoc
class __$QuoteAddonLineCopyWithImpl<$Res>
    implements _$QuoteAddonLineCopyWith<$Res> {
  __$QuoteAddonLineCopyWithImpl(this._self, this._then);

  final _QuoteAddonLine _self;
  final $Res Function(_QuoteAddonLine) _then;

/// Create a copy of QuoteAddonLine
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? addonId = null,Object? label = null,Object? amount = null,}) {
  return _then(_QuoteAddonLine(
addonId: null == addonId ? _self.addonId : addonId // ignore: cast_nullable_to_non_nullable
as String,label: null == label ? _self.label : label // ignore: cast_nullable_to_non_nullable
as String,amount: null == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as Paise,
  ));
}


}


/// @nodoc
mixin _$Quote {

 String get serviceId; String get serviceName; int get durationMinutes; String get vehicleId; String get addressId; String get zoneId; String get zoneName;@PaiseConverter() Paise get basePricePaise;@PaiseConverter() Paise get addonsPricePaise;@PaiseConverter() Paise get travelFeePaise;@PaiseConverter() Paise get surgeUpliftPaise;@PaiseConverter() Paise get discountPaise;@PaiseConverter() Paise get subtotalPaise;@PaiseConverter() Paise get gstPaise;@PaiseConverter() Paise get roundOffPaise;@PaiseConverter() Paise get totalPaise; int get surgeMultiplierBps; int get gstRateBps; List<QuoteAddonLine> get addons; String? get couponCode; String? get couponId;/// Why a code was refused, if one was supplied and rejected. Present
/// alongside a zero discount rather than as an exception, so the funnel
/// can show the reason without losing the rest of the quote.
 String? get couponError; String? get vehicleLabel;
/// Create a copy of Quote
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$QuoteCopyWith<Quote> get copyWith => _$QuoteCopyWithImpl<Quote>(this as Quote, _$identity);

  /// Serializes this Quote to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Quote&&(identical(other.serviceId, serviceId) || other.serviceId == serviceId)&&(identical(other.serviceName, serviceName) || other.serviceName == serviceName)&&(identical(other.durationMinutes, durationMinutes) || other.durationMinutes == durationMinutes)&&(identical(other.vehicleId, vehicleId) || other.vehicleId == vehicleId)&&(identical(other.addressId, addressId) || other.addressId == addressId)&&(identical(other.zoneId, zoneId) || other.zoneId == zoneId)&&(identical(other.zoneName, zoneName) || other.zoneName == zoneName)&&(identical(other.basePricePaise, basePricePaise) || other.basePricePaise == basePricePaise)&&(identical(other.addonsPricePaise, addonsPricePaise) || other.addonsPricePaise == addonsPricePaise)&&(identical(other.travelFeePaise, travelFeePaise) || other.travelFeePaise == travelFeePaise)&&(identical(other.surgeUpliftPaise, surgeUpliftPaise) || other.surgeUpliftPaise == surgeUpliftPaise)&&(identical(other.discountPaise, discountPaise) || other.discountPaise == discountPaise)&&(identical(other.subtotalPaise, subtotalPaise) || other.subtotalPaise == subtotalPaise)&&(identical(other.gstPaise, gstPaise) || other.gstPaise == gstPaise)&&(identical(other.roundOffPaise, roundOffPaise) || other.roundOffPaise == roundOffPaise)&&(identical(other.totalPaise, totalPaise) || other.totalPaise == totalPaise)&&(identical(other.surgeMultiplierBps, surgeMultiplierBps) || other.surgeMultiplierBps == surgeMultiplierBps)&&(identical(other.gstRateBps, gstRateBps) || other.gstRateBps == gstRateBps)&&const DeepCollectionEquality().equals(other.addons, addons)&&(identical(other.couponCode, couponCode) || other.couponCode == couponCode)&&(identical(other.couponId, couponId) || other.couponId == couponId)&&(identical(other.couponError, couponError) || other.couponError == couponError)&&(identical(other.vehicleLabel, vehicleLabel) || other.vehicleLabel == vehicleLabel));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hashAll([runtimeType,serviceId,serviceName,durationMinutes,vehicleId,addressId,zoneId,zoneName,basePricePaise,addonsPricePaise,travelFeePaise,surgeUpliftPaise,discountPaise,subtotalPaise,gstPaise,roundOffPaise,totalPaise,surgeMultiplierBps,gstRateBps,const DeepCollectionEquality().hash(addons),couponCode,couponId,couponError,vehicleLabel]);

@override
String toString() {
  return 'Quote(serviceId: $serviceId, serviceName: $serviceName, durationMinutes: $durationMinutes, vehicleId: $vehicleId, addressId: $addressId, zoneId: $zoneId, zoneName: $zoneName, basePricePaise: $basePricePaise, addonsPricePaise: $addonsPricePaise, travelFeePaise: $travelFeePaise, surgeUpliftPaise: $surgeUpliftPaise, discountPaise: $discountPaise, subtotalPaise: $subtotalPaise, gstPaise: $gstPaise, roundOffPaise: $roundOffPaise, totalPaise: $totalPaise, surgeMultiplierBps: $surgeMultiplierBps, gstRateBps: $gstRateBps, addons: $addons, couponCode: $couponCode, couponId: $couponId, couponError: $couponError, vehicleLabel: $vehicleLabel)';
}


}

/// @nodoc
abstract mixin class $QuoteCopyWith<$Res>  {
  factory $QuoteCopyWith(Quote value, $Res Function(Quote) _then) = _$QuoteCopyWithImpl;
@useResult
$Res call({
 String serviceId, String serviceName, int durationMinutes, String vehicleId, String addressId, String zoneId, String zoneName,@PaiseConverter() Paise basePricePaise,@PaiseConverter() Paise addonsPricePaise,@PaiseConverter() Paise travelFeePaise,@PaiseConverter() Paise surgeUpliftPaise,@PaiseConverter() Paise discountPaise,@PaiseConverter() Paise subtotalPaise,@PaiseConverter() Paise gstPaise,@PaiseConverter() Paise roundOffPaise,@PaiseConverter() Paise totalPaise, int surgeMultiplierBps, int gstRateBps, List<QuoteAddonLine> addons, String? couponCode, String? couponId, String? couponError, String? vehicleLabel
});




}
/// @nodoc
class _$QuoteCopyWithImpl<$Res>
    implements $QuoteCopyWith<$Res> {
  _$QuoteCopyWithImpl(this._self, this._then);

  final Quote _self;
  final $Res Function(Quote) _then;

/// Create a copy of Quote
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? serviceId = null,Object? serviceName = null,Object? durationMinutes = null,Object? vehicleId = null,Object? addressId = null,Object? zoneId = null,Object? zoneName = null,Object? basePricePaise = null,Object? addonsPricePaise = null,Object? travelFeePaise = null,Object? surgeUpliftPaise = null,Object? discountPaise = null,Object? subtotalPaise = null,Object? gstPaise = null,Object? roundOffPaise = null,Object? totalPaise = null,Object? surgeMultiplierBps = null,Object? gstRateBps = null,Object? addons = null,Object? couponCode = freezed,Object? couponId = freezed,Object? couponError = freezed,Object? vehicleLabel = freezed,}) {
  return _then(_self.copyWith(
serviceId: null == serviceId ? _self.serviceId : serviceId // ignore: cast_nullable_to_non_nullable
as String,serviceName: null == serviceName ? _self.serviceName : serviceName // ignore: cast_nullable_to_non_nullable
as String,durationMinutes: null == durationMinutes ? _self.durationMinutes : durationMinutes // ignore: cast_nullable_to_non_nullable
as int,vehicleId: null == vehicleId ? _self.vehicleId : vehicleId // ignore: cast_nullable_to_non_nullable
as String,addressId: null == addressId ? _self.addressId : addressId // ignore: cast_nullable_to_non_nullable
as String,zoneId: null == zoneId ? _self.zoneId : zoneId // ignore: cast_nullable_to_non_nullable
as String,zoneName: null == zoneName ? _self.zoneName : zoneName // ignore: cast_nullable_to_non_nullable
as String,basePricePaise: null == basePricePaise ? _self.basePricePaise : basePricePaise // ignore: cast_nullable_to_non_nullable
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
as int,addons: null == addons ? _self.addons : addons // ignore: cast_nullable_to_non_nullable
as List<QuoteAddonLine>,couponCode: freezed == couponCode ? _self.couponCode : couponCode // ignore: cast_nullable_to_non_nullable
as String?,couponId: freezed == couponId ? _self.couponId : couponId // ignore: cast_nullable_to_non_nullable
as String?,couponError: freezed == couponError ? _self.couponError : couponError // ignore: cast_nullable_to_non_nullable
as String?,vehicleLabel: freezed == vehicleLabel ? _self.vehicleLabel : vehicleLabel // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [Quote].
extension QuotePatterns on Quote {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Quote value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Quote() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Quote value)  $default,){
final _that = this;
switch (_that) {
case _Quote():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Quote value)?  $default,){
final _that = this;
switch (_that) {
case _Quote() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String serviceId,  String serviceName,  int durationMinutes,  String vehicleId,  String addressId,  String zoneId,  String zoneName, @PaiseConverter()  Paise basePricePaise, @PaiseConverter()  Paise addonsPricePaise, @PaiseConverter()  Paise travelFeePaise, @PaiseConverter()  Paise surgeUpliftPaise, @PaiseConverter()  Paise discountPaise, @PaiseConverter()  Paise subtotalPaise, @PaiseConverter()  Paise gstPaise, @PaiseConverter()  Paise roundOffPaise, @PaiseConverter()  Paise totalPaise,  int surgeMultiplierBps,  int gstRateBps,  List<QuoteAddonLine> addons,  String? couponCode,  String? couponId,  String? couponError,  String? vehicleLabel)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Quote() when $default != null:
return $default(_that.serviceId,_that.serviceName,_that.durationMinutes,_that.vehicleId,_that.addressId,_that.zoneId,_that.zoneName,_that.basePricePaise,_that.addonsPricePaise,_that.travelFeePaise,_that.surgeUpliftPaise,_that.discountPaise,_that.subtotalPaise,_that.gstPaise,_that.roundOffPaise,_that.totalPaise,_that.surgeMultiplierBps,_that.gstRateBps,_that.addons,_that.couponCode,_that.couponId,_that.couponError,_that.vehicleLabel);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String serviceId,  String serviceName,  int durationMinutes,  String vehicleId,  String addressId,  String zoneId,  String zoneName, @PaiseConverter()  Paise basePricePaise, @PaiseConverter()  Paise addonsPricePaise, @PaiseConverter()  Paise travelFeePaise, @PaiseConverter()  Paise surgeUpliftPaise, @PaiseConverter()  Paise discountPaise, @PaiseConverter()  Paise subtotalPaise, @PaiseConverter()  Paise gstPaise, @PaiseConverter()  Paise roundOffPaise, @PaiseConverter()  Paise totalPaise,  int surgeMultiplierBps,  int gstRateBps,  List<QuoteAddonLine> addons,  String? couponCode,  String? couponId,  String? couponError,  String? vehicleLabel)  $default,) {final _that = this;
switch (_that) {
case _Quote():
return $default(_that.serviceId,_that.serviceName,_that.durationMinutes,_that.vehicleId,_that.addressId,_that.zoneId,_that.zoneName,_that.basePricePaise,_that.addonsPricePaise,_that.travelFeePaise,_that.surgeUpliftPaise,_that.discountPaise,_that.subtotalPaise,_that.gstPaise,_that.roundOffPaise,_that.totalPaise,_that.surgeMultiplierBps,_that.gstRateBps,_that.addons,_that.couponCode,_that.couponId,_that.couponError,_that.vehicleLabel);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String serviceId,  String serviceName,  int durationMinutes,  String vehicleId,  String addressId,  String zoneId,  String zoneName, @PaiseConverter()  Paise basePricePaise, @PaiseConverter()  Paise addonsPricePaise, @PaiseConverter()  Paise travelFeePaise, @PaiseConverter()  Paise surgeUpliftPaise, @PaiseConverter()  Paise discountPaise, @PaiseConverter()  Paise subtotalPaise, @PaiseConverter()  Paise gstPaise, @PaiseConverter()  Paise roundOffPaise, @PaiseConverter()  Paise totalPaise,  int surgeMultiplierBps,  int gstRateBps,  List<QuoteAddonLine> addons,  String? couponCode,  String? couponId,  String? couponError,  String? vehicleLabel)?  $default,) {final _that = this;
switch (_that) {
case _Quote() when $default != null:
return $default(_that.serviceId,_that.serviceName,_that.durationMinutes,_that.vehicleId,_that.addressId,_that.zoneId,_that.zoneName,_that.basePricePaise,_that.addonsPricePaise,_that.travelFeePaise,_that.surgeUpliftPaise,_that.discountPaise,_that.subtotalPaise,_that.gstPaise,_that.roundOffPaise,_that.totalPaise,_that.surgeMultiplierBps,_that.gstRateBps,_that.addons,_that.couponCode,_that.couponId,_that.couponError,_that.vehicleLabel);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Quote extends Quote {
  const _Quote({required this.serviceId, required this.serviceName, required this.durationMinutes, required this.vehicleId, required this.addressId, required this.zoneId, required this.zoneName, @PaiseConverter() required this.basePricePaise, @PaiseConverter() required this.addonsPricePaise, @PaiseConverter() required this.travelFeePaise, @PaiseConverter() required this.surgeUpliftPaise, @PaiseConverter() required this.discountPaise, @PaiseConverter() required this.subtotalPaise, @PaiseConverter() required this.gstPaise, @PaiseConverter() required this.roundOffPaise, @PaiseConverter() required this.totalPaise, required this.surgeMultiplierBps, required this.gstRateBps, final  List<QuoteAddonLine> addons = const <QuoteAddonLine>[], this.couponCode, this.couponId, this.couponError, this.vehicleLabel}): _addons = addons,super._();
  factory _Quote.fromJson(Map<String, dynamic> json) => _$QuoteFromJson(json);

@override final  String serviceId;
@override final  String serviceName;
@override final  int durationMinutes;
@override final  String vehicleId;
@override final  String addressId;
@override final  String zoneId;
@override final  String zoneName;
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
 final  List<QuoteAddonLine> _addons;
@override@JsonKey() List<QuoteAddonLine> get addons {
  if (_addons is EqualUnmodifiableListView) return _addons;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_addons);
}

@override final  String? couponCode;
@override final  String? couponId;
/// Why a code was refused, if one was supplied and rejected. Present
/// alongside a zero discount rather than as an exception, so the funnel
/// can show the reason without losing the rest of the quote.
@override final  String? couponError;
@override final  String? vehicleLabel;

/// Create a copy of Quote
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$QuoteCopyWith<_Quote> get copyWith => __$QuoteCopyWithImpl<_Quote>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$QuoteToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _Quote&&(identical(other.serviceId, serviceId) || other.serviceId == serviceId)&&(identical(other.serviceName, serviceName) || other.serviceName == serviceName)&&(identical(other.durationMinutes, durationMinutes) || other.durationMinutes == durationMinutes)&&(identical(other.vehicleId, vehicleId) || other.vehicleId == vehicleId)&&(identical(other.addressId, addressId) || other.addressId == addressId)&&(identical(other.zoneId, zoneId) || other.zoneId == zoneId)&&(identical(other.zoneName, zoneName) || other.zoneName == zoneName)&&(identical(other.basePricePaise, basePricePaise) || other.basePricePaise == basePricePaise)&&(identical(other.addonsPricePaise, addonsPricePaise) || other.addonsPricePaise == addonsPricePaise)&&(identical(other.travelFeePaise, travelFeePaise) || other.travelFeePaise == travelFeePaise)&&(identical(other.surgeUpliftPaise, surgeUpliftPaise) || other.surgeUpliftPaise == surgeUpliftPaise)&&(identical(other.discountPaise, discountPaise) || other.discountPaise == discountPaise)&&(identical(other.subtotalPaise, subtotalPaise) || other.subtotalPaise == subtotalPaise)&&(identical(other.gstPaise, gstPaise) || other.gstPaise == gstPaise)&&(identical(other.roundOffPaise, roundOffPaise) || other.roundOffPaise == roundOffPaise)&&(identical(other.totalPaise, totalPaise) || other.totalPaise == totalPaise)&&(identical(other.surgeMultiplierBps, surgeMultiplierBps) || other.surgeMultiplierBps == surgeMultiplierBps)&&(identical(other.gstRateBps, gstRateBps) || other.gstRateBps == gstRateBps)&&const DeepCollectionEquality().equals(other._addons, _addons)&&(identical(other.couponCode, couponCode) || other.couponCode == couponCode)&&(identical(other.couponId, couponId) || other.couponId == couponId)&&(identical(other.couponError, couponError) || other.couponError == couponError)&&(identical(other.vehicleLabel, vehicleLabel) || other.vehicleLabel == vehicleLabel));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hashAll([runtimeType,serviceId,serviceName,durationMinutes,vehicleId,addressId,zoneId,zoneName,basePricePaise,addonsPricePaise,travelFeePaise,surgeUpliftPaise,discountPaise,subtotalPaise,gstPaise,roundOffPaise,totalPaise,surgeMultiplierBps,gstRateBps,const DeepCollectionEquality().hash(_addons),couponCode,couponId,couponError,vehicleLabel]);

@override
String toString() {
  return 'Quote(serviceId: $serviceId, serviceName: $serviceName, durationMinutes: $durationMinutes, vehicleId: $vehicleId, addressId: $addressId, zoneId: $zoneId, zoneName: $zoneName, basePricePaise: $basePricePaise, addonsPricePaise: $addonsPricePaise, travelFeePaise: $travelFeePaise, surgeUpliftPaise: $surgeUpliftPaise, discountPaise: $discountPaise, subtotalPaise: $subtotalPaise, gstPaise: $gstPaise, roundOffPaise: $roundOffPaise, totalPaise: $totalPaise, surgeMultiplierBps: $surgeMultiplierBps, gstRateBps: $gstRateBps, addons: $addons, couponCode: $couponCode, couponId: $couponId, couponError: $couponError, vehicleLabel: $vehicleLabel)';
}


}

/// @nodoc
abstract mixin class _$QuoteCopyWith<$Res> implements $QuoteCopyWith<$Res> {
  factory _$QuoteCopyWith(_Quote value, $Res Function(_Quote) _then) = __$QuoteCopyWithImpl;
@override @useResult
$Res call({
 String serviceId, String serviceName, int durationMinutes, String vehicleId, String addressId, String zoneId, String zoneName,@PaiseConverter() Paise basePricePaise,@PaiseConverter() Paise addonsPricePaise,@PaiseConverter() Paise travelFeePaise,@PaiseConverter() Paise surgeUpliftPaise,@PaiseConverter() Paise discountPaise,@PaiseConverter() Paise subtotalPaise,@PaiseConverter() Paise gstPaise,@PaiseConverter() Paise roundOffPaise,@PaiseConverter() Paise totalPaise, int surgeMultiplierBps, int gstRateBps, List<QuoteAddonLine> addons, String? couponCode, String? couponId, String? couponError, String? vehicleLabel
});




}
/// @nodoc
class __$QuoteCopyWithImpl<$Res>
    implements _$QuoteCopyWith<$Res> {
  __$QuoteCopyWithImpl(this._self, this._then);

  final _Quote _self;
  final $Res Function(_Quote) _then;

/// Create a copy of Quote
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? serviceId = null,Object? serviceName = null,Object? durationMinutes = null,Object? vehicleId = null,Object? addressId = null,Object? zoneId = null,Object? zoneName = null,Object? basePricePaise = null,Object? addonsPricePaise = null,Object? travelFeePaise = null,Object? surgeUpliftPaise = null,Object? discountPaise = null,Object? subtotalPaise = null,Object? gstPaise = null,Object? roundOffPaise = null,Object? totalPaise = null,Object? surgeMultiplierBps = null,Object? gstRateBps = null,Object? addons = null,Object? couponCode = freezed,Object? couponId = freezed,Object? couponError = freezed,Object? vehicleLabel = freezed,}) {
  return _then(_Quote(
serviceId: null == serviceId ? _self.serviceId : serviceId // ignore: cast_nullable_to_non_nullable
as String,serviceName: null == serviceName ? _self.serviceName : serviceName // ignore: cast_nullable_to_non_nullable
as String,durationMinutes: null == durationMinutes ? _self.durationMinutes : durationMinutes // ignore: cast_nullable_to_non_nullable
as int,vehicleId: null == vehicleId ? _self.vehicleId : vehicleId // ignore: cast_nullable_to_non_nullable
as String,addressId: null == addressId ? _self.addressId : addressId // ignore: cast_nullable_to_non_nullable
as String,zoneId: null == zoneId ? _self.zoneId : zoneId // ignore: cast_nullable_to_non_nullable
as String,zoneName: null == zoneName ? _self.zoneName : zoneName // ignore: cast_nullable_to_non_nullable
as String,basePricePaise: null == basePricePaise ? _self.basePricePaise : basePricePaise // ignore: cast_nullable_to_non_nullable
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
as int,addons: null == addons ? _self._addons : addons // ignore: cast_nullable_to_non_nullable
as List<QuoteAddonLine>,couponCode: freezed == couponCode ? _self.couponCode : couponCode // ignore: cast_nullable_to_non_nullable
as String?,couponId: freezed == couponId ? _self.couponId : couponId // ignore: cast_nullable_to_non_nullable
as String?,couponError: freezed == couponError ? _self.couponError : couponError // ignore: cast_nullable_to_non_nullable
as String?,vehicleLabel: freezed == vehicleLabel ? _self.vehicleLabel : vehicleLabel // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
