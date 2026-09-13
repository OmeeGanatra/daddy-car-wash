import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/src/converters/json_converters.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'earnings.freezed.dart';
part 'earnings.g.dart';

/// What one job earned, and what was withheld from it.
///
/// Every deduction is a separate field rather than a single "fees" number.
/// A washer who cannot see that ₹5 was TCS and ₹1 was TDS assumes the
/// difference is the company taking more than it said, and the only way to
/// answer that is to have never hidden it.
@freezed
abstract class JobEarning with _$JobEarning {
  const factory JobEarning({
    required String id,
    required String bookingId,
    @SupplyModelConverter() required SupplyModel supplyModel,
    @PaiseConverter() required Paise grossPaise,
    @PaiseConverter() required Paise commissionPaise,
    @PaiseConverter() required Paise incentivePaise,
    @PaiseConverter() required Paise tcsPaise,
    @PaiseConverter() required Paise tds194oPaise,
    @PaiseConverter() required Paise gstOnCommissionPaise,
    @PaiseConverter() required Paise netPaise,
    required DateTime createdAt,
    String? payoutId,
    String? bookingCode,
  }) = _JobEarning;

  const JobEarning._();

  factory JobEarning.fromJson(Map<String, dynamic> json) =>
      _$JobEarningFromJson(json);

  /// Everything taken off the top, as one number for a summary line.
  Paise get deductions => Paise(
    commissionPaise.value +
        gstOnCommissionPaise.value +
        tcsPaise.value +
        tds194oPaise.value,
  );

  bool get isPaid => payoutId != null;

  /// Whether this washer has anything withheld at all.
  ///
  /// An employee sees no deductions section, because there is nothing in it
  /// and an empty breakdown reads as something hidden.
  bool get hasDeductions => deductions.value > 0;
}

/// One movement in a washer's running balance.
@freezed
abstract class LedgerEntry with _$LedgerEntry {
  const factory LedgerEntry({
    required String id,
    required String direction,
    @PaiseConverter() required Paise amountPaise,
    @PaiseConverter() required Paise balanceAfterPaise,
    required String reason,
    required DateTime createdAt,
    String? bookingId,
  }) = _LedgerEntry;

  const LedgerEntry._();

  factory LedgerEntry.fromJson(Map<String, dynamic> json) =>
      _$LedgerEntryFromJson(json);

  bool get isCredit => direction == 'credit';

  /// What the washer should understand this line to be.
  String get label => switch (reason) {
    'job_earning' => 'Job',
    'incentive' => 'Bonus',
    'commission' => 'Commission',
    'cash_collected' => 'Cash you collected',
    'tcs_withheld' => 'TCS withheld',
    'tds_withheld' => 'TDS withheld',
    'payout' => 'Paid to your bank',
    'penalty' => 'Penalty',
    _ => 'Adjustment',
  };
}

/// A payment made to a washer's bank.
@freezed
abstract class Payout with _$Payout {
  const factory Payout({
    required String id,
    required DateTime periodStart,
    required DateTime periodEnd,
    @PaiseConverter() required Paise amountPaise,
    required String status,
    required DateTime createdAt,
    String? utr,
    String? failureReason,
    DateTime? processedAt,
  }) = _Payout;

  const Payout._();

  factory Payout.fromJson(Map<String, dynamic> json) => _$PayoutFromJson(json);

  bool get hasLanded => status == 'processed';
  bool get hasFailed => status == 'failed';

  String get statusLabel => switch (status) {
    'pending' => 'Queued',
    'processing' => 'On its way',
    'processed' => 'Paid',
    'reversed' => 'Returned',
    'failed' => 'Failed',
    _ => status,
  };
}
