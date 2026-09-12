import 'package:dcw_core/dcw_core.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:meta/meta.dart';

/// Money crosses the wire as a plain integer count of paise.
///
/// The converter exists so a model field can be typed [Paise] rather than
/// [int], which makes it a compile-time error to pass a rupee figure where
/// paise are expected.
class PaiseConverter implements JsonConverter<Paise, int> {
  const PaiseConverter();

  @override
  Paise fromJson(int json) => Paise(json);

  @override
  int toJson(Paise object) => object.value;
}

/// Nullable money.
class NullablePaiseConverter implements JsonConverter<Paise?, int?> {
  const NullablePaiseConverter();

  @override
  Paise? fromJson(int? json) => json == null ? null : Paise(json);

  @override
  int? toJson(Paise? object) => object?.value;
}

/// Base for enums that carry an explicit database spelling.
///
/// Parsing throws on an unknown value rather than defaulting, matching the
/// enums themselves: a value we do not recognise means this client is older
/// than the schema, and guessing would silently mis-render real data.
abstract class _WireEnumConverter<T> implements JsonConverter<T, String> {
  const _WireEnumConverter();

  T parse(String wire);
  String wireOf(T value);

  @override
  T fromJson(String json) => parse(json);

  @override
  String toJson(T object) => wireOf(object);
}

class UserRoleConverter extends _WireEnumConverter<UserRole> {
  const UserRoleConverter();
  @override
  UserRole parse(String wire) => UserRole.fromWire(wire);
  @override
  String wireOf(UserRole value) => value.wireName;
}

class VehicleClassConverter extends _WireEnumConverter<VehicleClass> {
  const VehicleClassConverter();
  @override
  VehicleClass parse(String wire) => VehicleClass.fromWire(wire);
  @override
  String wireOf(VehicleClass value) => value.wireName;
}

class BookingStatusConverter extends _WireEnumConverter<BookingStatus> {
  const BookingStatusConverter();
  @override
  BookingStatus parse(String wire) => BookingStatus.fromWire(wire);
  @override
  String wireOf(BookingStatus value) => value.wireName;
}

class PaymentModeConverter extends _WireEnumConverter<PaymentMode> {
  const PaymentModeConverter();
  @override
  PaymentMode parse(String wire) => PaymentMode.fromWire(wire);
  @override
  String wireOf(PaymentMode value) => value.wireName;
}

class PaymentStatusConverter extends _WireEnumConverter<PaymentStatus> {
  const PaymentStatusConverter();
  @override
  PaymentStatus parse(String wire) => PaymentStatus.fromWire(wire);
  @override
  String wireOf(PaymentStatus value) => value.wireName;
}

/// PostGIS `geography(Point)` arrives as GeoJSON when selected through
/// PostgREST with an ST_AsGeoJSON projection.
@immutable
class LatLng {
  const LatLng({required this.latitude, required this.longitude});

  /// Parses GeoJSON, which orders coordinates longitude-first — the opposite
  /// of how every mapping API in the app names them. Getting this backwards
  /// puts Mumbai addresses in the Arabian Sea, so it is handled once, here.
  factory LatLng.fromGeoJson(Map<String, dynamic> json) {
    final coordinates = (json['coordinates'] as List<dynamic>).cast<num>();
    return LatLng(
      longitude: coordinates[0].toDouble(),
      latitude: coordinates[1].toDouble(),
    );
  }

  final double latitude;
  final double longitude;

  Map<String, dynamic> toGeoJson() => {
    'type': 'Point',
    'coordinates': [longitude, latitude],
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LatLng &&
          other.latitude == latitude &&
          other.longitude == longitude);

  @override
  int get hashCode => Object.hash(latitude, longitude);

  @override
  String toString() =>
      'LatLng(${latitude.toStringAsFixed(6)}, ${longitude.toStringAsFixed(6)})';
}

class LatLngConverter implements JsonConverter<LatLng, Map<String, dynamic>> {
  const LatLngConverter();

  @override
  LatLng fromJson(Map<String, dynamic> json) => LatLng.fromGeoJson(json);

  @override
  Map<String, dynamic> toJson(LatLng object) => object.toGeoJson();
}

/// The washer's view redacts the address to null before assignment, so the
/// point is genuinely absent rather than merely unset.
class NullableLatLngConverter
    implements JsonConverter<LatLng?, Map<String, dynamic>?> {
  const NullableLatLngConverter();

  @override
  LatLng? fromJson(Map<String, dynamic>? json) =>
      json == null ? null : LatLng.fromGeoJson(json);

  @override
  Map<String, dynamic>? toJson(LatLng? object) => object?.toGeoJson();
}

class PhotoPhaseConverter extends _WireEnumConverter<PhotoPhase> {
  const PhotoPhaseConverter();
  @override
  PhotoPhase parse(String wire) => PhotoPhase.fromWire(wire);
  @override
  String wireOf(PhotoPhase value) => value.wireName;
}

class PhotoAngleConverter extends _WireEnumConverter<PhotoAngle> {
  const PhotoAngleConverter();
  @override
  PhotoAngle parse(String wire) => PhotoAngle.fromWire(wire);
  @override
  String wireOf(PhotoAngle value) => value.wireName;
}

class WasherStatusConverter extends _WireEnumConverter<WasherStatus> {
  const WasherStatusConverter();
  @override
  WasherStatus parse(String wire) => WasherStatus.fromWire(wire);
  @override
  String wireOf(WasherStatus value) => value.wireName;
}

class SupplyModelConverter extends _WireEnumConverter<SupplyModel> {
  const SupplyModelConverter();
  @override
  SupplyModel parse(String wire) => SupplyModel.fromWire(wire);
  @override
  String wireOf(SupplyModel value) => value.wireName;
}

class KycStatusConverter extends _WireEnumConverter<KycStatus> {
  const KycStatusConverter();
  @override
  KycStatus parse(String wire) => KycStatus.fromWire(wire);
  @override
  String wireOf(KycStatus value) => value.wireName;
}
