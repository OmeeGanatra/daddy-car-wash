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

/// A support conversation.
@freezed
abstract class SupportTicket with _$SupportTicket {
  const factory SupportTicket({
    required String id,
    required String subject,
    required String status,
    required String priority,
    required String category,
    required DateTime createdAt,
    required DateTime updatedAt,
    String? bookingId,
    String? bookingCode,
    @Default(<TicketMessage>[]) List<TicketMessage> messages,
  }) = _SupportTicket;

  const SupportTicket._();

  factory SupportTicket.fromJson(Map<String, dynamic> json) =>
      _$SupportTicketFromJson(json);

  bool get isOpen => status == 'open' || status == 'pending';
  bool get isClosed => status == 'closed';

  String get statusLabel => switch (status) {
    'open' => 'Open',
    'pending' => 'We have replied',
    'resolved' => 'Resolved',
    'closed' => 'Closed',
    _ => status,
  };
}

/// One message in a ticket.
@freezed
abstract class TicketMessage with _$TicketMessage {
  const factory TicketMessage({
    required String id,
    required String senderId,
    required String body,
    required DateTime createdAt,
    String? senderName,
  }) = _TicketMessage;

  factory TicketMessage.fromJson(Map<String, dynamic> json) =>
      _$TicketMessageFromJson(json);
}

/// A GST invoice, as the database issued it.
///
/// Rendered, never recomputed. The number is gapless per series per financial
/// year (CGST Rule 46) and the split between CGST/SGST and IGST was decided
/// when the document was issued — a client that recalculated either would
/// eventually disagree with what was filed.
@freezed
abstract class Invoice with _$Invoice {
  const factory Invoice({
    required String id,
    required String bookingId,
    required String documentType,
    required String invoiceNumber,
    required String financialYear,
    required String supplierName,
    required String recipientName,
    required String placeOfSupply,
    required String hsnSac,
    @PaiseConverter() required Paise taxablePaise,
    @PaiseConverter() required Paise cgstPaise,
    @PaiseConverter() required Paise sgstPaise,
    @PaiseConverter() required Paise igstPaise,
    @PaiseConverter() required Paise roundOffPaise,
    @PaiseConverter() required Paise totalPaise,
    required bool reverseCharge,
    required DateTime issuedAt,
    String? supplierGstin,
    String? supplierAddress,
    String? recipientGstin,
    String? cancelledByInvoiceId,
  }) = _Invoice;

  const Invoice._();

  factory Invoice.fromJson(Map<String, dynamic> json) =>
      _$InvoiceFromJson(json);

  bool get isCreditNote => documentType == 'credit_note';
  bool get isCancelled => cancelledByInvoiceId != null;

  /// Whether this supply was taxed as inter-state.
  bool get isInterState => igstPaise.value > 0;

  String get title => isCreditNote ? 'Credit note' : 'Tax invoice';
}
