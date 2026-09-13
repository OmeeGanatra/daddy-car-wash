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

  /// How far from the customer's door, in metres.
  ///
  /// Absent on a broadcast as it arrives, because the washer's phone does not
  /// know where the door is — only a stored point carries that. The repository
  /// fills it in through [toldTheDestinationBy] before anyone sees it.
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

  /// This fix, told where the door is by the fix before it.
  ///
  /// A broadcast is the washer's phone talking, and it has only a point and a
  /// time. Taken at face value it wipes the destination pin off the map and
  /// turns "about 8 minutes away" into "moving towards you" every fifteen
  /// seconds. The destination does not move, so it carries forward; the
  /// distance is then recomputed for the new point rather than carried, since
  /// a distance from where the washer *was* is a confident lie.
  WasherPosition toldTheDestinationBy(WasherPosition? previous) {
    final door = destination ?? previous?.destination;
    if (door == null) {
      return distanceMetres != null
          ? this
          : _withDoor(null, previous?.distanceMetres);
    }
    return _withDoor(
      door,
      distanceMetres ?? metresBetween(location, door).round(),
    );
  }

  WasherPosition _withDoor(LatLng? door, int? metres) => WasherPosition(
    location: location,
    recordedAt: recordedAt,
    heading: heading,
    distanceMetres: metres,
    destination: door,
  );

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

/// Great-circle distance in metres.
///
/// PostGIS measures on the spheroid and this measures on a sphere, so the two
/// disagree by a fraction of a percent. That is invisible in an ETA rounded to
/// whole minutes, and far better than showing no distance at all between one
/// stored fix and the next.
double metresBetween(LatLng a, LatLng b) {
  const earthRadiusMetres = 6371008.8;
  double radians(double degrees) => degrees * math.pi / 180;

  final dLat = radians(b.latitude - a.latitude);
  final dLng = radians(b.longitude - a.longitude);
  final h =
      math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(radians(a.latitude)) *
          math.cos(radians(b.latitude)) *
          math.sin(dLng / 2) *
          math.sin(dLng / 2);
  return 2 * earthRadiusMetres * math.asin(math.min(1, math.sqrt(h)));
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

  /// How often the stored track is re-read behind the broadcasts.
  ///
  /// Not a substitute for them: it is one indexed row every thirty seconds per
  /// open tracking screen, and it is the only thing that notices a socket
  /// which dropped without saying so. Without it, a customer watches a frozen
  /// dot until they leave the screen and come back — which is how this was
  /// found.
  static const pollInterval = Duration(seconds: 30);

  @override
  Stream<WasherPosition> watch(String bookingId) {
    final controller = StreamController<WasherPosition>();
    late final RealtimeChannel channel;
    Timer? poll;
    WasherPosition? latest;

    void emit(WasherPosition position) {
      if (controller.isClosed) return;
      latest = position.toldTheDestinationBy(latest);
      controller.add(latest!);
    }

    /// A stored read only wins if it is genuinely newer.
    ///
    /// Once there are two sources they arrive out of order: a poll reads the
    /// row a broadcast already delivered. Emitting it anyway walks the dot
    /// backwards. A broadcast is never held to this — it is pushed, not read,
    /// so it is the freshest thing there is, and a washer's phone clock
    /// running slow must not be able to silence the live path.
    Future<void> readStored() async {
      final result = await positionFor(bookingId);
      result.fold((position) {
        if (position == null) return;
        if (latest != null &&
            !position.recordedAt.isAfter(latest!.recordedAt)) {
          return;
        }
        emit(position);
      }, (_) {});
    }

    controller
      ..onListen = () {
        channel = _client.channel(_channelName(bookingId))
          ..onBroadcast(
            event: _event,
            callback: (payload) {
              // A malformed broadcast is somebody else's bug, not a reason to
              // kill the customer's tracking screen.
              try {
                emit(WasherPosition.fromJson(payload));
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
        unawaited(readStored());
        poll = Timer.periodic(pollInterval, (_) => unawaited(readStored()));
      }
      ..onCancel = () async {
        poll?.cancel();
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
      // Mirrors the real repository: a broadcast carries no destination, and
      // the stream is what fills it back in. A fake that skipped this would
      // let a screen pass its tests and blank the map in front of a customer.
      WasherPosition? latest;
      void emit(WasherPosition position) {
        latest = position.toldTheDestinationBy(latest);
        listener.add(latest!);
      }

      final seeded = _positions[bookingId];
      if (seeded != null) emit(seeded);
      final sub = controller.stream.listen(emit);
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
