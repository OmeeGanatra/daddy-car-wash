import 'dart:async';
import 'dart:math' as math;

import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/src/converters/json_converters.dart';
import 'package:dcw_data/src/repositories/error_mapping.dart';
import 'package:meta/meta.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Where the washer is, and how sure we are of it.
@immutable
class WasherPosition {
  const WasherPosition({
    required this.location,
    required this.recordedAt,
    this.heading,
    this.distanceMetres,
    this.destination,
  });

  factory WasherPosition.fromJson(Map<String, dynamic> json) => WasherPosition(
    location: LatLng(
      latitude: (json['latitude']! as num).toDouble(),
      longitude: (json['longitude']! as num).toDouble(),
    ),
    recordedAt: DateTime.parse(json['recorded_at']! as String).toUtc(),
    heading: (json['heading'] as num?)?.toDouble(),
    distanceMetres: (json['distance_metres'] as num?)?.toInt(),
    destination: json['destination_latitude'] == null
        ? null
        : LatLng(
            latitude: (json['destination_latitude']! as num).toDouble(),
            longitude: (json['destination_longitude']! as num).toDouble(),
          ),
  );

  final LatLng location;
  final DateTime recordedAt;
  final double? heading;

  /// How far from the customer's door, in metres, as PostGIS measured it.
  ///
  /// Absent on a broadcast, because the washer's phone does not know where the
  /// door is — only the last stored point carries it. The UI falls back to
  /// what it last knew rather than blanking the ETA every fifteen seconds.
  final int? distanceMetres;

  /// The doorstep this washer is heading for.
  ///
  /// Absent on a broadcast, for the same reason the distance is: the washer's
  /// phone does not know where the door is, and does not need to.
  final LatLng? destination;

  /// How old this fix is.
  Duration age({DateTime? now}) =>
      (now ?? DateTime.now().toUtc()).difference(recordedAt);

  /// Whether it is too old to draw as a live position.
  ///
  /// A stale dot that keeps being drawn as current is worse than no dot: the
  /// customer watches a washer who appears not to be moving and concludes they
  /// have stopped, when in fact the phone has lost signal.
  bool isStale({DateTime? now}) => age(now: now) > const Duration(minutes: 2);

  Map<String, dynamic> toJson() => {
    'latitude': location.latitude,
    'longitude': location.longitude,
    'recorded_at': recordedAt.toIso8601String(),
    'heading': ?heading,
    'distance_metres': ?distanceMetres,
    'destination_latitude': ?destination?.latitude,
    'destination_longitude': ?destination?.longitude,
  };
}

/// A rough arrival estimate from distance alone.
///
/// 18 km/h, which is what a two-wheeler actually averages across an Indian
/// city once lights and traffic are counted — a straight-line 40 km/h estimate
/// produces an ETA that is always wrong in the direction that annoys people.
/// Floored at one minute: "arriving in 0 minutes" is not a thing to say.
Duration etaFrom(double metres) {
  const metresPerMinute = 300.0;
  final minutes = (metres / metresPerMinute).ceil();
  return Duration(minutes: math.max(1, minutes));
}

/// Reading and writing a washer's live position.
abstract interface class TrackingRepository {
  /// The washer's last known position for this booking.
  Future<Result<WasherPosition?>> positionFor(String bookingId);

  /// Positions as they arrive, starting with the last known one.
  ///
  /// Broadcast rather than a table subscription: a position every fifteen
  /// seconds through Postgres replication is write amplification for data
  /// whose value expires in fifteen seconds. See DECISIONS.md D015.
  Stream<WasherPosition> watch(String bookingId);

  /// Sends a position to whoever is watching, and to the stored track.
  Future<Result<void>> publish({
    required String bookingId,
    required LatLng at,
    double? heading,
    double? speed,
    double? accuracy,
  });
}

class SupabaseTrackingRepository implements TrackingRepository {
  SupabaseTrackingRepository(this._client);

  final SupabaseClient _client;

  static String _channelName(String bookingId) => 'booking:$bookingId';
  static const _event = 'position';

  @override
  Future<Result<WasherPosition?>> positionFor(String bookingId) =>
      guard(() async {
        final row = await _client
            .from('booking_washer_position_v')
            .select()
            .eq('booking_id', bookingId)
            .maybeSingle();
        return row == null ? null : WasherPosition.fromJson(row);
      });

  @override
  Stream<WasherPosition> watch(String bookingId) {
    final controller = StreamController<WasherPosition>();
    late final RealtimeChannel channel;

    controller
      ..onListen = () {
        channel = _client.channel(_channelName(bookingId))
          ..onBroadcast(
            event: _event,
            callback: (payload) {
              // A malformed broadcast is somebody else's bug, not a reason to
              // kill the customer's tracking screen.
              try {
                controller.add(WasherPosition.fromJson(payload));
              }
              // A malformed broadcast is somebody else's bug; catching
              // everything is the point.
              // ignore: avoid_catches_without_on_clauses
              catch (_) {}
            },
          )
          ..subscribe();

        // The last stored point first, so the map has something to draw before
        // the next broadcast — which may be fifteen seconds away.
        unawaited(
          positionFor(bookingId).then((result) {
            result.fold((position) {
              if (position != null && !controller.isClosed) {
                controller.add(position);
              }
            }, (_) {});
          }),
        );
      }
      ..onCancel = () async {
        await _client.removeChannel(channel);
        await controller.close();
      };
    return controller.stream;
  }

  @override
  Future<Result<void>> publish({
    required String bookingId,
    required LatLng at,
    double? heading,
    double? speed,
    double? accuracy,
  }) => guard(() async {
    final position = WasherPosition(
      location: at,
      recordedAt: DateTime.now().toUtc(),
      heading: heading,
    );

    // Broadcast first. It is what the customer is actually watching, and it
    // must not wait on a database round trip that the server may throttle away
    // anyway.
    await _client
        .channel(_channelName(bookingId))
        .sendBroadcastMessage(
          event: _event,
          payload: position.toJson(),
        );

    await _client.rpc<void>(
      'record_location',
      params: {
        'p_booking_id': bookingId,
        'p_lat': at.latitude,
        'p_lng': at.longitude,
        'p_heading': ?heading,
        'p_speed': ?speed,
        'p_accuracy': ?accuracy,
      },
    );
  });
}

/// An in-memory tracking board.
class FakeTrackingRepository implements TrackingRepository {
  final Map<String, WasherPosition> _positions = {};
  final Map<String, StreamController<WasherPosition>> _streams = {};

  /// Positions published through this fake, in order.
  final List<WasherPosition> published = [];

  DcwFailure? nextFailure;
  DcwFailure? persistentFailure;

  DcwFailure? _take() {
    if (persistentFailure != null) return persistentFailure;
    final failure = nextFailure;
    nextFailure = null;
    return failure;
  }

  void seed(String bookingId, WasherPosition position) {
    _positions[bookingId] = position;
    _streams[bookingId]?.add(position);
  }

  @override
  Future<Result<WasherPosition?>> positionFor(String bookingId) async {
    final failure = _take();
    return failure != null
        ? Result.err(failure)
        : Result.ok(_positions[bookingId]);
  }

  @override
  Stream<WasherPosition> watch(String bookingId) {
    final controller = _streams.putIfAbsent(
      bookingId,
      StreamController<WasherPosition>.broadcast,
    );
    return Stream.multi((listener) {
      final seeded = _positions[bookingId];
      if (seeded != null) listener.add(seeded);
      final sub = controller.stream.listen(listener.add);
      listener.onCancel = sub.cancel;
    });
  }

  @override
  Future<Result<void>> publish({
    required String bookingId,
    required LatLng at,
    double? heading,
    double? speed,
    double? accuracy,
  }) async {
    final failure = _take();
    if (failure != null) return Result.err(failure);
    final position = WasherPosition(
      location: at,
      recordedAt: DateTime.now().toUtc(),
      heading: heading,
    );
    published.add(position);
    seed(bookingId, position);
    return const Result.ok(null);
  }

  Future<void> dispose() async {
    for (final controller in _streams.values) {
      await controller.close();
    }
  }
}
