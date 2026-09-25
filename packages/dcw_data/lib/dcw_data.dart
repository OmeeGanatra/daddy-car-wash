/// Data layer for Daddy Car Wash.
///
/// Owns the Supabase client, the auth boundary and every repository. Nothing
/// above this layer touches `Map<String, dynamic>`.
library;

export 'src/auth/auth_controller.dart';
export 'src/auth/auth_service.dart';
export 'src/auth/dev_auth_service.dart';
export 'src/auth/firebase_auth_service.dart';
export 'src/client/backend.dart';
export 'src/client/firebase.dart';
export 'src/converters/json_converters.dart';
export 'src/location/location_source.dart';
export 'src/models/address.dart';
export 'src/models/booking.dart';
export 'src/models/catalog.dart';
export 'src/models/earnings.dart';
export 'src/models/profile.dart';
export 'src/models/quote.dart';
export 'src/models/vehicle.dart';
export 'src/models/washer_job.dart';
export 'src/models/washer_profile.dart';
export 'src/outbox/outbox.dart';
export 'src/providers/providers.dart';
export 'src/push/firebase_push_service.dart';
export 'src/push/notification_repository.dart';
export 'src/push/push_controller.dart';
export 'src/push/push_service.dart';
export 'src/repositories/address_repository.dart';
export 'src/repositories/booking_repository.dart';
export 'src/repositories/catalogue_language.dart';
export 'src/repositories/earnings_repository.dart';
export 'src/repositories/error_mapping.dart';
export 'src/repositories/fakes.dart';
export 'src/repositories/payment_repository.dart';
export 'src/repositories/profile_repository.dart';
export 'src/repositories/support_repository.dart';
export 'src/repositories/vehicle_repository.dart';
export 'src/repositories/washer_job_repository.dart';
export 'src/repositories/washer_repository.dart';
export 'src/tracking/tracking.dart';
