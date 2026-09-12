import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/src/converters/json_converters.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'vehicle.freezed.dart';
part 'vehicle.g.dart';

/// What gets washed. The class drives every price in the catalogue.
@freezed
abstract class Vehicle with _$Vehicle {
  const factory Vehicle({
    required String id,
    required String userId,
    required String make,
    required String model,
    required String registrationNo,
    @VehicleClassConverter() required VehicleClass vehicleClass,
    int? year,
    String? color,
    String? photoUrl,
    @Default(false) bool isDefault,
  }) = _Vehicle;

  const Vehicle._();

  factory Vehicle.fromJson(Map<String, dynamic> json) =>
      _$VehicleFromJson(json);

  /// "Honda City" or "Honda City (2021)".
  String get displayName =>
      year == null ? '$make $model' : '$make $model ($year)';

  /// Plate formatted the way it is written on the car: MH 12 AB 1234.
  String get formattedRegistration {
    final plate = registrationNo;
    if (plate.length < 9) return plate;
    return '${plate.substring(0, 2)} ${plate.substring(2, 4)} '
        '${plate.substring(4, plate.length - 4)} '
        '${plate.substring(plate.length - 4)}';
  }

  /// Plate with the series hidden, for logs.
  String get maskedRegistration => Validators.maskRegistration(registrationNo);
}
