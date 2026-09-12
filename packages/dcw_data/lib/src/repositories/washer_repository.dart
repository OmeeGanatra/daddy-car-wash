import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/src/models/washer_profile.dart';
import 'package:dcw_data/src/repositories/error_mapping.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Reads the signed-in washer's working profile.
///
/// There is no create or update here on purpose: status, KYC state and
/// capabilities are set by ops, and a washer promoting themselves to active
/// would defeat the point of vetting. The database enforces it too.
// A one-method interface today, deliberately. It is the repository boundary
// the washer app is written against, and it gains documents, shifts and
// availability in M4 — collapsing it to a function now only to expand it back
// later would churn every call site.
// ignore: one_member_abstracts
abstract interface class WasherRepository {
  Future<Result<WasherProfile?>> fetchMine();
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
}
