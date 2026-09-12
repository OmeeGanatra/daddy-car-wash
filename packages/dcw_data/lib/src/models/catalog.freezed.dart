// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'catalog.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ServiceOffering {

 String get id; String get name; String get slug; int get durationMinutes;@PaiseConverter() Paise get basePrice; String? get description; String? get imageUrl; double? get waterLitresEstimate; int get sortOrder;
/// Create a copy of ServiceOffering
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ServiceOfferingCopyWith<ServiceOffering> get copyWith => _$ServiceOfferingCopyWithImpl<ServiceOffering>(this as ServiceOffering, _$identity);

  /// Serializes this ServiceOffering to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ServiceOffering&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.slug, slug) || other.slug == slug)&&(identical(other.durationMinutes, durationMinutes) || other.durationMinutes == durationMinutes)&&(identical(other.basePrice, basePrice) || other.basePrice == basePrice)&&(identical(other.description, description) || other.description == description)&&(identical(other.imageUrl, imageUrl) || other.imageUrl == imageUrl)&&(identical(other.waterLitresEstimate, waterLitresEstimate) || other.waterLitresEstimate == waterLitresEstimate)&&(identical(other.sortOrder, sortOrder) || other.sortOrder == sortOrder));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,slug,durationMinutes,basePrice,description,imageUrl,waterLitresEstimate,sortOrder);

@override
String toString() {
  return 'ServiceOffering(id: $id, name: $name, slug: $slug, durationMinutes: $durationMinutes, basePrice: $basePrice, description: $description, imageUrl: $imageUrl, waterLitresEstimate: $waterLitresEstimate, sortOrder: $sortOrder)';
}


}

/// @nodoc
abstract mixin class $ServiceOfferingCopyWith<$Res>  {
  factory $ServiceOfferingCopyWith(ServiceOffering value, $Res Function(ServiceOffering) _then) = _$ServiceOfferingCopyWithImpl;
@useResult
$Res call({
 String id, String name, String slug, int durationMinutes,@PaiseConverter() Paise basePrice, String? description, String? imageUrl, double? waterLitresEstimate, int sortOrder
});




}
/// @nodoc
class _$ServiceOfferingCopyWithImpl<$Res>
    implements $ServiceOfferingCopyWith<$Res> {
  _$ServiceOfferingCopyWithImpl(this._self, this._then);

  final ServiceOffering _self;
  final $Res Function(ServiceOffering) _then;

/// Create a copy of ServiceOffering
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? slug = null,Object? durationMinutes = null,Object? basePrice = null,Object? description = freezed,Object? imageUrl = freezed,Object? waterLitresEstimate = freezed,Object? sortOrder = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,slug: null == slug ? _self.slug : slug // ignore: cast_nullable_to_non_nullable
as String,durationMinutes: null == durationMinutes ? _self.durationMinutes : durationMinutes // ignore: cast_nullable_to_non_nullable
as int,basePrice: null == basePrice ? _self.basePrice : basePrice // ignore: cast_nullable_to_non_nullable
as Paise,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,imageUrl: freezed == imageUrl ? _self.imageUrl : imageUrl // ignore: cast_nullable_to_non_nullable
as String?,waterLitresEstimate: freezed == waterLitresEstimate ? _self.waterLitresEstimate : waterLitresEstimate // ignore: cast_nullable_to_non_nullable
as double?,sortOrder: null == sortOrder ? _self.sortOrder : sortOrder // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [ServiceOffering].
extension ServiceOfferingPatterns on ServiceOffering {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ServiceOffering value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ServiceOffering() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ServiceOffering value)  $default,){
final _that = this;
switch (_that) {
case _ServiceOffering():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ServiceOffering value)?  $default,){
final _that = this;
switch (_that) {
case _ServiceOffering() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  String slug,  int durationMinutes, @PaiseConverter()  Paise basePrice,  String? description,  String? imageUrl,  double? waterLitresEstimate,  int sortOrder)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ServiceOffering() when $default != null:
return $default(_that.id,_that.name,_that.slug,_that.durationMinutes,_that.basePrice,_that.description,_that.imageUrl,_that.waterLitresEstimate,_that.sortOrder);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  String slug,  int durationMinutes, @PaiseConverter()  Paise basePrice,  String? description,  String? imageUrl,  double? waterLitresEstimate,  int sortOrder)  $default,) {final _that = this;
switch (_that) {
case _ServiceOffering():
return $default(_that.id,_that.name,_that.slug,_that.durationMinutes,_that.basePrice,_that.description,_that.imageUrl,_that.waterLitresEstimate,_that.sortOrder);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  String slug,  int durationMinutes, @PaiseConverter()  Paise basePrice,  String? description,  String? imageUrl,  double? waterLitresEstimate,  int sortOrder)?  $default,) {final _that = this;
switch (_that) {
case _ServiceOffering() when $default != null:
return $default(_that.id,_that.name,_that.slug,_that.durationMinutes,_that.basePrice,_that.description,_that.imageUrl,_that.waterLitresEstimate,_that.sortOrder);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ServiceOffering extends ServiceOffering {
  const _ServiceOffering({required this.id, required this.name, required this.slug, required this.durationMinutes, @PaiseConverter() required this.basePrice, this.description, this.imageUrl, this.waterLitresEstimate, this.sortOrder = 0}): super._();
  factory _ServiceOffering.fromJson(Map<String, dynamic> json) => _$ServiceOfferingFromJson(json);

@override final  String id;
@override final  String name;
@override final  String slug;
@override final  int durationMinutes;
@override@PaiseConverter() final  Paise basePrice;
@override final  String? description;
@override final  String? imageUrl;
@override final  double? waterLitresEstimate;
@override@JsonKey() final  int sortOrder;

/// Create a copy of ServiceOffering
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ServiceOfferingCopyWith<_ServiceOffering> get copyWith => __$ServiceOfferingCopyWithImpl<_ServiceOffering>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ServiceOfferingToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ServiceOffering&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.slug, slug) || other.slug == slug)&&(identical(other.durationMinutes, durationMinutes) || other.durationMinutes == durationMinutes)&&(identical(other.basePrice, basePrice) || other.basePrice == basePrice)&&(identical(other.description, description) || other.description == description)&&(identical(other.imageUrl, imageUrl) || other.imageUrl == imageUrl)&&(identical(other.waterLitresEstimate, waterLitresEstimate) || other.waterLitresEstimate == waterLitresEstimate)&&(identical(other.sortOrder, sortOrder) || other.sortOrder == sortOrder));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,slug,durationMinutes,basePrice,description,imageUrl,waterLitresEstimate,sortOrder);

@override
String toString() {
  return 'ServiceOffering(id: $id, name: $name, slug: $slug, durationMinutes: $durationMinutes, basePrice: $basePrice, description: $description, imageUrl: $imageUrl, waterLitresEstimate: $waterLitresEstimate, sortOrder: $sortOrder)';
}


}

/// @nodoc
abstract mixin class _$ServiceOfferingCopyWith<$Res> implements $ServiceOfferingCopyWith<$Res> {
  factory _$ServiceOfferingCopyWith(_ServiceOffering value, $Res Function(_ServiceOffering) _then) = __$ServiceOfferingCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, String slug, int durationMinutes,@PaiseConverter() Paise basePrice, String? description, String? imageUrl, double? waterLitresEstimate, int sortOrder
});




}
/// @nodoc
class __$ServiceOfferingCopyWithImpl<$Res>
    implements _$ServiceOfferingCopyWith<$Res> {
  __$ServiceOfferingCopyWithImpl(this._self, this._then);

  final _ServiceOffering _self;
  final $Res Function(_ServiceOffering) _then;

/// Create a copy of ServiceOffering
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? slug = null,Object? durationMinutes = null,Object? basePrice = null,Object? description = freezed,Object? imageUrl = freezed,Object? waterLitresEstimate = freezed,Object? sortOrder = null,}) {
  return _then(_ServiceOffering(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,slug: null == slug ? _self.slug : slug // ignore: cast_nullable_to_non_nullable
as String,durationMinutes: null == durationMinutes ? _self.durationMinutes : durationMinutes // ignore: cast_nullable_to_non_nullable
as int,basePrice: null == basePrice ? _self.basePrice : basePrice // ignore: cast_nullable_to_non_nullable
as Paise,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,imageUrl: freezed == imageUrl ? _self.imageUrl : imageUrl // ignore: cast_nullable_to_non_nullable
as String?,waterLitresEstimate: freezed == waterLitresEstimate ? _self.waterLitresEstimate : waterLitresEstimate // ignore: cast_nullable_to_non_nullable
as double?,sortOrder: null == sortOrder ? _self.sortOrder : sortOrder // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}


/// @nodoc
mixin _$AddonOffering {

 String get id; String get name; String get slug;@PaiseConverter() Paise get price; String? get description; int get durationMinutes;
/// Create a copy of AddonOffering
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AddonOfferingCopyWith<AddonOffering> get copyWith => _$AddonOfferingCopyWithImpl<AddonOffering>(this as AddonOffering, _$identity);

  /// Serializes this AddonOffering to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AddonOffering&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.slug, slug) || other.slug == slug)&&(identical(other.price, price) || other.price == price)&&(identical(other.description, description) || other.description == description)&&(identical(other.durationMinutes, durationMinutes) || other.durationMinutes == durationMinutes));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,slug,price,description,durationMinutes);

@override
String toString() {
  return 'AddonOffering(id: $id, name: $name, slug: $slug, price: $price, description: $description, durationMinutes: $durationMinutes)';
}


}

/// @nodoc
abstract mixin class $AddonOfferingCopyWith<$Res>  {
  factory $AddonOfferingCopyWith(AddonOffering value, $Res Function(AddonOffering) _then) = _$AddonOfferingCopyWithImpl;
@useResult
$Res call({
 String id, String name, String slug,@PaiseConverter() Paise price, String? description, int durationMinutes
});




}
/// @nodoc
class _$AddonOfferingCopyWithImpl<$Res>
    implements $AddonOfferingCopyWith<$Res> {
  _$AddonOfferingCopyWithImpl(this._self, this._then);

  final AddonOffering _self;
  final $Res Function(AddonOffering) _then;

/// Create a copy of AddonOffering
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? slug = null,Object? price = null,Object? description = freezed,Object? durationMinutes = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,slug: null == slug ? _self.slug : slug // ignore: cast_nullable_to_non_nullable
as String,price: null == price ? _self.price : price // ignore: cast_nullable_to_non_nullable
as Paise,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,durationMinutes: null == durationMinutes ? _self.durationMinutes : durationMinutes // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [AddonOffering].
extension AddonOfferingPatterns on AddonOffering {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AddonOffering value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AddonOffering() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AddonOffering value)  $default,){
final _that = this;
switch (_that) {
case _AddonOffering():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AddonOffering value)?  $default,){
final _that = this;
switch (_that) {
case _AddonOffering() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  String slug, @PaiseConverter()  Paise price,  String? description,  int durationMinutes)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AddonOffering() when $default != null:
return $default(_that.id,_that.name,_that.slug,_that.price,_that.description,_that.durationMinutes);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  String slug, @PaiseConverter()  Paise price,  String? description,  int durationMinutes)  $default,) {final _that = this;
switch (_that) {
case _AddonOffering():
return $default(_that.id,_that.name,_that.slug,_that.price,_that.description,_that.durationMinutes);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  String slug, @PaiseConverter()  Paise price,  String? description,  int durationMinutes)?  $default,) {final _that = this;
switch (_that) {
case _AddonOffering() when $default != null:
return $default(_that.id,_that.name,_that.slug,_that.price,_that.description,_that.durationMinutes);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _AddonOffering extends AddonOffering {
  const _AddonOffering({required this.id, required this.name, required this.slug, @PaiseConverter() required this.price, this.description, this.durationMinutes = 0}): super._();
  factory _AddonOffering.fromJson(Map<String, dynamic> json) => _$AddonOfferingFromJson(json);

@override final  String id;
@override final  String name;
@override final  String slug;
@override@PaiseConverter() final  Paise price;
@override final  String? description;
@override@JsonKey() final  int durationMinutes;

/// Create a copy of AddonOffering
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AddonOfferingCopyWith<_AddonOffering> get copyWith => __$AddonOfferingCopyWithImpl<_AddonOffering>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AddonOfferingToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AddonOffering&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.slug, slug) || other.slug == slug)&&(identical(other.price, price) || other.price == price)&&(identical(other.description, description) || other.description == description)&&(identical(other.durationMinutes, durationMinutes) || other.durationMinutes == durationMinutes));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,slug,price,description,durationMinutes);

@override
String toString() {
  return 'AddonOffering(id: $id, name: $name, slug: $slug, price: $price, description: $description, durationMinutes: $durationMinutes)';
}


}

/// @nodoc
abstract mixin class _$AddonOfferingCopyWith<$Res> implements $AddonOfferingCopyWith<$Res> {
  factory _$AddonOfferingCopyWith(_AddonOffering value, $Res Function(_AddonOffering) _then) = __$AddonOfferingCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, String slug,@PaiseConverter() Paise price, String? description, int durationMinutes
});




}
/// @nodoc
class __$AddonOfferingCopyWithImpl<$Res>
    implements _$AddonOfferingCopyWith<$Res> {
  __$AddonOfferingCopyWithImpl(this._self, this._then);

  final _AddonOffering _self;
  final $Res Function(_AddonOffering) _then;

/// Create a copy of AddonOffering
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? slug = null,Object? price = null,Object? description = freezed,Object? durationMinutes = null,}) {
  return _then(_AddonOffering(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,slug: null == slug ? _self.slug : slug // ignore: cast_nullable_to_non_nullable
as String,price: null == price ? _self.price : price // ignore: cast_nullable_to_non_nullable
as Paise,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,durationMinutes: null == durationMinutes ? _self.durationMinutes : durationMinutes // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}


/// @nodoc
mixin _$BookingSlot {

 String get id; DateTime get slotDate; String get startTime; String get endTime; int get capacity; int get bookedCount;
/// Create a copy of BookingSlot
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BookingSlotCopyWith<BookingSlot> get copyWith => _$BookingSlotCopyWithImpl<BookingSlot>(this as BookingSlot, _$identity);

  /// Serializes this BookingSlot to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BookingSlot&&(identical(other.id, id) || other.id == id)&&(identical(other.slotDate, slotDate) || other.slotDate == slotDate)&&(identical(other.startTime, startTime) || other.startTime == startTime)&&(identical(other.endTime, endTime) || other.endTime == endTime)&&(identical(other.capacity, capacity) || other.capacity == capacity)&&(identical(other.bookedCount, bookedCount) || other.bookedCount == bookedCount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,slotDate,startTime,endTime,capacity,bookedCount);

@override
String toString() {
  return 'BookingSlot(id: $id, slotDate: $slotDate, startTime: $startTime, endTime: $endTime, capacity: $capacity, bookedCount: $bookedCount)';
}


}

/// @nodoc
abstract mixin class $BookingSlotCopyWith<$Res>  {
  factory $BookingSlotCopyWith(BookingSlot value, $Res Function(BookingSlot) _then) = _$BookingSlotCopyWithImpl;
@useResult
$Res call({
 String id, DateTime slotDate, String startTime, String endTime, int capacity, int bookedCount
});




}
/// @nodoc
class _$BookingSlotCopyWithImpl<$Res>
    implements $BookingSlotCopyWith<$Res> {
  _$BookingSlotCopyWithImpl(this._self, this._then);

  final BookingSlot _self;
  final $Res Function(BookingSlot) _then;

/// Create a copy of BookingSlot
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? slotDate = null,Object? startTime = null,Object? endTime = null,Object? capacity = null,Object? bookedCount = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,slotDate: null == slotDate ? _self.slotDate : slotDate // ignore: cast_nullable_to_non_nullable
as DateTime,startTime: null == startTime ? _self.startTime : startTime // ignore: cast_nullable_to_non_nullable
as String,endTime: null == endTime ? _self.endTime : endTime // ignore: cast_nullable_to_non_nullable
as String,capacity: null == capacity ? _self.capacity : capacity // ignore: cast_nullable_to_non_nullable
as int,bookedCount: null == bookedCount ? _self.bookedCount : bookedCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [BookingSlot].
extension BookingSlotPatterns on BookingSlot {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BookingSlot value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BookingSlot() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BookingSlot value)  $default,){
final _that = this;
switch (_that) {
case _BookingSlot():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BookingSlot value)?  $default,){
final _that = this;
switch (_that) {
case _BookingSlot() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  DateTime slotDate,  String startTime,  String endTime,  int capacity,  int bookedCount)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BookingSlot() when $default != null:
return $default(_that.id,_that.slotDate,_that.startTime,_that.endTime,_that.capacity,_that.bookedCount);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  DateTime slotDate,  String startTime,  String endTime,  int capacity,  int bookedCount)  $default,) {final _that = this;
switch (_that) {
case _BookingSlot():
return $default(_that.id,_that.slotDate,_that.startTime,_that.endTime,_that.capacity,_that.bookedCount);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  DateTime slotDate,  String startTime,  String endTime,  int capacity,  int bookedCount)?  $default,) {final _that = this;
switch (_that) {
case _BookingSlot() when $default != null:
return $default(_that.id,_that.slotDate,_that.startTime,_that.endTime,_that.capacity,_that.bookedCount);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _BookingSlot extends BookingSlot {
  const _BookingSlot({required this.id, required this.slotDate, required this.startTime, required this.endTime, required this.capacity, required this.bookedCount}): super._();
  factory _BookingSlot.fromJson(Map<String, dynamic> json) => _$BookingSlotFromJson(json);

@override final  String id;
@override final  DateTime slotDate;
@override final  String startTime;
@override final  String endTime;
@override final  int capacity;
@override final  int bookedCount;

/// Create a copy of BookingSlot
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BookingSlotCopyWith<_BookingSlot> get copyWith => __$BookingSlotCopyWithImpl<_BookingSlot>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$BookingSlotToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _BookingSlot&&(identical(other.id, id) || other.id == id)&&(identical(other.slotDate, slotDate) || other.slotDate == slotDate)&&(identical(other.startTime, startTime) || other.startTime == startTime)&&(identical(other.endTime, endTime) || other.endTime == endTime)&&(identical(other.capacity, capacity) || other.capacity == capacity)&&(identical(other.bookedCount, bookedCount) || other.bookedCount == bookedCount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,slotDate,startTime,endTime,capacity,bookedCount);

@override
String toString() {
  return 'BookingSlot(id: $id, slotDate: $slotDate, startTime: $startTime, endTime: $endTime, capacity: $capacity, bookedCount: $bookedCount)';
}


}

/// @nodoc
abstract mixin class _$BookingSlotCopyWith<$Res> implements $BookingSlotCopyWith<$Res> {
  factory _$BookingSlotCopyWith(_BookingSlot value, $Res Function(_BookingSlot) _then) = __$BookingSlotCopyWithImpl;
@override @useResult
$Res call({
 String id, DateTime slotDate, String startTime, String endTime, int capacity, int bookedCount
});




}
/// @nodoc
class __$BookingSlotCopyWithImpl<$Res>
    implements _$BookingSlotCopyWith<$Res> {
  __$BookingSlotCopyWithImpl(this._self, this._then);

  final _BookingSlot _self;
  final $Res Function(_BookingSlot) _then;

/// Create a copy of BookingSlot
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? slotDate = null,Object? startTime = null,Object? endTime = null,Object? capacity = null,Object? bookedCount = null,}) {
  return _then(_BookingSlot(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,slotDate: null == slotDate ? _self.slotDate : slotDate // ignore: cast_nullable_to_non_nullable
as DateTime,startTime: null == startTime ? _self.startTime : startTime // ignore: cast_nullable_to_non_nullable
as String,endTime: null == endTime ? _self.endTime : endTime // ignore: cast_nullable_to_non_nullable
as String,capacity: null == capacity ? _self.capacity : capacity // ignore: cast_nullable_to_non_nullable
as int,bookedCount: null == bookedCount ? _self.bookedCount : bookedCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
