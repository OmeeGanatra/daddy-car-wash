import 'dart:async';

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
/// An explicit subscription cancelled from `ref.onDispose`, not an `async*`
/// generator with an `await for` inside it. The generator reads better and is
/// wrong: cancelling one only takes effect when it next *yields*, and this one
/// spends its life suspended waiting for a GPS fix that may be minutes away.
/// The washer walks off the job screen, the provider is disposed, and the
/// phone keeps taking fixes until the next one arrives. A test asserts the
/// stream is actually let go of.
///
/// The status check is not belt-and-braces over the server's. It is what stops
/// the GPS running at all outside a job — the server refusing the write would
/// still have cost the washer their battery.
final StreamProviderFamily<BroadcastState, String> locationBroadcastProvider =
    StreamProvider.autoDispose.family<BroadcastState, String>((
      ref,
      bookingId,
    ) {
      final controller = StreamController<BroadcastState>();
      StreamSubscription<LocationFix>? fixes;

      ref.onDispose(() {
        unawaited(fixes?.cancel());
        unawaited(controller.close());
      });

      final job = ref.watch(washerJobProvider(bookingId)).value;
      if (job == null || !_liveStatuses.contains(job.status)) {
        controller.add(const BroadcastState());
        unawaited(controller.close());
        return controller.stream;
      }

      final source = ref.read(locationSourceProvider);
      final tracking = ref.read(trackingRepositoryProvider);

      Future<void> start() async {
        if (!await source.hasPermission() &&
            !await source.requestPermission()) {
          if (!controller.isClosed) {
            controller.add(const BroadcastState(isDenied: true));
          }
          return;
        }
        if (controller.isClosed) return;
        controller.add(const BroadcastState(isStreaming: true));

        fixes = source.watch().listen((fix) async {
          final result = await tracking.publish(
            bookingId: bookingId,
            at: fix.at,
            heading: fix.heading,
            speed: fix.speed,
            accuracy: fix.accuracy,
          );
          if (controller.isClosed) return;
          // A dropped fix is never retried. The next one supersedes it
          // completely, and a queue of stale positions would replay a journey
          // that already happened — the one thing a live map must not do.
          controller.add(
            BroadcastState(
              isStreaming: true,
              lastSentAt: result.isOk ? DateTime.now().toUtc() : null,
            ),
          );
        });
      }

      unawaited(start());
      return controller.stream;
    });
