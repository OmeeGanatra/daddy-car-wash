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

_SupportTicket _$SupportTicketFromJson(Map<String, dynamic> json) =>
    _SupportTicket(
      id: json['id'] as String,
      subject: json['subject'] as String,
      status: json['status'] as String,
      priority: json['priority'] as String,
      category: json['category'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
      bookingId: json['booking_id'] as String?,
      bookingCode: json['booking_code'] as String?,
      messages:
          (json['messages'] as List<dynamic>?)
              ?.map((e) => TicketMessage.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <TicketMessage>[],
    );

Map<String, dynamic> _$SupportTicketToJson(_SupportTicket instance) =>
    <String, dynamic>{
      'id': instance.id,
      'subject': instance.subject,
      'status': instance.status,
      'priority': instance.priority,
      'category': instance.category,
      'created_at': instance.createdAt.toIso8601String(),
      'updated_at': instance.updatedAt.toIso8601String(),
      'booking_id': ?instance.bookingId,
      'booking_code': ?instance.bookingCode,
      'messages': instance.messages,
    };

_TicketMessage _$TicketMessageFromJson(Map<String, dynamic> json) =>
    _TicketMessage(
      id: json['id'] as String,
      senderId: json['sender_id'] as String,
      body: json['body'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      senderName: json['sender_name'] as String?,
    );

Map<String, dynamic> _$TicketMessageToJson(_TicketMessage instance) =>
    <String, dynamic>{
      'id': instance.id,
      'sender_id': instance.senderId,
      'body': instance.body,
      'created_at': instance.createdAt.toIso8601String(),
      'sender_name': ?instance.senderName,
    };

_Invoice _$InvoiceFromJson(Map<String, dynamic> json) => _Invoice(
  id: json['id'] as String,
  bookingId: json['booking_id'] as String,
  documentType: json['document_type'] as String,
  invoiceNumber: json['invoice_number'] as String,
  financialYear: json['financial_year'] as String,
  supplierName: json['supplier_name'] as String,
  recipientName: json['recipient_name'] as String,
  placeOfSupply: json['place_of_supply'] as String,
  hsnSac: json['hsn_sac'] as String,
  taxablePaise: const PaiseConverter().fromJson(
    (json['taxable_paise'] as num).toInt(),
  ),
  cgstPaise: const PaiseConverter().fromJson(
    (json['cgst_paise'] as num).toInt(),
  ),
  sgstPaise: const PaiseConverter().fromJson(
    (json['sgst_paise'] as num).toInt(),
  ),
  igstPaise: const PaiseConverter().fromJson(
    (json['igst_paise'] as num).toInt(),
  ),
  roundOffPaise: const PaiseConverter().fromJson(
    (json['round_off_paise'] as num).toInt(),
  ),
  totalPaise: const PaiseConverter().fromJson(
    (json['total_paise'] as num).toInt(),
  ),
  reverseCharge: json['reverse_charge'] as bool,
  issuedAt: DateTime.parse(json['issued_at'] as String),
  supplierGstin: json['supplier_gstin'] as String?,
  supplierAddress: json['supplier_address'] as String?,
  recipientGstin: json['recipient_gstin'] as String?,
  cancelledByInvoiceId: json['cancelled_by_invoice_id'] as String?,
);

Map<String, dynamic> _$InvoiceToJson(_Invoice instance) => <String, dynamic>{
  'id': instance.id,
  'booking_id': instance.bookingId,
  'document_type': instance.documentType,
  'invoice_number': instance.invoiceNumber,
  'financial_year': instance.financialYear,
  'supplier_name': instance.supplierName,
  'recipient_name': instance.recipientName,
  'place_of_supply': instance.placeOfSupply,
  'hsn_sac': instance.hsnSac,
  'taxable_paise': const PaiseConverter().toJson(instance.taxablePaise),
  'cgst_paise': const PaiseConverter().toJson(instance.cgstPaise),
  'sgst_paise': const PaiseConverter().toJson(instance.sgstPaise),
  'igst_paise': const PaiseConverter().toJson(instance.igstPaise),
  'round_off_paise': const PaiseConverter().toJson(instance.roundOffPaise),
  'total_paise': const PaiseConverter().toJson(instance.totalPaise),
  'reverse_charge': instance.reverseCharge,
  'issued_at': instance.issuedAt.toIso8601String(),
  'supplier_gstin': ?instance.supplierGstin,
  'supplier_address': ?instance.supplierAddress,
  'recipient_gstin': ?instance.recipientGstin,
  'cancelled_by_invoice_id': ?instance.cancelledByInvoiceId,
};
