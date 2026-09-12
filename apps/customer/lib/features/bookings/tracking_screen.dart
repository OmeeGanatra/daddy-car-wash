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
    final booking = ref.watch(bookingByIdProvider(bookingId));
    final position = ref.watch(washerPositionProvider(bookingId));

    return Scaffold(
      appBar: AppBar(title: const Text('Track your wash')),
      body: DcwAsyncView(
        isLoading: booking.isLoading && booking.value == null,
        hasError: booking.hasError && booking.value == null,
        isEmpty: false,
        loading: (context) => const Padding(
          padding: EdgeInsets.all(DcwSpacing.lg),
          child: DcwShimmer(height: 200),
        ),
        error: (context) => DcwErrorState(
          title: 'Could not load this booking',
          message: 'Check your connection and try again.',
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
    final colors = context.colors;

    return ListView(
      padding: const EdgeInsets.all(DcwSpacing.lg),
      children: [
        _Headline(booking: booking, position: position),
        const SizedBox(height: DcwSpacing.xl),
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
                        'Your washer',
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
    final (headline, detail) = _copy();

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

  (String, String?) _copy() {
    switch (booking.status) {
      case BookingStatus.washerEnRoute:
        final fix = position;
        if (fix == null) {
          return ('On the way', 'Waiting for your washer’s location.');
        }
        if (fix.isStale()) {
          // A dot that keeps being drawn as current has the customer conclude
          // the washer has stopped, when the phone has lost signal. Saying so
          // is better than a confident lie.
          return (
            'On the way',
            'Last seen ${_ago(fix.age())} ago. Their signal may have dropped.',
          );
        }
        final metres = fix.distanceMetres;
        if (metres == null) return ('On the way', 'Moving towards you.');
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
        return ('Washer assigned', 'They will set out shortly.');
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

  static const List<(BookingStatus, String)> _steps = [
    (BookingStatus.confirmed, 'Booked'),
    (BookingStatus.assigned, 'Washer assigned'),
    (BookingStatus.washerEnRoute, 'On the way'),
    (BookingStatus.washerArrived, 'Arrived'),
    (BookingStatus.inProgress, 'Washing'),
    (BookingStatus.completed, 'Done'),
  ];

  int get _currentIndex {
    final index = _steps.indexWhere((step) => step.$1 == status);
    // A cancelled or disputed booking matches nothing, and marking every step
    // complete would be a lie. Nothing is marked instead.
    return index < 0 ? -1 : index;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < _steps.length; i++)
          Semantics(
            // container, so each step is its own node. Without it the labels
            // merge into one run-on announcement and a screen reader user
            // cannot tell which step the job is on — which is the only thing
            // this widget exists to say.
            container: true,
            label: i <= _currentIndex && _currentIndex >= 0
                ? '${_steps[i].$2}, done'
                : '${_steps[i].$2}, not yet',
            excludeSemantics: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  children: [
                    Icon(
                      i <= _currentIndex
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      size: 20,
                      color: i <= _currentIndex
                          ? colors.success
                          : colors.textDisabled,
                    ),
                    if (i < _steps.length - 1)
                      Container(
                        width: 2,
                        height: 24,
                        color: i < _currentIndex
                            ? colors.success
                            : colors.border,
                      ),
                  ],
                ),
                const SizedBox(width: DcwSpacing.md),
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Text(
                    _steps[i].$2,
                    style: context.text.bodyMedium.copyWith(
                      color: i <= _currentIndex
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
