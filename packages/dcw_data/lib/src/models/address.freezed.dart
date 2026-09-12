// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'address.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$Address {

 String get id; String get userId; String get line1; String get city; String get state; String get pincode;@LatLngConverter() LatLng get location; String? get label; String? get line2; String? get landmark;/// Free text from the customer, e.g. "basement level 2, pillar 14".
/// Shown to a washer only once they are assigned.
 String? get parkingNotes; String? get gateAccessNotes; bool get isDefault;
/// Create a copy of Address
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AddressCopyWith<Address> get copyWith => _$AddressCopyWithImpl<Address>(this as Address, _$identity);

  /// Serializes this Address to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Address&&(identical(other.id, id) || other.id == id)&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.line1, line1) || other.line1 == line1)&&(identical(other.city, city) || other.city == city)&&(identical(other.state, state) || other.state == state)&&(identical(other.pincode, pincode) || other.pincode == pincode)&&(identical(other.location, location) || other.location == location)&&(identical(other.label, label) || other.label == label)&&(identical(other.line2, line2) || other.line2 == line2)&&(identical(other.landmark, landmark) || other.landmark == landmark)&&(identical(other.parkingNotes, parkingNotes) || other.parkingNotes == parkingNotes)&&(identical(other.gateAccessNotes, gateAccessNotes) || other.gateAccessNotes == gateAccessNotes)&&(identical(other.isDefault, isDefault) || other.isDefault == isDefault));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,userId,line1,city,state,pincode,location,label,line2,landmark,parkingNotes,gateAccessNotes,isDefault);

@override
String toString() {
  return 'Address(id: $id, userId: $userId, line1: $line1, city: $city, state: $state, pincode: $pincode, location: $location, label: $label, line2: $line2, landmark: $landmark, parkingNotes: $parkingNotes, gateAccessNotes: $gateAccessNotes, isDefault: $isDefault)';
}


}

/// @nodoc
abstract mixin class $AddressCopyWith<$Res>  {
  factory $AddressCopyWith(Address value, $Res Function(Address) _then) = _$AddressCopyWithImpl;
@useResult
$Res call({
 String id, String userId, String line1, String city, String state, String pincode,@LatLngConverter() LatLng location, String? label, String? line2, String? landmark, String? parkingNotes, String? gateAccessNotes, bool isDefault
});




}
/// @nodoc
class _$AddressCopyWithImpl<$Res>
    implements $AddressCopyWith<$Res> {
  _$AddressCopyWithImpl(this._self, this._then);

  final Address _self;
  final $Res Function(Address) _then;

/// Create a copy of Address
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? userId = null,Object? line1 = null,Object? city = null,Object? state = null,Object? pincode = null,Object? location = null,Object? label = freezed,Object? line2 = freezed,Object? landmark = freezed,Object? parkingNotes = freezed,Object? gateAccessNotes = freezed,Object? isDefault = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,line1: null == line1 ? _self.line1 : line1 // ignore: cast_nullable_to_non_nullable
as String,city: null == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as String,state: null == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as String,pincode: null == pincode ? _self.pincode : pincode // ignore: cast_nullable_to_non_nullable
as String,location: null == location ? _self.location : location // ignore: cast_nullable_to_non_nullable
as LatLng,label: freezed == label ? _self.label : label // ignore: cast_nullable_to_non_nullable
as String?,line2: freezed == line2 ? _self.line2 : line2 // ignore: cast_nullable_to_non_nullable
as String?,landmark: freezed == landmark ? _self.landmark : landmark // ignore: cast_nullable_to_non_nullable
as String?,parkingNotes: freezed == parkingNotes ? _self.parkingNotes : parkingNotes // ignore: cast_nullable_to_non_nullable
as String?,gateAccessNotes: freezed == gateAccessNotes ? _self.gateAccessNotes : gateAccessNotes // ignore: cast_nullable_to_non_nullable
as String?,isDefault: null == isDefault ? _self.isDefault : isDefault // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [Address].
extension AddressPatterns on Address {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Address value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Address() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Address value)  $default,){
final _that = this;
switch (_that) {
case _Address():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Address value)?  $default,){
final _that = this;
switch (_that) {
case _Address() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String userId,  String line1,  String city,  String state,  String pincode, @LatLngConverter()  LatLng location,  String? label,  String? line2,  String? landmark,  String? parkingNotes,  String? gateAccessNotes,  bool isDefault)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Address() when $default != null:
return $default(_that.id,_that.userId,_that.line1,_that.city,_that.state,_that.pincode,_that.location,_that.label,_that.line2,_that.landmark,_that.parkingNotes,_that.gateAccessNotes,_that.isDefault);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String userId,  String line1,  String city,  String state,  String pincode, @LatLngConverter()  LatLng location,  String? label,  String? line2,  String? landmark,  String? parkingNotes,  String? gateAccessNotes,  bool isDefault)  $default,) {final _that = this;
switch (_that) {
case _Address():
return $default(_that.id,_that.userId,_that.line1,_that.city,_that.state,_that.pincode,_that.location,_that.label,_that.line2,_that.landmark,_that.parkingNotes,_that.gateAccessNotes,_that.isDefault);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String userId,  String line1,  String city,  String state,  String pincode, @LatLngConverter()  LatLng location,  String? label,  String? line2,  String? landmark,  String? parkingNotes,  String? gateAccessNotes,  bool isDefault)?  $default,) {final _that = this;
switch (_that) {
case _Address() when $default != null:
return $default(_that.id,_that.userId,_that.line1,_that.city,_that.state,_that.pincode,_that.location,_that.label,_that.line2,_that.landmark,_that.parkingNotes,_that.gateAccessNotes,_that.isDefault);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Address extends Address {
  const _Address({required this.id, required this.userId, required this.line1, required this.city, required this.state, required this.pincode, @LatLngConverter() required this.location, this.label, this.line2, this.landmark, this.parkingNotes, this.gateAccessNotes, this.isDefault = false}): super._();
  factory _Address.fromJson(Map<String, dynamic> json) => _$AddressFromJson(json);

@override final  String id;
@override final  String userId;
@override final  String line1;
@override final  String city;
@override final  String state;
@override final  String pincode;
@override@LatLngConverter() final  LatLng location;
@override final  String? label;
@override final  String? line2;
@override final  String? landmark;
/// Free text from the customer, e.g. "basement level 2, pillar 14".
/// Shown to a washer only once they are assigned.
@override final  String? parkingNotes;
@override final  String? gateAccessNotes;
@override@JsonKey() final  bool isDefault;

/// Create a copy of Address
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AddressCopyWith<_Address> get copyWith => __$AddressCopyWithImpl<_Address>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AddressToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _Address&&(identical(other.id, id) || other.id == id)&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.line1, line1) || other.line1 == line1)&&(identical(other.city, city) || other.city == city)&&(identical(other.state, state) || other.state == state)&&(identical(other.pincode, pincode) || other.pincode == pincode)&&(identical(other.location, location) || other.location == location)&&(identical(other.label, label) || other.label == label)&&(identical(other.line2, line2) || other.line2 == line2)&&(identical(other.landmark, landmark) || other.landmark == landmark)&&(identical(other.parkingNotes, parkingNotes) || other.parkingNotes == parkingNotes)&&(identical(other.gateAccessNotes, gateAccessNotes) || other.gateAccessNotes == gateAccessNotes)&&(identical(other.isDefault, isDefault) || other.isDefault == isDefault));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,userId,line1,city,state,pincode,location,label,line2,landmark,parkingNotes,gateAccessNotes,isDefault);

@override
String toString() {
  return 'Address(id: $id, userId: $userId, line1: $line1, city: $city, state: $state, pincode: $pincode, location: $location, label: $label, line2: $line2, landmark: $landmark, parkingNotes: $parkingNotes, gateAccessNotes: $gateAccessNotes, isDefault: $isDefault)';
}


}

/// @nodoc
abstract mixin class _$AddressCopyWith<$Res> implements $AddressCopyWith<$Res> {
  factory _$AddressCopyWith(_Address value, $Res Function(_Address) _then) = __$AddressCopyWithImpl;
@override @useResult
$Res call({
 String id, String userId, String line1, String city, String state, String pincode,@LatLngConverter() LatLng location, String? label, String? line2, String? landmark, String? parkingNotes, String? gateAccessNotes, bool isDefault
});




}
/// @nodoc
class __$AddressCopyWithImpl<$Res>
    implements _$AddressCopyWith<$Res> {
  __$AddressCopyWithImpl(this._self, this._then);

  final _Address _self;
  final $Res Function(_Address) _then;

/// Create a copy of Address
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? userId = null,Object? line1 = null,Object? city = null,Object? state = null,Object? pincode = null,Object? location = null,Object? label = freezed,Object? line2 = freezed,Object? landmark = freezed,Object? parkingNotes = freezed,Object? gateAccessNotes = freezed,Object? isDefault = null,}) {
  return _then(_Address(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,line1: null == line1 ? _self.line1 : line1 // ignore: cast_nullable_to_non_nullable
as String,city: null == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as String,state: null == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as String,pincode: null == pincode ? _self.pincode : pincode // ignore: cast_nullable_to_non_nullable
as String,location: null == location ? _self.location : location // ignore: cast_nullable_to_non_nullable
as LatLng,label: freezed == label ? _self.label : label // ignore: cast_nullable_to_non_nullable
as String?,line2: freezed == line2 ? _self.line2 : line2 // ignore: cast_nullable_to_non_nullable
as String?,landmark: freezed == landmark ? _self.landmark : landmark // ignore: cast_nullable_to_non_nullable
as String?,parkingNotes: freezed == parkingNotes ? _self.parkingNotes : parkingNotes // ignore: cast_nullable_to_non_nullable
as String?,gateAccessNotes: freezed == gateAccessNotes ? _self.gateAccessNotes : gateAccessNotes // ignore: cast_nullable_to_non_nullable
as String?,isDefault: null == isDefault ? _self.isDefault : isDefault // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
