import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_ui/src/l10n/dcw_strings.dart';
import 'package:flutter/material.dart';

/// How a vehicle class is spelled and drawn for users.
///
/// Lives here rather than inside a widget because the customer's vehicle
/// picker and the washer's job card must agree: a class called "Two wheeler"
/// in one app and "Bike" in the other is two products.
extension DcwVehicleClassDisplay on VehicleClass {
  /// The spelling for [context]'s language.
  ///
  /// Takes a context rather than being a bare getter: a vehicle class has no
  /// name outside a locale, and a getter that returned English would be
  /// correct-looking everywhere it was called.
  String label(BuildContext context) {
    final strings = DcwStrings.of(context);
    return switch (this) {
      VehicleClass.hatchback => strings.vehicleHatchback,
      VehicleClass.sedan => strings.vehicleSedan,
      VehicleClass.suv => strings.vehicleSuv,
      VehicleClass.luxury => strings.vehicleLuxury,
      VehicleClass.bike => strings.vehicleBike,
    };
  }

  IconData get icon => switch (this) {
    VehicleClass.bike => Icons.two_wheeler_rounded,
    VehicleClass.suv => Icons.airport_shuttle_rounded,
    VehicleClass.luxury => Icons.directions_car_filled_rounded,
    _ => Icons.directions_car_rounded,
  };
}
