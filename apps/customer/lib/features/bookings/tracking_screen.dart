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
          return (s.trackStepEnRoute, 'Waiting for your washer’s location.');
        }
        if (fix.isStale()) {
          // A dot that keeps being drawn as current has the customer conclude
          // the washer has stopped, when the phone has lost signal. Saying so
          // is better than a confident lie.
          return (
            s.trackStepEnRoute,
            'Last seen ${_ago(fix.age())} ago. Their signal may have dropped.',
          );
        }
        final metres = fix.distanceMetres;
        if (metres == null) return (s.trackStepEnRoute, 'Moving towards you.');
        return (
          metres < 300
              ? 'Arriving now'
              : 'About ${etaFrom(metres.toDouble()).inMinutes} minutes away',
          _distanceLabel(metres),
        );

      case BookingStatus.washerArrived:
        return ('Your washer is here', 'Share your start code to begin.');
      case BookingStatus.inProgress:
        return ('Wash in progress', 'We will let you know when it is done.');
      case BookingStatus.assigned:
        return (s.trackStepAssigned, 'They will set out shortly.');
      case BookingStatus.completed || BookingStatus.closed:
        return ('All done', 'Thanks for using Daddy Car Wash.');
      case _:
        return (booking.statusLabel, null);
    }
  }

  String _distanceLabel(int metres) => metres < 1000
      ? '$metres m away'
      : '${(metres / 1000).toStringAsFixed(1)} km away';

  String _ago(Duration age) {
    if (age.inMinutes < 1) return 'moments';
    if (age.inMinutes < 60) return '${age.inMinutes} min';
    return '${age.inHours} h';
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
