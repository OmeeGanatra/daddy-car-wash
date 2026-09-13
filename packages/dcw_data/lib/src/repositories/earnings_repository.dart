import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/src/models/earnings.dart';
import 'package:dcw_data/src/repositories/error_mapping.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// What the washer has earned, and what has reached their bank.
abstract interface class EarningsRepository {
  /// Earnings per job, newest first.
  Future<Result<List<JobEarning>>> recent({int limit = 50});

  /// The running balance, newest first.
  Future<Result<List<LedgerEntry>>> ledger({int limit = 50});

  /// Payouts made to this washer.
  Future<Result<List<Payout>>> payouts({int limit = 20});
}

class SupabaseEarningsRepository implements EarningsRepository {
  const SupabaseEarningsRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<Result<List<JobEarning>>> recent({int limit = 50}) => guard(() async {
    final rows = await _client
        .from('washer_earnings')
        .select('*, bookings(booking_code)')
        .order('created_at', ascending: false)
        .limit(limit);

    return rows.map((row) {
      final booking = row['bookings'] as Map<String, dynamic>?;
      return JobEarning.fromJson({
        ...row,
        'booking_code': booking?['booking_code'],
      });
    }).toList();
  });

  @override
  Future<Result<List<LedgerEntry>>> ledger({int limit = 50}) => guard(() async {
    final rows = await _client
        .from('washer_ledger')
        .select()
        .order('created_at', ascending: false)
        .limit(limit);
    return rows.map(LedgerEntry.fromJson).toList();
  });

  @override
  Future<Result<List<Payout>>> payouts({int limit = 20}) => guard(() async {
    final rows = await _client
        .from('payouts')
        .select()
        .order('created_at', ascending: false)
        .limit(limit);
    return rows.map(Payout.fromJson).toList();
  });
}

/// An in-memory earnings book.
class FakeEarningsRepository implements EarningsRepository {
  FakeEarningsRepository({
    List<JobEarning>? earnings,
    List<LedgerEntry>? ledger,
    List<Payout>? payouts,
  }) : _earnings = [...?earnings],
       _ledger = [...?ledger],
       _payouts = [...?payouts];

  final List<JobEarning> _earnings;
  final List<LedgerEntry> _ledger;
  final List<Payout> _payouts;

  DcwFailure? nextFailure;
  DcwFailure? persistentFailure;

  void seedEarning(JobEarning earning) => _earnings.add(earning);
  void seedLedger(LedgerEntry entry) => _ledger.add(entry);
  void seedPayout(Payout payout) => _payouts.add(payout);

  DcwFailure? _take() {
    if (persistentFailure != null) return persistentFailure;
    final failure = nextFailure;
    nextFailure = null;
    return failure;
  }

  @override
  Future<Result<List<JobEarning>>> recent({int limit = 50}) async {
    final failure = _take();
    return failure != null
        ? Result.err(failure)
        : Result.ok(_earnings.take(limit).toList());
  }

  @override
  Future<Result<List<LedgerEntry>>> ledger({int limit = 50}) async {
    final failure = _take();
    return failure != null
        ? Result.err(failure)
        : Result.ok(_ledger.take(limit).toList());
  }

  @override
  Future<Result<List<Payout>>> payouts({int limit = 20}) async {
    final failure = _take();
    return failure != null
        ? Result.err(failure)
        : Result.ok(_payouts.take(limit).toList());
  }
}
