import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/src/auth/auth_service.dart';
import 'package:dcw_data/src/models/profile.dart';
import 'package:dcw_data/src/repositories/address_repository.dart';
import 'package:dcw_data/src/repositories/profile_repository.dart';
import 'package:dcw_data/src/repositories/vehicle_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
// Supabase exports its own AuthUser. Ours is the domain type and keeps the
// natural name, so theirs is hidden here rather than aliasing ours.
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthUser;

/// Build configuration. Overridden at app start; there is no sensible default.
final configProvider = Provider<DcwConfig>(
  (ref) => throw UnimplementedError(
    'configProvider must be overridden in ProviderScope at app start.',
  ),
);

/// The Supabase client.
///
/// Overridden in tests with a client pointed at a local instance, and in the
/// apps with the one initialised during bootstrap.
final supabaseClientProvider = Provider<SupabaseClient>(
  (ref) => throw UnimplementedError(
    'supabaseClientProvider must be overridden in ProviderScope at app start.',
  ),
);

/// The authentication boundary.
///
/// Overridden with [FakeAuthService] in tests and in builds running before the
/// Firebase console has been configured.
final authServiceProvider = Provider<AuthService>(
  (ref) => throw UnimplementedError(
    'authServiceProvider must be overridden in ProviderScope at app start.',
  ),
);

/// Emits on sign-in, sign-out and token refresh.
final authStateProvider = StreamProvider<AuthUser?>(
  (ref) => ref.watch(authServiceProvider).authStateChanges(),
);

/// Whether someone is signed in. Drives the router's redirect.
final isSignedInProvider = Provider<bool>(
  (ref) => ref.watch(authStateProvider).value != null,
);

// ---------------------------------------------------------------------------
// Repositories
// ---------------------------------------------------------------------------

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => SupabaseProfileRepository(ref.watch(supabaseClientProvider)),
);

final addressRepositoryProvider = Provider<AddressRepository>(
  (ref) => SupabaseAddressRepository(ref.watch(supabaseClientProvider)),
);

final vehicleRepositoryProvider = Provider<VehicleRepository>(
  (ref) => SupabaseVehicleRepository(ref.watch(supabaseClientProvider)),
);

// ---------------------------------------------------------------------------
// The signed-in person
// ---------------------------------------------------------------------------

/// The caller's profile, or null if they have authenticated but not yet
/// completed sign-up.
///
/// Depends on [authStateProvider] so that signing out clears it rather than
/// leaving a stale profile behind for the next user of the device.
final myProfileProvider = FutureProvider<Profile?>((ref) async {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return null;

  final result = await ref.watch(profileRepositoryProvider).fetchMine();
  return result.fold(
    (profile) => profile,
    (failure) => throw failure,
  );
});

/// Where a signed-in person should land.
///
/// Three states rather than two: authenticated-but-unregistered is a real
/// state, and routing it to the home screen would show an empty shell to
/// someone who has not told us their name yet.
enum SessionStage { signedOut, needsProfile, ready }

final sessionStageProvider = Provider<SessionStage>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return SessionStage.signedOut;

  final profile = ref.watch(myProfileProvider);
  return profile.maybeWhen(
    data: (p) => p != null && p.isComplete
        ? SessionStage.ready
        : SessionStage.needsProfile,
    // While the profile is loading we hold the previous answer rather than
    // flashing the user through a screen they do not belong on.
    orElse: () => SessionStage.needsProfile,
  );
});
