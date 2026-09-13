import 'package:customer/features/bookings/booking_status_label.dart';
import 'package:customer/features/bookings/cancel_sheet.dart';
import 'package:customer/features/bookings/rate_sheet.dart';
import 'package:customer/features/bookings/reschedule_sheet.dart';
import 'package:customer/features/payment/pay_section.dart';
import 'package:customer/router/routes.dart';
import 'package:customer/src/l10n/app_strings.dart';
import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// A single booking, and the confirmation a customer lands on after booking.
class BookingDetailScreen extends ConsumerWidget {
  const BookingDetailScreen({required this.bookingId, super.key});

  final String bookingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final colors = context.colors;
    final booking = ref.watch(bookingByIdProvider(bookingId));

    return Scaffold(
      appBar: AppBar(title: Text(s.bookingTitle)),
      body: DcwAsyncView(
        isLoading: booking.isLoading,
        hasError: booking.hasError,
        isEmpty: false,
        loading: (context) => const Padding(
          padding: EdgeInsets.all(DcwSpacing.lg),
          child: Column(
            children: [
              DcwShimmer(height: 88),
              SizedBox(height: DcwSpacing.lg),
              DcwShimmer(height: 200),
            ],
          ),
        ),
        error: (context) => DcwErrorState(
          title: s.bookingLoadFailed,
          onRetry: () => ref.invalidate(bookingByIdProvider(bookingId)),
        ),
        empty: (context) => const SizedBox.shrink(),
        loaded: (context) {
          final b = booking.value!;
          return ListView(
            padding: const EdgeInsets.all(DcwSpacing.lg),
            children: [
              _Header(booking: b),
              const SizedBox(height: DcwSpacing.xl),

              // The stored snapshot, rendered from the same columns the
              // database holds — so what a customer sees here is literally
              // what was agreed, not a recomputation.
              Text(s.commonPrice, style: context.text.headingSmall),
              const SizedBox(height: DcwSpacing.sm),
              DcwPriceRow(
                label: b.serviceName ?? s.commonWash,
                amount: b.basePricePaise,
              ),
              if (b.addonsPricePaise.isPositive)
                DcwPriceRow(label: s.commonAddons, amount: b.addonsPricePaise),
              if (b.travelFeePaise.isPositive)
                DcwPriceRow(label: s.commonTravelFee, amount: b.travelFeePaise),
              if (b.surgeUpliftPaise.isPositive)
                DcwPriceRow(
                  label: s.commonSurge,
                  amount: b.surgeUpliftPaise,
                  caption: s.surgeAtPeak(
                    BasisPoints.asMultiplier(b.surgeMultiplierBps),
                  ),
                  style: DcwPriceRowStyle.subtle,
                ),
              if (b.discountPaise.isPositive)
                DcwPriceRow(
                  label: s.commonCoupon,
                  amount: b.discountPaise,
                  style: DcwPriceRowStyle.discount,
                ),
              Divider(color: colors.border),
              DcwPriceRow(
                label: s.commonSubtotal,
                amount: b.subtotalPaise,
                style: DcwPriceRowStyle.subtle,
              ),
              DcwPriceRow(
                label: s.gstAt(BasisPoints.asPercent(b.gstRateBps)),
                amount: b.gstPaise,
                style: DcwPriceRowStyle.subtle,
                showExactPaise: true,
              ),
              if (b.roundOffPaise.isPositive)
                DcwPriceRow(
                  label: s.commonRoundOff,
                  amount: b.roundOffPaise,
                  style: DcwPriceRowStyle.subtle,
                  showExactPaise: true,
                ),
              DcwPriceRow(
                label: s.commonTotal,
                amount: b.totalPaise,
                style: DcwPriceRowStyle.total,
              ),

              // A booking waiting on money, and the way to finish paying for
              // it. Renders nothing for any other status.
              PaySection(bookingId: bookingId, status: b.status),

              // The way in to tracking. Without it the screen is only
              // reachable from a notification, which is no use to somebody who
              // opened the app to check on a wash already under way.
              if (const {
                BookingStatus.assigned,
                BookingStatus.washerEnRoute,
                BookingStatus.washerArrived,
                BookingStatus.inProgress,
              }.contains(b.status)) ...[
                const SizedBox(height: DcwSpacing.xxl),
                DcwButton(
                  label: s.bookingTrack,
                  icon: Icons.navigation_rounded,
                  onPressed: () => context.push(
                    '${Routes.bookings}/$bookingId/track',
                  ),
                  isFullWidth: true,
                ),
              ],

              if (!b.status.isTerminal &&
                  b.status != BookingStatus.completed) ...[
                const SizedBox(height: DcwSpacing.xl),
                // Offered above cancelling, and only while it can succeed —
                // one move, and not inside the two-hour window. Beyond either,
                // cancellation terms are the honest answer and showing a
                // button that will be refused is not.
                if (b.zoneId != null &&
                    b.status == BookingStatus.confirmed) ...[
                  DcwButton(
                    label: s.bookingMove,
                    icon: Icons.event_repeat_rounded,
                    onPressed: () =>
                        RescheduleSheet.show(context, b, b.zoneId!),
                    variant: DcwButtonVariant.secondary,
                    isFullWidth: true,
                  ),
                  const SizedBox(height: DcwSpacing.sm),
                ],
                DcwButton(
                  label: s.bookingCancel,
                  onPressed: () => CancelSheet.show(context, bookingId),
                  variant: DcwButtonVariant.ghost,
                  isFullWidth: true,
                ),
              ],

              if (b.status == BookingStatus.completed ||
                  b.status == BookingStatus.closed) ...[
                const SizedBox(height: DcwSpacing.xl),
                DcwButton(
                  label: s.bookingInvoice,
                  icon: Icons.receipt_long_outlined,
                  onPressed: () => context.push(
                    '${Routes.bookings}/$bookingId/${Routes.invoiceSuffix}',
                  ),
                  variant: DcwButtonVariant.ghost,
                  isFullWidth: true,
                ),
              ],

              // Offered once, and only on a finished wash the customer has not
              // already rated. A star row on a booking that cannot be rated is
              // a button that exists to say no.
              if ((b.status == BookingStatus.completed ||
                      b.status == BookingStatus.closed) &&
                  b.rating == null) ...[
                const SizedBox(height: DcwSpacing.xxl),
                DcwButton(
                  label: s.bookingRate,
                  icon: Icons.star_outline_rounded,
                  onPressed: () => RateSheet.show(context, b),
                  isFullWidth: true,
                ),
              ],

              if (b.rating != null) ...[
                const SizedBox(height: DcwSpacing.xxl),
                Row(
                  children: [
                    for (var star = 1; star <= 5; star++)
                      Icon(
                        star <= b.rating!
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        size: 20,
                        color: star <= b.rating!
                            ? colors.warning
                            : colors.textDisabled,
                      ),
                    const SizedBox(width: DcwSpacing.sm),
                    Text(
                      s.bookingRated,
                      style: context.text.bodySmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],

              if (b.needsPayment) ...[
                const SizedBox(height: DcwSpacing.xl),
                Container(
                  padding: const EdgeInsets.all(DcwSpacing.lg),
                  decoration: BoxDecoration(
                    color: colors.onWarning,
                    borderRadius: DcwRadius.allMd,
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline_rounded, color: colors.warning),
                      const SizedBox(width: DcwSpacing.md),
                      Expanded(
                        child: Text(
                          s.bookingPaymentPending,
                          style: context.text.bodySmall.copyWith(
                            color: colors.warning,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.booking});

  final Booking booking;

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
          Row(
            children: [
              Icon(
                booking.status == BookingStatus.confirmed
                    ? Icons.check_circle_rounded
                    : Icons.schedule_rounded,
                color: booking.status == BookingStatus.confirmed
                    ? colors.success
                    : colors.warning,
              ),
              const SizedBox(width: DcwSpacing.sm),
              Text(
                bookingStatusLabel(s, booking.status),
                style: context.text.headingSmall,
              ),
            ],
          ),
          const SizedBox(height: DcwSpacing.md),
          Text(
            booking.bookingCode,
            style: context.text.mono.copyWith(color: colors.textSecondary),
          ),
          if (booking.vehicleLabel != null) ...[
            const SizedBox(height: DcwSpacing.xs),
            Text(booking.vehicleLabel!, style: context.text.bodyMedium),
          ],
          if (booking.addressLine != null) ...[
            const SizedBox(height: DcwSpacing.xs),
            Text(
              booking.addressLine!,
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
