import 'package:customer/features/bookings/booking_status_label.dart';
import 'package:customer/features/bookings/verification_code_card.dart';
import 'package:customer/features/bookings/verification_code_phase.dart';
import 'package:customer/features/map/tracking_map.dart';
import 'package:customer/src/l10n/app_strings.dart';
import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Where the washer is, and what happens next.
///
/// No map yet: a Google Maps widget with no API key is a grey rectangle, which
/// is worse than the information itself. What a customer actually asks is "how
/// long" and "has anything gone wrong", and distance, ETA and the step the job
/// is on answer both without a tile server. See DECISIONS.md D073.
class TrackingScreen extends ConsumerWidget {
  const TrackingScreen({required this.bookingId, super.key});

  final String bookingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final booking = ref.watch(bookingByIdProvider(bookingId));
    final position = ref.watch(washerPositionProvider(bookingId));

    return Scaffold(
      appBar: AppBar(title: Text(s.trackTitle)),
      body: DcwAsyncView(
        isLoading: booking.isLoading && booking.value == null,
        hasError: booking.hasError && booking.value == null,
        isEmpty: false,
        loading: (context) => const Padding(
          padding: EdgeInsets.all(DcwSpacing.lg),
          child: DcwShimmer(height: 200),
        ),
        error: (context) => DcwErrorState(
          title: s.bookingLoadFailed,
          message: s.commonTryAgain,
          onRetry: () => ref.invalidate(bookingByIdProvider(bookingId)),
        ),
        empty: (context) => const SizedBox.shrink(),
        loaded: (context) => _Body(
          booking: booking.value!,
          position: position.value,
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.booking, required this.position});

  final Booking booking;
  final WasherPosition? position;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = context.colors;

    return ListView(
      padding: const EdgeInsets.all(DcwSpacing.lg),
      children: [
        _Headline(booking: booking, position: position),
        const SizedBox(height: DcwSpacing.lg),

        // Above the timeline and below the headline: the sentence answers
        // "how long", and the map is the thing people then look at while they
        // wait. A stale fix is not drawn at all — a dot that has not moved in
        // five minutes reads as a washer who has stopped.
        if (position != null && !position!.isStale())
          Consumer(
            builder: (context, ref, _) {
              final build = ref.watch(trackingMapBuilderProvider);
              if (build == null) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(bottom: DcwSpacing.lg),
                child: build(
                  context,
                  TrackingMapData(
                    washer: position!.location,
                    destination: position!.destination,
                  ),
                ),
              );
            },
          ),

        // Above the timeline: at these two moments it is the only thing on
        // the screen anybody needs, and the washer is standing there waiting
        // for it.
        if (verificationCodePhaseFor(booking.status) case final phase?) ...[
          VerificationCodeCard(bookingId: booking.id, phase: phase),
          const SizedBox(height: DcwSpacing.lg),
        ],

        const SizedBox(height: DcwSpacing.xs),
        _Timeline(status: booking.status),
        const SizedBox(height: DcwSpacing.xl),
        if (booking.washerName != null)
          Container(
            padding: const EdgeInsets.all(DcwSpacing.lg),
            decoration: BoxDecoration(
              color: colors.surfaceRaised,
              borderRadius: DcwRadius.allLg,
              border: Border.all(color: colors.border),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: colors.surfaceSunken,
                  child: Text(
                    booking.washerName![0].toUpperCase(),
                    style: context.text.bodyLarge,
                  ),
                ),
                const SizedBox(width: DcwSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(booking.washerName!, style: context.text.bodyLarge),
                      Text(
                        s.trackYourWasher,
                        style: context.text.bodySmall.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// The one line the customer opened the screen for.
class _Headline extends StatelessWidget {
  const _Headline({required this.booking, required this.position});

  final Booking booking;
  final WasherPosition? position;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final (headline, detail) = _copy(AppStrings.of(context));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(headline, style: context.text.headingLarge),
        if (detail != null) ...[
          const SizedBox(height: DcwSpacing.xs),
          Text(
            detail,
            style: context.text.bodyMedium.copyWith(
              color: colors.textSecondary,
            ),
          ),
        ],
      ],
    );
  }

  (String, String?) _copy(AppStrings s) {
    switch (booking.status) {
      case BookingStatus.washerEnRoute:
        final fix = position;
        if (fix == null) {
          return (s.trackStepEnRoute, s.trackWaitingForLocation);
        }
        if (fix.isStale()) {
          // A dot that keeps being drawn as current has the customer conclude
          // the washer has stopped, when the phone has lost signal. Saying so
          // is better than a confident lie.
          return (s.trackStepEnRoute, s.trackLastSeen(_ago(s, fix.age())));
        }
        final metres = fix.distanceMetres;
        if (metres == null) return (s.trackStepEnRoute, s.trackMovingTowards);
        return (
          metres < 300
              ? s.trackArrivingNow
              : s.trackMinutesAway(etaFrom(metres.toDouble()).inMinutes),
          _distanceLabel(s, metres),
        );

      case BookingStatus.washerArrived:
        return (s.trackArrivedTitle, s.trackArrivedBody);
      case BookingStatus.inProgress:
        return (s.trackInProgressTitle, s.trackInProgressBody);
      case BookingStatus.assigned:
        return (s.trackStepAssigned, s.trackAssignedBody);
      case BookingStatus.completed || BookingStatus.closed:
        return (s.trackDoneTitle, s.trackDoneBody);
      case _:
        return (bookingStatusLabel(s, booking.status), null);
    }
  }

  String _distanceLabel(AppStrings s, int metres) => metres < 1000
      ? s.trackMetresAway(metres)
      : s.trackKmAway((metres / 1000).toStringAsFixed(1));

  String _ago(AppStrings s, Duration age) {
    if (age.inMinutes < 1) return s.agoMoments;
    if (age.inMinutes < 60) return s.agoMinutes(age.inMinutes);
    return s.agoHours(age.inHours);
  }
}

/// The steps, with the one that is happening now marked.
class _Timeline extends StatelessWidget {
  const _Timeline({required this.status});

  final BookingStatus status;

  /// The steps, in order, with the words for this reader's language.
  ///
  /// A method rather than a static const: the statuses are constant and the
  /// words are not, and a static field cannot know what language it is in.
  static List<(BookingStatus, String)> _stepsFor(AppStrings s) => [
    (BookingStatus.confirmed, s.trackStepBooked),
    (BookingStatus.assigned, s.trackStepAssigned),
    (BookingStatus.washerEnRoute, s.trackStepEnRoute),
    (BookingStatus.washerArrived, s.trackStepArrived),
    (BookingStatus.inProgress, s.trackStepWashing),
    (BookingStatus.completed, s.trackStepDone),
  ];

  int _currentIndexIn(List<(BookingStatus, String)> steps) {
    final index = steps.indexWhere((step) => step.$1 == status);
    // A cancelled or disputed booking matches nothing, and marking every step
    // complete would be a lie. Nothing is marked instead.
    return index < 0 ? -1 : index;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final steps = _stepsFor(AppStrings.of(context));
    final currentIndex = _currentIndexIn(steps);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < steps.length; i++)
          Semantics(
            // container, so each step is its own node. Without it the labels
            // merge into one run-on announcement and a screen reader user
            // cannot tell which step the job is on — which is the only thing
            // this widget exists to say.
            container: true,
            label: i <= currentIndex && currentIndex >= 0
                ? AppStrings.of(context).trackStepDoneState(steps[i].$2)
                : AppStrings.of(context).trackStepPendingState(steps[i].$2),
            excludeSemantics: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  children: [
                    Icon(
                      i <= currentIndex
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      size: 20,
                      color: i <= currentIndex
                          ? colors.success
                          : colors.textDisabled,
                    ),
                    if (i < steps.length - 1)
                      Container(
                        width: 2,
                        height: 24,
                        color: i < currentIndex
                            ? colors.success
                            : colors.border,
                      ),
                  ],
                ),
                const SizedBox(width: DcwSpacing.md),
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Text(
                    steps[i].$2,
                    style: context.text.bodyMedium.copyWith(
                      color: i <= currentIndex
                          ? colors.textPrimary
                          : colors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
