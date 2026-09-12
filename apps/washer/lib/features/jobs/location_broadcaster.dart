import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod/misc.dart' show StreamProviderFamily;
import 'package:washer/features/jobs/location_source.dart';

/// What the broadcaster is doing, as the job screen should describe it.
@immutable
class BroadcastState {
  const BroadcastState({
    this.isStreaming = false,
    this.isDenied = false,
    this.lastSentAt,
  });

  /// Fixes are flowing to the customer.
  final bool isStreaming;

  /// The washer refused location. The customer will see nothing, and should be
  /// told that rather than watching an empty screen.
  final bool isDenied;

  final DateTime? lastSentAt;
}

/// The statuses during which a washer's position is anybody's business.
const Set<BookingStatus> _liveStatuses = {
  BookingStatus.washerEnRoute,
  BookingStatus.washerArrived,
  BookingStatus.inProgress,
};

/// Streams the washer's position while, and only while, a job is live.
///
/// A generator scoped to one booking rather than a long-lived service: when
/// the job screen closes, Riverpod disposes the provider, which cancels the
/// `await for`, which closes the platform's location stream. There is no
/// global "track the washer" switch that could be left on, because there is
/// nothing for one to be attached to.
///
/// The status check is not belt-and-braces over the server's. It is what stops
/// the GPS running at all outside a job — the server refusing the write would
/// still have cost the washer their battery.
final StreamProviderFamily<BroadcastState, String> locationBroadcastProvider =
    StreamProvider.family<BroadcastState, String>((ref, bookingId) async* {
      final job = ref.watch(washerJobProvider(bookingId)).value;
      if (job == null || !_liveStatuses.contains(job.status)) {
        yield const BroadcastState();
        return;
      }

      final source = ref.read(locationSourceProvider);
      if (!await source.hasPermission() && !await source.requestPermission()) {
        yield const BroadcastState(isDenied: true);
        return;
      }

      yield const BroadcastState(isStreaming: true);

      final tracking = ref.read(trackingRepositoryProvider);
      await for (final fix in source.watch()) {
        final result = await tracking.publish(
          bookingId: bookingId,
          at: fix.at,
          heading: fix.heading,
          speed: fix.speed,
          accuracy: fix.accuracy,
        );

        // A dropped fix is never retried. The next one supersedes it
        // completely, and an outbox of stale positions would replay a journey
        // that already happened — the one thing a live map must not do.
        yield BroadcastState(
          isStreaming: true,
          lastSentAt: result.isOk ? DateTime.now().toUtc() : null,
        );
      }
    });
