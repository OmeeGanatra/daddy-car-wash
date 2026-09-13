import 'package:customer/features/bookings/booking_status_label.dart';
import 'package:customer/features/notifications/notification_prompt.dart';
import 'package:customer/router/routes.dart';
import 'package:customer/src/l10n/app_strings.dart';
import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// The customer's bookings, newest first.
class BookingsScreen extends ConsumerWidget {
  const BookingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final bookings = ref.watch(myBookingsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(s.bookingsTitle)),
      body: DcwAsyncView(
        // A refresh that fails keeps the list that is already on screen; only
        // a first load with nothing to show becomes an error state.
        isLoading: bookings.isLoading && bookings.value == null,
        hasError: bookings.hasError && bookings.value == null,
        isEmpty:
            (bookings.value ?? const []).isEmpty &&
            !bookings.isLoading &&
            !bookings.hasError,
        loading: (context) => ListView.separated(
          padding: const EdgeInsets.all(DcwSpacing.lg),
          itemCount: 3,
          separatorBuilder: (_, _) => const SizedBox(height: DcwSpacing.md),
          itemBuilder: (context, index) => const DcwShimmer(height: 112),
        ),
        error: (context) => DcwErrorState(
          title: s.bookingsLoadFailed,
          message: s.commonTryAgain,
          onRetry: () => ref.invalidate(myBookingsProvider),
        ),
        empty: (context) => DcwEmptyState(
          title: s.bookingsEmptyTitle,
          message: s.bookingsEmptyBody,
          icon: Icons.local_car_wash_outlined,
          actionLabel: s.homeBookWash,
          onAction: () => context.push(Routes.book),
        ),
        loaded: (context) {
          final list = bookings.value!;
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(myBookingsProvider),
            child: ListView.separated(
              padding: const EdgeInsets.all(DcwSpacing.lg),
              // One extra row for the prompt, which renders as nothing once
              // permission has been asked for.
              itemCount: list.length + 1,
              separatorBuilder: (_, _) => const SizedBox(height: DcwSpacing.md),
              itemBuilder: (context, index) => index == 0
                  ? const NotificationPrompt()
                  : _BookingCard(
                      booking: list[index - 1],
                      onTap: () => context.push(
                        '${Routes.bookings}/${list[index - 1].id}',
                      ),
                    ),
            ),
          );
        },
      ),
    );
  }
}

class _BookingCard extends StatelessWidget {
  const _BookingCard({required this.booking, required this.onTap});

  final Booking booking;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = context.colors;

    // Colour carries the same information as the label, never instead of it —
    // a status that is only a colour is invisible to a screen reader and to
    // anyone with a colour vision deficiency.
    final (accent, surface) = switch (booking.status) {
      BookingStatus.completed ||
      BookingStatus.closed => (colors.success, colors.onSuccess),
      BookingStatus.cancelledByCustomer ||
      BookingStatus.cancelledByOps ||
      BookingStatus.noShowCustomer ||
      BookingStatus.noShowWasher ||
      BookingStatus.failedPayment => (colors.danger, colors.onDanger),
      BookingStatus.pendingPayment ||
      BookingStatus.disputed => (colors.warning, colors.onWarning),
      _ => (colors.brand, colors.surfaceSunken),
    };

    return Semantics(
      button: true,
      label:
          '${booking.serviceName ?? s.commonWash}, '
          '${bookingStatusLabel(s, booking.status)}, '
          '${DcwMoney.format(booking.totalPaise)}',
      excludeSemantics: true,
      child: Material(
        color: colors.surfaceRaised,
        borderRadius: DcwRadius.allLg,
        child: InkWell(
          onTap: onTap,
          borderRadius: DcwRadius.allLg,
          child: Container(
            padding: const EdgeInsets.all(DcwSpacing.lg),
            decoration: BoxDecoration(
              borderRadius: DcwRadius.allLg,
              border: Border.all(color: colors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: DcwSpacing.sm,
                        vertical: DcwSpacing.xxs,
                      ),
                      decoration: BoxDecoration(
                        color: surface,
                        borderRadius: DcwRadius.allPill,
                      ),
                      child: Text(
                        bookingStatusLabel(s, booking.status),
                        style: context.text.labelSmall.copyWith(color: accent),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      DcwMoney.format(booking.totalPaise),
                      style: context.text.headingSmall,
                    ),
                  ],
                ),
                const SizedBox(height: DcwSpacing.md),
                Text(
                  booking.serviceName ?? s.commonWash,
                  style: context.text.headingSmall,
                ),
                const SizedBox(height: DcwSpacing.xxs),
                Text(
                  [
                    if (booking.vehicleLabel != null) booking.vehicleLabel,
                    _whenLabel(context, s, booking.scheduledStart),
                  ].whereType<String>().join(' · '),
                  style: context.text.bodySmall.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: DcwSpacing.xs),
                Text(
                  booking.bookingCode,
                  style: context.text.mono.copyWith(color: colors.textDisabled),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// "Today, 10:00 am" reads better than a date for the bookings that matter.
  ///
  /// Every part of it comes from intl or the catalogue. This used to build the
  /// clock by hand — `hour % 12`, a padded minute and a literal "AM" — three
  /// lines below a Semantics label that already asked the catalogue for the
  /// same card's service name. See DECISIONS.md D135.
  String _whenLabel(BuildContext context, AppStrings s, DateTime utc) {
    final today = Ist.startOfDay(Ist.now());
    final day = Ist.startOfDay(Ist.toIst(utc));
    final time = context.timeOf(utc);

    return switch (day.difference(today).inDays) {
      0 => s.whenDayTime(s.dayToday, time),
      1 => s.whenDayTime(s.dayTomorrow, time),
      -1 => s.whenDayTime(s.dayYesterday, time),
      // Beyond a day either way the weekday stops helping and the date is
      // what somebody is looking for.
      _ => context.dayTimeOf(utc),
    };
  }
}
