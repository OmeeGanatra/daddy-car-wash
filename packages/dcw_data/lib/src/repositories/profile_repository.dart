import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/src/models/profile.dart';
import 'package:dcw_data/src/repositories/error_mapping.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Reads and writes the signed-in person's profile.
abstract interface class ProfileRepository {
  /// The caller's own profile, or null if they have not completed sign-up.
  Future<Result<Profile?>> fetchMine();

  /// Creates the profile for the signed-in user, or returns the one they
  /// already have.
  ///
  /// There is no uid or phone parameter because the caller does not get to
  /// say: the server reads both from the verified token, so a modified client
  /// cannot sign up under someone else's number. [role] is customer or washer;
  /// the server refuses admin.
  Future<Result<Profile>> create({
    required String fullName,
    required UserRole role,
    String? email,
  });

  /// Updates the fields a user is permitted to change.
  ///
  /// Role, status and phone are deliberately absent: those are not
  /// client-writable, and the database enforces it with a column-level GRANT
  /// rather than trusting this signature.
  Future<Result<Profile>> updateMine({
    String? fullName,
    String? email,
    String? avatarUrl,
    String? locale,
  });

  /// Deletes the caller's account: upcoming bookings are cancelled, personal
  /// details, cars and addresses removed, and the API deletes the Firebase
  /// sign-in in the same call. Refused while a wash is under way. The caller
  /// signs out afterwards; there is nobody left to be signed in as.
  Future<Result<void>> deleteMine();
}

class SupabaseProfileRepository implements ProfileRepository {
  const SupabaseProfileRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<Result<Profile?>> fetchMine() => guard(() async {
    final rows = await _client.from('profiles').select().limit(1);
    if (rows.isEmpty) return null;
    return Profile.fromJson(rows.first);
  });

  @override
  Future<Result<Profile>> create({
    required String fullName,
    required UserRole role,
    String? email,
  }) => guard(() async {
    // An RPC rather than an insert: `authenticated` has no INSERT on
    // profiles, and should not — see 20260912120055_create_my_profile.sql.
    final row = await _client.rpc<Map<String, dynamic>>(
      'create_my_profile',
      params: {
        'p_full_name': fullName,
        'p_role': role.wireName,
        'p_email': ?email,
      },
    );
    return Profile.fromJson(row);
  });

  @override
  Future<Result<Profile>> updateMine({
    String? fullName,
    String? email,
    String? avatarUrl,
    String? locale,
  }) => guard(() async {
    final row = await _client
        .from('profiles')
        .update({
          'full_name': ?fullName,
          'email': ?email,
          'avatar_url': ?avatarUrl,
          'locale': ?locale,
        })
        .select()
        .single();
    return Profile.fromJson(row);
  });

  @override
  Future<Result<void>> deleteMine() => guard(() async {
    await _client.rpc<void>('delete_my_account');
  });
}
