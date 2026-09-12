import 'package:dcw_core/dcw_core.dart';
import 'package:flutter/material.dart';

/// How a vehicle class is spelled and drawn for users.
///
/// Lives here rather than inside a widget because the customer's vehicle
/// picker and the washer's job card must agree: a class called "Two wheeler"
/// in one app and "Bike" in the other is two products.
extension DcwVehicleClassDisplay on VehicleClass {
  String get label => switch (this) {
    VehicleClass.hatchback => 'Hatchback',
    VehicleClass.sedan => 'Sedan',
    VehicleClass.suv => 'SUV',
    VehicleClass.luxury => 'Luxury',
    VehicleClass.bike => 'Two wheeler',
  };

  IconData get icon => switch (this) {
    VehicleClass.bike => Icons.two_wheeler_rounded,
    VehicleClass.suv => Icons.airport_shuttle_rounded,
    VehicleClass.luxury => Icons.directions_car_filled_rounded,
    _ => Icons.directions_car_rounded,
  };
}
