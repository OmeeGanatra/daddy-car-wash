import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/src/models/profile.dart';
import 'package:dcw_data/src/repositories/error_mapping.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Reads and writes the signed-in person's profile.
abstract interface class ProfileRepository {
  /// The caller's own profile, or null if they have not completed sign-up.
  Future<Result<Profile?>> fetchMine();

  /// Creates the profile row for a newly authenticated user.
  Future<Result<Profile>> create({
    required String firebaseUid,
    required String phone,
    required String fullName,
    required UserRole role,
    String? email,
    String? referredByCode,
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
    required String firebaseUid,
    required String phone,
    required String fullName,
    required UserRole role,
    String? email,
    String? referredByCode,
  }) => guard(() async {
    final row = await _client
        .from('profiles')
        .insert({
          'firebase_uid': firebaseUid,
          'phone': phone,
          'full_name': fullName,
          'role': role.wireName,
          'email': ?email,
        })
        .select()
        .single();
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
}
