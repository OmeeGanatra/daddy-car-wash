import 'dart:async';
import 'package:customer/features/bookings/cancel_reason_label.dart';
import 'package:customer/src/l10n/app_strings.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Confirms a cancellation, showing exactly what will be refunded first.
///
/// The figure comes from the server before anything is cancelled. A
/// cancellation that surprises someone with a retained fee is a support
/// ticket and, eventually, a chargeback — so the number is on screen before
/// the destructive button is reachable.
class CancelSheet extends ConsumerStatefulWidget {
  const CancelSheet({required this.bookingId, super.key});

  final String bookingId;

  /// Opens the sheet. Resolves true when the booking was cancelled.
  static Future<bool> show(BuildContext context, String bookingId) async {
    final cancelled = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (context) => CancelSheet(bookingId: bookingId),
    );
    return cancelled ?? false;
  }

  @override
  ConsumerState<CancelSheet> createState() => _CancelSheetState();
}

class _CancelSheetState extends ConsumerState<CancelSheet> {
  CancellationQuote? _quote;
  bool _isLoading = true;
  bool _isCancelling = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final result = await ref
        .read(bookingRepositoryProvider)
        .quoteCancellation(widget.bookingId);
    if (!mounted) return;
    final s = AppStrings.of(context);
    setState(() {
      _isLoading = false;
      result.fold(
        (quote) => _quote = quote,
        (failure) => _error = failure.code.startsWith('network')
            ? s.commonOffline
            : s.cancelTooLate,
      );
    });
  }

  Future<void> _confirm() async {
    final s = AppStrings.of(context);
    setState(() {
      _isCancelling = true;
      _error = null;
    });

    final result = await ref
        .read(bookingRepositoryProvider)
        .cancel(widget.bookingId);
    if (!mounted) return;

    result.fold(
      (_) {
        ref
          ..invalidate(myBookingsProvider)
          ..invalidate(bookingByIdProvider(widget.bookingId));
        Navigator.of(context).pop(true);
      },
      (failure) => setState(() {
        _isCancelling = false;
        _error = failure.code.startsWith('network')
            ? s.commonOffline
            : s.cancelFailed;
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = context.colors;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(DcwSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(s.cancelTitle, style: context.text.headingMedium),
            const SizedBox(height: DcwSpacing.lg),

            if (_isLoading)
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DcwShimmer(height: 20, width: 240),
                  SizedBox(height: DcwSpacing.sm),
                  DcwShimmer(height: 20, width: 160),
                ],
              )
            else if (_quote != null) ...[
              Text(
                cancelReasonLabel(s, _quote!.reason),
                style: context.text.bodyMedium.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: DcwSpacing.lg),
              DcwPriceRow(
                label: s.cancelRefund,
                amount: _quote!.refund,
                style: _quote!.refundsNothing
                    ? DcwPriceRowStyle.subtle
                    : DcwPriceRowStyle.normal,
              ),
              if (!_quote!.isFullRefund)
                DcwPriceRow(
                  label: s.cancelFee,
                  amount: _quote!.fee,
                  style: DcwPriceRowStyle.subtle,
                ),
              if (_quote!.walletCredit.isPositive)
                DcwPriceRow(
                  label: s.cancelWalletCredit,
                  amount: _quote!.walletCredit,
                  style: DcwPriceRowStyle.discount,
                ),
            ],

            if (_error != null) ...[
              const SizedBox(height: DcwSpacing.md),
              Text(
                _error!,
                style: context.text.bodySmall.copyWith(color: colors.danger),
              ),
            ],

            const SizedBox(height: DcwSpacing.xxl),
            Row(
              children: [
                Expanded(
                  child: DcwButton(
                    label: s.cancelKeep,
                    onPressed: () => Navigator.of(context).pop(false),
                    variant: DcwButtonVariant.secondary,
                    isFullWidth: true,
                  ),
                ),
                const SizedBox(width: DcwSpacing.md),
                Expanded(
                  child: DcwButton(
                    // Destructive styling and second position: the safe
                    // choice should be the one a thumb reaches first.
                    label: s.cancelConfirm,
                    onPressed: _quote == null ? null : _confirm,
                    variant: DcwButtonVariant.destructive,
                    isFullWidth: true,
                    isLoading: _isCancelling,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
