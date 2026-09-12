import 'package:customer/features/booking/booking_controller.dart';
import 'package:customer/router/routes.dart';
import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Step 5. Every line of the price, then pay.
///
/// The breakdown is rendered from the server's quote, line for line. Nothing
/// here is computed on the device, so the figure a customer reads is by
/// construction the figure they are charged.
class ReviewStep extends ConsumerStatefulWidget {
  const ReviewStep({super.key});

  @override
  ConsumerState<ReviewStep> createState() => _ReviewStepState();
}

class _ReviewStepState extends ConsumerState<ReviewStep> {
  final _coupon = TextEditingController();
  bool _isConfirming = false;
  String? _confirmError;

  @override
  void initState() {
    super.initState();
    _coupon.text = ref.read(bookingControllerProvider).couponCode ?? '';
  }

  @override
  void dispose() {
    _coupon.dispose();
    super.dispose();
  }

  Future<void> _confirm(Quote quote) async {
    final draft = ref.read(bookingControllerProvider);
    setState(() {
      _isConfirming = true;
      _confirmError = null;
    });

    final result = await ref
        .read(bookingRepositoryProvider)
        .create(
          serviceId: draft.service!.id,
          vehicleId: draft.vehicle!.id,
          addressId: draft.address!.id,
          addonIds: draft.addonIds.toList(),
          slotId: draft.slot!.id,
          paymentMode: draft.paymentMode,
          couponCode: draft.couponCode,
          customerNotes: draft.notes,
        );

    if (!mounted) return;
    setState(() => _isConfirming = false);

    result.fold(
      (booking) {
        ref.read(bookingControllerProvider.notifier).reset();
        ref.invalidate(myBookingsProvider);
        context.go('${Routes.bookings}/${booking.bookingId}');
      },
      (failure) => setState(
        () => _confirmError = switch (failure) {
          ConflictFailure(code: 'conflict.slot_full') =>
            'That time was just taken. Please pick another.',
          ConflictFailure() =>
            'That time is no longer available. Please pick another.',
          final f when f.code.startsWith('network') =>
            'No connection. Check your network and try again.',
          _ => 'Could not confirm your booking. Please try again.',
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final draft = ref.watch(bookingControllerProvider);
    final quote = ref.watch(currentQuoteProvider);

    return DcwAsyncView(
      isLoading: quote.isLoading,
      hasError: quote.hasError,
      isEmpty: false,
      loading: (context) => const Padding(
        padding: EdgeInsets.all(DcwSpacing.lg),
        child: Column(
          children: [
            DcwShimmer(height: 24),
            SizedBox(height: DcwSpacing.md),
            DcwShimmer(height: 24),
            SizedBox(height: DcwSpacing.md),
            DcwShimmer(height: 24),
            SizedBox(height: DcwSpacing.xxl),
            DcwShimmer(height: 56),
          ],
        ),
      ),
      error: (context) => DcwErrorState(
        title: 'Could not price your booking',
        message: 'Check your connection and try again.',
        onRetry: () => ref.invalidate(currentQuoteProvider),
      ),
      empty: (context) => const SizedBox.shrink(),
      loaded: (context) {
        final q = quote.value;
        if (q == null) {
          return const DcwEmptyState(
            title: 'Something is missing',
            message: 'Go back and complete the earlier steps.',
          );
        }

        return Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(DcwSpacing.lg),
                children: [
                  _Summary(draft: draft, quote: q),
                  const SizedBox(height: DcwSpacing.xl),

                  // ---- the breakdown, line for line --------------------
                  Text('Price', style: context.text.headingSmall),
                  const SizedBox(height: DcwSpacing.sm),
                  DcwPriceRow(
                    label:
                        '${q.serviceName} '
                        '(${_className(draft.vehicle!.vehicleClass)})',
                    amount: q.basePricePaise,
                  ),
                  for (final addon in q.addons)
                    DcwPriceRow(
                      label: '+ ${addon.label}',
                      amount: addon.amount,
                    ),
                  if (q.hasTravelFee)
                    DcwPriceRow(
                      label: 'Travel fee',
                      amount: q.travelFeePaise,
                      caption: q.zoneName,
                    ),
                  if (q.isSurging)
                    DcwPriceRow(
                      label: 'Surge',
                      amount: q.surgeUpliftPaise,
                      caption: '${q.surgeLabel} peak',
                      style: DcwPriceRowStyle.subtle,
                    ),
                  if (q.hasDiscount)
                    DcwPriceRow(
                      label: 'Coupon ${q.couponCode}',
                      amount: q.discountPaise,
                      style: DcwPriceRowStyle.discount,
                    ),
                  const SizedBox(height: DcwSpacing.sm),
                  Divider(color: colors.border),
                  DcwPriceRow(
                    label: 'Subtotal',
                    amount: q.subtotalPaise,
                    style: DcwPriceRowStyle.subtle,
                  ),
                  DcwPriceRow(
                    label: 'GST @${q.gstLabel}',
                    amount: q.gstPaise,
                    style: DcwPriceRowStyle.subtle,
                    showExactPaise: true,
                  ),
                  if (q.hasRoundOff)
                    DcwPriceRow(
                      label: 'Round off',
                      amount: q.roundOffPaise,
                      style: DcwPriceRowStyle.subtle,
                      showExactPaise: true,
                    ),
                  DcwPriceRow(
                    label: 'Total',
                    amount: q.totalPaise,
                    style: DcwPriceRowStyle.total,
                  ),

                  const SizedBox(height: DcwSpacing.xl),
                  _CouponField(
                    controller: _coupon,
                    error: q.couponError,
                    isApplied: q.hasDiscount,
                  ),

                  const SizedBox(height: DcwSpacing.xl),
                  Text(
                    'How would you like to pay?',
                    style: context.text.headingSmall,
                  ),
                  const SizedBox(height: DcwSpacing.md),
                  _PaymentToggle(selected: draft.paymentMode),

                  const SizedBox(height: DcwSpacing.xl),
                  Text(
                    'By confirming you agree to our Terms of Service and '
                    'Privacy Policy. Free cancellation until 2 hours before '
                    'your slot.',
                    style: context.text.labelSmall.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  if (_confirmError != null) ...[
                    const SizedBox(height: DcwSpacing.md),
                    Text(
                      _confirmError!,
                      style: context.text.bodySmall.copyWith(
                        color: colors.danger,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(DcwSpacing.lg),
                child: DcwButton(
                  // The total is on the button, so nobody confirms without
                  // having seen what they are agreeing to pay.
                  label: draft.paymentMode == PaymentMode.cod
                      ? 'Confirm · pay ${DcwMoney.format(q.totalPaise)} in cash'
                      : 'Pay ${DcwMoney.format(q.totalPaise)}',
                  onPressed: () => _confirm(q),
                  size: DcwButtonSize.lg,
                  isFullWidth: true,
                  isLoading: _isConfirming,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  String _className(VehicleClass c) => switch (c) {
    VehicleClass.hatchback => 'Hatchback',
    VehicleClass.sedan => 'Sedan',
    VehicleClass.suv => 'SUV',
    VehicleClass.luxury => 'Luxury',
    VehicleClass.bike => 'Two wheeler',
  };
}

class _Summary extends StatelessWidget {
  const _Summary({required this.draft, required this.quote});

  final BookingDraft draft;
  final Quote quote;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(DcwSpacing.lg),
      decoration: BoxDecoration(
        color: colors.surfaceSunken,
        borderRadius: DcwRadius.allLg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SummaryRow(
            icon: Icons.directions_car_rounded,
            text: draft.vehicle!.displayName,
            detail: draft.vehicle!.formattedRegistration,
          ),
          const SizedBox(height: DcwSpacing.md),
          _SummaryRow(
            icon: Icons.location_on_rounded,
            text: draft.address!.label ?? 'Address',
            detail: draft.address!.singleLine,
          ),
          const SizedBox(height: DcwSpacing.md),
          _SummaryRow(
            icon: Icons.schedule_rounded,
            text: draft.slot!.label,
            detail: '${quote.durationMinutes} minutes',
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.icon,
    required this.text,
    required this.detail,
  });

  final IconData icon;
  final String text;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: DcwSize.iconMd, color: colors.textSecondary),
        const SizedBox(width: DcwSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(text, style: context.text.label),
              Text(
                detail,
                style: context.text.labelSmall.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CouponField extends ConsumerWidget {
  const _CouponField({
    required this.controller,
    required this.error,
    required this.isApplied,
  });

  final TextEditingController controller;
  final String? error;
  final bool isApplied;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: DcwTextField(
            label: 'Have a coupon?',
            controller: controller,
            hint: 'FIRST50',
            errorText: error,
            helperText: isApplied ? 'Applied' : null,
            textInputAction: TextInputAction.done,
            onSubmitted: (value) =>
                ref.read(bookingControllerProvider.notifier).applyCoupon(value),
          ),
        ),
        const SizedBox(width: DcwSpacing.sm),
        Padding(
          padding: const EdgeInsets.only(top: DcwSpacing.xxl),
          child: DcwButton(
            label: isApplied ? 'Remove' : 'Apply',
            onPressed: () {
              if (isApplied) {
                controller.clear();
                ref.read(bookingControllerProvider.notifier).applyCoupon(null);
              } else {
                ref
                    .read(bookingControllerProvider.notifier)
                    .applyCoupon(controller.text);
              }
            },
            variant: DcwButtonVariant.secondary,
          ),
        ),
      ],
    );
  }
}

class _PaymentToggle extends ConsumerWidget {
  const _PaymentToggle({required this.selected});

  final PaymentMode selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      children: [
        for (final mode in PaymentMode.values) ...[
          Expanded(
            child: DcwSlotChip(
              label: mode == PaymentMode.online
                  ? 'Pay online'
                  : 'Cash on completion',
              isSelected: selected == mode,
              onTap: () => ref
                  .read(bookingControllerProvider.notifier)
                  .choosePaymentMode(mode),
            ),
          ),
          if (mode != PaymentMode.values.last)
            const SizedBox(width: DcwSpacing.sm),
        ],
      ],
    );
  }
}
