import 'package:customer/src/l10n/app_strings.dart';
import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The GST invoice for a booking.
///
/// Rendered from the issued document, never recomputed. The number, the
/// financial year and the split between CGST/SGST and IGST were all decided
/// when the invoice was issued; a screen that recalculated any of them would
/// eventually show something different from what was filed.
class InvoiceScreen extends ConsumerWidget {
  const InvoiceScreen({required this.bookingId, super.key});

  final String bookingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final invoices = ref.watch(bookingInvoicesProvider(bookingId));

    return Scaffold(
      appBar: AppBar(title: Text(s.invoiceTitle)),
      body: DcwAsyncView(
        isLoading: invoices.isLoading && invoices.value == null,
        hasError: invoices.hasError && invoices.value == null,
        isEmpty: (invoices.value ?? const []).isEmpty && !invoices.isLoading,
        loading: (context) => const Padding(
          padding: EdgeInsets.all(DcwSpacing.lg),
          child: DcwShimmer(height: 200),
        ),
        error: (context) => DcwErrorState(
          title: s.invoiceLoadFailed,
          message: s.commonTryAgain,
          onRetry: () => ref.invalidate(bookingInvoicesProvider(bookingId)),
        ),
        empty: (context) => DcwEmptyState(
          title: s.invoiceNoneTitle,
          message: s.invoiceNoneBody,
          icon: Icons.receipt_long_outlined,
        ),
        loaded: (context) => ListView(
          padding: const EdgeInsets.all(DcwSpacing.lg),
          children: [
            for (final invoice in invoices.value!) ...[
              _InvoiceCard(invoice: invoice),
              const SizedBox(height: DcwSpacing.lg),
            ],
          ],
        ),
      ),
    );
  }
}

class _InvoiceCard extends StatelessWidget {
  const _InvoiceCard({required this.invoice});

  final Invoice invoice;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = context.colors;
    final issued = Ist.toIst(invoice.issuedAt);

    return Container(
      padding: const EdgeInsets.all(DcwSpacing.lg),
      decoration: BoxDecoration(
        color: colors.surfaceRaised,
        borderRadius: DcwRadius.allLg,
        border: Border.all(
          color: invoice.isCancelled ? colors.danger : colors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      invoice.isCreditNote
                          ? s.invoiceCreditNote
                          : s.invoiceTaxInvoice,
                      style: context.text.headingSmall,
                    ),
                    const SizedBox(height: DcwSpacing.xxs),
                    // Long-pressable, because the number is what an accountant
                    // asks for and typing it by hand from a phone screen is
                    // how a digit goes missing.
                    InkWell(
                      onLongPress: () async {
                        await Clipboard.setData(
                          ClipboardData(text: invoice.invoiceNumber),
                        );
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(s.invoiceNumberCopied),
                            ),
                          );
                        }
                      },
                      child: Text(
                        invoice.invoiceNumber,
                        style: context.text.mono,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '${issued.day}/${issued.month}/${issued.year}',
                style: context.text.bodySmall.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),

          if (invoice.isCancelled) ...[
            const SizedBox(height: DcwSpacing.sm),
            Text(
              s.invoiceCancelled,
              style: context.text.bodySmall.copyWith(color: colors.danger),
            ),
          ],

          const SizedBox(height: DcwSpacing.lg),
          _Field(label: s.invoiceFrom, value: invoice.supplierName),
          if (invoice.supplierGstin != null)
            _Field(
              label: s.invoiceGstin,
              value: invoice.supplierGstin!,
              mono: true,
            ),
          if (invoice.supplierAddress != null)
            _Field(label: s.commonAddress, value: invoice.supplierAddress!),
          _Field(label: s.invoiceTo, value: invoice.recipientName),
          if (invoice.recipientGstin != null)
            _Field(
              label: s.invoiceYourGstin,
              value: invoice.recipientGstin!,
              mono: true,
            ),
          _Field(label: s.invoicePlaceOfSupply, value: invoice.placeOfSupply),
          _Field(label: s.invoiceSac, value: invoice.hsnSac, mono: true),
          _Field(label: s.invoiceFinancialYear, value: invoice.financialYear),

          const SizedBox(height: DcwSpacing.lg),
          const Divider(height: 1),
          const SizedBox(height: DcwSpacing.md),

          DcwPriceRow(
            label: s.invoiceTaxableValue,
            amount: invoice.taxablePaise,
          ),
          // CGST and SGST for a supply inside the state, IGST for one across
          // a border. Never both, and never recomputed here — the split was
          // decided when the invoice was issued.
          if (invoice.isInterState)
            DcwPriceRow(label: s.invoiceIgst, amount: invoice.igstPaise)
          else ...[
            DcwPriceRow(label: s.invoiceCgst, amount: invoice.cgstPaise),
            DcwPriceRow(label: s.invoiceSgst, amount: invoice.sgstPaise),
          ],
          if (invoice.roundOffPaise.value != 0)
            DcwPriceRow(
              label: s.commonRoundOff,
              amount: invoice.roundOffPaise,
              showExactPaise: true,
            ),
          DcwPriceRow(
            label: s.commonTotal,
            amount: invoice.totalPaise,
            style: DcwPriceRowStyle.total,
          ),

          if (invoice.reverseCharge) ...[
            const SizedBox(height: DcwSpacing.md),
            Text(
              s.invoiceReverseCharge,
              style: context.text.bodySmall.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({required this.label, required this.value, this.mono = false});

  final String label;
  final String value;
  final bool mono;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: DcwSpacing.xs),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 120,
          child: Text(
            label,
            style: context.text.bodySmall.copyWith(
              color: context.colors.textSecondary,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: mono ? context.text.mono : context.text.bodyMedium,
          ),
        ),
      ],
    ),
  );
}
