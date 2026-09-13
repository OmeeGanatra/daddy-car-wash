import 'package:customer/features/booking/booking_controller.dart';
import 'package:customer/features/booking/service_duration.dart';
import 'package:customer/features/payment/checkout.dart';
import 'package:customer/router/routes.dart';
import 'package:customer/src/l10n/app_strings.dart';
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

  Future<void> _confirm(Quote quote, PaymentMode mode) async {
    final s = AppStrings.of(context);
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
          paymentMode: mode,
          couponCode: draft.couponCode,
          customerNotes: draft.notes,
        );

    if (!mounted) return;
    setState(() => _isConfirming = false);

    result.fold(
      (booking) {
        // The draft is cleared *after* the navigation, not before. This screen
        // is still mounted and renders the draft with `!` on every field, so
        // emptying it underneath throws for the frame between the two. The
        // notifier is captured first because `ref` is only usable while this
        // widget is; the provider itself is not autoDispose and outlives it.
        final draft = ref.read(bookingControllerProvider.notifier);
        ref.invalidate(myBookingsProvider);
        context.go('${Routes.bookings}/${booking.bookingId}');
        WidgetsBinding.instance.addPostFrameCallback((_) => draft.reset());
      },
      (failure) => setState(
        () => _confirmError = switch (failure) {
          ConflictFailure(code: 'conflict.slot_full') => s.reviewSlotTaken,
          ConflictFailure() => s.reviewSlotGone,
          final f when f.code.startsWith('network') => s.commonOffline,
          _ => s.reviewConfirmFailed,
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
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
        title: s.reviewPriceFailed,
        message: s.commonTryAgain,
        onRetry: () => ref.invalidate(currentQuoteProvider),
      ),
      empty: (context) => const SizedBox.shrink(),
      loaded: (context) {
        final q = quote.value;
        // What this build can actually take money with. A build with no
        // checkout must not create a booking that needs one: it would sit in
        // pending_payment with no way for the customer to finish it.
        final mode = ref.watch(checkoutLauncherProvider) == null
            ? PaymentMode.cod
            : draft.paymentMode;
        // The quote and the draft are checked together: everything below
        // reads both, and the draft can empty underneath this screen when a
        // confirmation clears it.
        if (q == null || !draft.isComplete) {
          return DcwEmptyState(
            title: s.reviewIncompleteTitle,
            message: s.reviewIncompleteBody,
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
                  Text(s.commonPrice, style: context.text.headingSmall),
                  const SizedBox(height: DcwSpacing.sm),
                  DcwPriceRow(
                    label:
                        '${q.serviceName} '
                        '(${draft.vehicle!.vehicleClass.label(context)})',
                    amount: q.basePricePaise,
                  ),
                  for (final addon in q.addons)
                    DcwPriceRow(
                      label: '+ ${addon.label}',
                      amount: addon.amount,
                    ),
                  if (q.hasTravelFee)
                    DcwPriceRow(
                      label: s.commonTravelFee,
                      amount: q.travelFeePaise,
                      caption: q.zoneName,
                    ),
                  if (q.isSurging)
                    DcwPriceRow(
                      label: s.commonSurge,
                      amount: q.surgeUpliftPaise,
                      caption: s.surgeAtPeak(
                        BasisPoints.asMultiplier(q.surgeMultiplierBps),
                      ),
                      style: DcwPriceRowStyle.subtle,
                    ),
                  if (q.hasDiscount)
                    DcwPriceRow(
                      label: s.reviewCouponLine(q.couponCode!),
                      amount: q.discountPaise,
                      style: DcwPriceRowStyle.discount,
                    ),
                  const SizedBox(height: DcwSpacing.sm),
                  Divider(color: colors.border),
                  DcwPriceRow(
                    label: s.commonSubtotal,
                    amount: q.subtotalPaise,
                    style: DcwPriceRowStyle.subtle,
                  ),
                  DcwPriceRow(
                    label: s.gstAt(BasisPoints.asPercent(q.gstRateBps)),
                    amount: q.gstPaise,
                    style: DcwPriceRowStyle.subtle,
                    showExactPaise: true,
                  ),
                  if (q.hasRoundOff)
                    DcwPriceRow(
                      label: s.commonRoundOff,
                      amount: q.roundOffPaise,
                      style: DcwPriceRowStyle.subtle,
                      showExactPaise: true,
                    ),
                  DcwPriceRow(
                    label: s.commonTotal,
                    amount: q.totalPaise,
                    style: DcwPriceRowStyle.total,
                  ),

                  const SizedBox(height: DcwSpacing.xl),
                  _CouponField(
                    controller: _coupon,
                    error: q.couponError,
                    isApplied: q.hasDiscount,
                  ),

                  if (ref.watch(checkoutLauncherProvider) != null) ...[
                    const SizedBox(height: DcwSpacing.xl),
                    Text(
                      s.reviewPayHow,
                      style: context.text.headingSmall,
                    ),
                    const SizedBox(height: DcwSpacing.md),
                    _PaymentToggle(selected: mode),
                  ],

                  const SizedBox(height: DcwSpacing.xl),
                  Text(
                    s.reviewTerms,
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
                  label: mode == PaymentMode.cod
                      ? s.reviewConfirmCash(DcwMoney.format(q.totalPaise))
                      : s.reviewPayNow(DcwMoney.format(q.totalPaise)),
                  onPressed: () => _confirm(q, mode),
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
}

class _Summary extends StatelessWidget {
  const _Summary({required this.draft, required this.quote});

  final BookingDraft draft;
  final Quote quote;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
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
            text: draft.address!.label ?? s.commonAddress,
            detail: draft.address!.singleLine(s.addressNearLandmark),
          ),
          const SizedBox(height: DcwSpacing.md),
          _SummaryRow(
            icon: Icons.schedule_rounded,
            text: context.timeOfIstWallClock(draft.slot!.startsAtIst),
            detail: serviceDuration(s, quote.durationMinutes),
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
    final s = AppStrings.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: DcwTextField(
            label: s.reviewCouponPrompt,
            controller: controller,
            hint: s.reviewCouponHint,
            errorText: error,
            helperText: isApplied ? s.reviewCouponApplied : null,
            textInputAction: TextInputAction.done,
            onSubmitted: (value) =>
                ref.read(bookingControllerProvider.notifier).applyCoupon(value),
          ),
        ),
        const SizedBox(width: DcwSpacing.sm),
        Padding(
          padding: const EdgeInsets.only(top: DcwSpacing.xxl),
          child: DcwButton(
            label: isApplied ? s.reviewCouponRemove : s.reviewCouponApply,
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
    final s = AppStrings.of(context);
    return Row(
      children: [
        for (final mode in PaymentMode.values) ...[
          Expanded(
            child: DcwSlotChip(
              label: mode == PaymentMode.online
                  ? s.reviewPayOnline
                  : s.reviewPayCash,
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
