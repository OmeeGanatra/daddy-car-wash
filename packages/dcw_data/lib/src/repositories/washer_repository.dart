import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/src/models/washer_profile.dart';
import 'package:dcw_data/src/repositories/error_mapping.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// What a washer travels to jobs on.
enum WasherVehicle {
  bike('bike'),
  scooter('scooter'),
  van('van');

  const WasherVehicle(this.wireName);
  final String wireName;
}

/// One of the areas we serve, as a washer chooses where to work.
@immutable
class ServiceArea {
  const ServiceArea({required this.id, required this.name});

  final String id;
  final String name;
}

/// The signed-in washer's working profile, and their application for one.
///
/// Status, KYC state and capabilities are still set by ops alone — a washer
/// promoting themselves to active would defeat the point of vetting, and the
/// database enforces it. What a washer can do is apply (D157).
abstract interface class WasherRepository {
  Future<Result<WasherProfile?>> fetchMine();

  /// The areas we serve, for the application form.
  Future<Result<List<ServiceArea>>> serviceAreas();

  /// Applies to work: recorded as applied, for ops to approve. Applying again
  /// returns the application already made.
  Future<Result<WasherProfile>> apply({
    required WasherVehicle vehicle,
    required List<String> areaIds,
  });
}

class SupabaseWasherRepository implements WasherRepository {
  const SupabaseWasherRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<Result<WasherProfile?>> fetchMine() => guard(() async {
    final rows = await _client.from('washer_profiles').select().limit(1);
    if (rows.isEmpty) return null;
    return WasherProfile.fromJson(rows.first);
  });

  @override
  Future<Result<List<ServiceArea>>> serviceAreas() => guard(() async {
    final rows = await _client
        .from('zones')
        .select('id, name')
        .eq('is_serviceable', true)
        .order('name');
    return [
      for (final row in rows)
        ServiceArea(id: row['id'] as String, name: row['name'] as String),
    ];
  });

  @override
  Future<Result<WasherProfile>> apply({
    required WasherVehicle vehicle,
    required List<String> areaIds,
  }) => guard(() async {
    final row = await _client.rpc<Map<String, dynamic>>(
      'apply_as_washer',
      params: {'p_vehicle_type': vehicle.wireName, 'p_zone_ids': areaIds},
    );
    return WasherProfile.fromJson(row);
  });
}

/// In-memory washer repository for tests and for running without a backend.
class FakeWasherRepository implements WasherRepository {
  FakeWasherRepository({this.profile});

  WasherProfile? profile;
  DcwFailure? nextFailure;
  DcwFailure? persistentFailure;

  @override
  Future<Result<WasherProfile?>> fetchMine() async {
    if (persistentFailure != null) return Result.err(persistentFailure!);
    final failure = nextFailure;
    nextFailure = null;
    if (failure != null) return Result.err(failure);
    return Result.ok(profile);
  }

  List<ServiceArea> areas = const [];

  /// The application [apply] records, for a test to supply.
  WasherProfile? applied;

  @override
  Future<Result<List<ServiceArea>>> serviceAreas() async => Result.ok(areas);

  @override
  Future<Result<WasherProfile>> apply({
    required WasherVehicle vehicle,
    required List<String> areaIds,
  }) async {
    final failure = nextFailure;
    nextFailure = null;
    if (failure != null) return Result.err(failure);
    profile ??= applied;
    if (profile == null) return const Result.err(NotFoundFailure('washer'));
    return Result.ok(profile!);
  }
}
