// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'earnings.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_JobEarning _$JobEarningFromJson(Map<String, dynamic> json) => _JobEarning(
  id: json['id'] as String,
  bookingId: json['booking_id'] as String,
  supplyModel: const SupplyModelConverter().fromJson(
    json['supply_model'] as String,
  ),
  grossPaise: const PaiseConverter().fromJson(
    (json['gross_paise'] as num).toInt(),
  ),
  commissionPaise: const PaiseConverter().fromJson(
    (json['commission_paise'] as num).toInt(),
  ),
  incentivePaise: const PaiseConverter().fromJson(
    (json['incentive_paise'] as num).toInt(),
  ),
  tcsPaise: const PaiseConverter().fromJson((json['tcs_paise'] as num).toInt()),
  tds194oPaise: const PaiseConverter().fromJson(
    (json['tds194o_paise'] as num).toInt(),
  ),
  gstOnCommissionPaise: const PaiseConverter().fromJson(
    (json['gst_on_commission_paise'] as num).toInt(),
  ),
  netPaise: const PaiseConverter().fromJson((json['net_paise'] as num).toInt()),
  createdAt: DateTime.parse(json['created_at'] as String),
  payoutId: json['payout_id'] as String?,
  bookingCode: json['booking_code'] as String?,
);

Map<String, dynamic> _$JobEarningToJson(
  _JobEarning instance,
) => <String, dynamic>{
  'id': instance.id,
  'booking_id': instance.bookingId,
  'supply_model': const SupplyModelConverter().toJson(instance.supplyModel),
  'gross_paise': const PaiseConverter().toJson(instance.grossPaise),
  'commission_paise': const PaiseConverter().toJson(instance.commissionPaise),
  'incentive_paise': const PaiseConverter().toJson(instance.incentivePaise),
  'tcs_paise': const PaiseConverter().toJson(instance.tcsPaise),
  'tds194o_paise': const PaiseConverter().toJson(instance.tds194oPaise),
  'gst_on_commission_paise': const PaiseConverter().toJson(
    instance.gstOnCommissionPaise,
  ),
  'net_paise': const PaiseConverter().toJson(instance.netPaise),
  'created_at': instance.createdAt.toIso8601String(),
  'payout_id': ?instance.payoutId,
  'booking_code': ?instance.bookingCode,
};

_LedgerEntry _$LedgerEntryFromJson(Map<String, dynamic> json) => _LedgerEntry(
  id: json['id'] as String,
  direction: json['direction'] as String,
  amountPaise: const PaiseConverter().fromJson(
    (json['amount_paise'] as num).toInt(),
  ),
  balanceAfterPaise: const PaiseConverter().fromJson(
    (json['balance_after_paise'] as num).toInt(),
  ),
  reason: json['reason'] as String,
  createdAt: DateTime.parse(json['created_at'] as String),
  bookingId: json['booking_id'] as String?,
);

Map<String, dynamic> _$LedgerEntryToJson(_LedgerEntry instance) =>
    <String, dynamic>{
      'id': instance.id,
      'direction': instance.direction,
      'amount_paise': const PaiseConverter().toJson(instance.amountPaise),
      'balance_after_paise': const PaiseConverter().toJson(
        instance.balanceAfterPaise,
      ),
      'reason': instance.reason,
      'created_at': instance.createdAt.toIso8601String(),
      'booking_id': ?instance.bookingId,
    };

_Payout _$PayoutFromJson(Map<String, dynamic> json) => _Payout(
  id: json['id'] as String,
  periodStart: DateTime.parse(json['period_start'] as String),
  periodEnd: DateTime.parse(json['period_end'] as String),
  amountPaise: const PaiseConverter().fromJson(
    (json['amount_paise'] as num).toInt(),
  ),
  status: json['status'] as String,
  createdAt: DateTime.parse(json['created_at'] as String),
  utr: json['utr'] as String?,
  failureReason: json['failure_reason'] as String?,
  processedAt: json['processed_at'] == null
      ? null
      : DateTime.parse(json['processed_at'] as String),
);

Map<String, dynamic> _$PayoutToJson(_Payout instance) => <String, dynamic>{
  'id': instance.id,
  'period_start': instance.periodStart.toIso8601String(),
  'period_end': instance.periodEnd.toIso8601String(),
  'amount_paise': const PaiseConverter().toJson(instance.amountPaise),
  'status': instance.status,
  'created_at': instance.createdAt.toIso8601String(),
  'utr': ?instance.utr,
  'failure_reason': ?instance.failureReason,
  'processed_at': ?instance.processedAt?.toIso8601String(),
};
