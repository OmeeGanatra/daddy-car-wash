/// Data layer for Daddy Car Wash.
///
/// Owns the Supabase client, the auth boundary and every repository. Nothing
/// above this layer touches `Map<String, dynamic>`.
library;

export 'src/converters/json_converters.dart';
export 'src/models/address.dart';
export 'src/models/profile.dart';
export 'src/models/vehicle.dart';
