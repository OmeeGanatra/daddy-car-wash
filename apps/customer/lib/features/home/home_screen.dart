import 'package:customer/features/bookings/booking_status_label.dart';
import 'package:customer/features/map/tracking_map.dart';
import 'package:customer/router/routes.dart';
import 'package:customer/src/l10n/app_strings.dart';
import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// The wash that has not happened yet and is soonest.
///
/// Null when there is nothing coming, which is the common state — most people
/// book a wash, have it, and do not open the app again for a fortnight.
///
/// Three exclusions, each for its own reason. Terminal and completed, so a
/// customer who cancelled this morning is not still being shown it this
/// afternoon. And `draft`, which is a funnel somebody walked away from rather
/// than a wash anybody booked — it has a slot and a price and no agreement,
/// and announcing it as "your next wash" is the app inventing a commitment.
///
/// A failed payment stays: it is not booked either, but the customer needs to
/// know, and tapping it is how they pay.
///
/// Sorted by when it starts, so a wash happening right now wins over one
/// tomorrow — its start time is already behind us.
Booking? nextWash(List<Booking> bookings) {
  final upcoming =
      bookings
          .where(
            (b) =>
                !b.status.isTerminal &&
                b.status != BookingStatus.completed &&
                b.status != BookingStatus.draft,
          )
          .toList()
        ..sort((a, b) => a.scheduledStart.compareTo(b.scheduledStart));
  return upcoming.isEmpty ? null : upcoming.first;
}

/// What somebody opens the app for.
///
/// One question — when is my car being washed — and one action if the answer
/// is "it is not". The list of settings this screen used to be now lives
/// behind the Account tab.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final profile = ref.watch(myProfileProvider);
    final bookings = ref.watch(myBookingsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Daddy Car Wash')),
      body: RefreshIndicator(
        onRefresh: () async {
          ref
            ..invalidate(myBookingsProvider)
            ..invalidate(myProfileProvider);
          await ref.read(myBookingsProvider.future);
        },
        child: ListView(
          // Always scrollable, so pull-to-refresh works on a short screen.
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(DcwSpacing.lg),
          children: [
            Text(
              s.homeGreeting(profile.value?.fullName ?? s.homeThere),
              style: context.text.headingLarge,
            ),
            const SizedBox(height: DcwSpacing.xl),

            if (bookings.isLoading && bookings.value == null)
              const DcwShimmer(height: 140)
            else if (nextWash(bookings.value ?? const []) case final next?)
              _NextWash(booking: next)
            else
              _NothingBooked(),

            const SizedBox(height: DcwSpacing.xl),
            DcwButton(
              label: s.homeBookWash,
              onPressed: () => context.push(Routes.book),
              size: DcwButtonSize.lg,
              icon: Icons.local_car_wash_rounded,
              isFullWidth: true,
            ),
          ],
        ),
      ),
    );
  }
}

/// The next wash, with the washer on a map when there is one to show.
class _NextWash extends ConsumerWidget {
  const _NextWash({required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final colors = context.colors;

    return Material(
      color: colors.surfaceRaised,
      borderRadius: DcwRadius.allLg,
      child: InkWell(
        onTap: () => context.push('${Routes.bookings}/${booking.id}'),
        borderRadius: DcwRadius.allLg,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: DcwRadius.allLg,
            border: Border.all(color: colors.border),
          ),
          padding: const EdgeInsets.all(DcwSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.homeNextWash,
                style: context.text.labelSmall.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: DcwSpacing.xs),
              Text(
                bookingStatusLabel(s, booking.status),
                style: context.text.headingMedium,
              ),
              const SizedBox(height: DcwSpacing.xxs),
              Text(
                '${booking.serviceName ?? s.commonWash} · '
                '${context.dayTimeOf(booking.scheduledStart)}',
                style: context.text.bodyMedium.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              _LiveMap(booking: booking),
            ],
          ),
        ),
      ),
    );
  }
}

/// The washer, on a map, while they are actually on their way.
///
/// Only for a booking that holds a washer, and only while the fix is fresh —
/// the same two-minute rule the tracking screen uses, and for the same reason:
/// a dot that has not moved reads as a washer who has stopped.
///
/// Watching the position here means the home screen holds a Realtime channel
/// open. That is bounded by the same autoDispose the tracking screen relies on
/// (D109), and only ever for one booking.
class _LiveMap extends ConsumerWidget {
  const _LiveMap({required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!booking.holdsWasher) return const SizedBox.shrink();

    final build = ref.watch(trackingMapBuilderProvider);
    if (build == null) return const SizedBox.shrink();

    final position = ref.watch(washerPositionProvider(booking.id)).value;
    if (position == null || position.isStale()) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: DcwSpacing.lg),
      child: build(
        context,
        TrackingMapData(
          washer: position.location,
          destination: position.destination,
        ),
      ),
    );
  }
}

class _NothingBooked extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = context.colors;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(DcwSpacing.xl),
      decoration: BoxDecoration(
        color: colors.surfaceSunken,
        borderRadius: DcwRadius.allLg,
      ),
      child: Column(
        children: [
          Icon(
            Icons.local_car_wash_outlined,
            size: DcwSize.avatarMd,
            color: colors.textSecondary,
          ),
          const SizedBox(height: DcwSpacing.md),
          Text(s.homeNoBookingTitle, style: context.text.headingSmall),
          const SizedBox(height: DcwSpacing.xxs),
          Text(
            s.homeNoBookingBody,
            textAlign: TextAlign.center,
            style: context.text.bodyMedium.copyWith(
              color: colors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
