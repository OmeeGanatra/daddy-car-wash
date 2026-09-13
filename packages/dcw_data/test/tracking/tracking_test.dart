import 'package:dcw_data/dcw_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('etaFrom', () {
    test('never says zero minutes', () {
      expect(etaFrom(0), const Duration(minutes: 1));
      expect(etaFrom(10), const Duration(minutes: 1));
    });

    test('scales with distance', () {
      expect(etaFrom(300), const Duration(minutes: 1));
      expect(etaFrom(900), const Duration(minutes: 3));
      expect(etaFrom(3000), const Duration(minutes: 10));
    });

    test('assumes city speed, not motorway speed', () {
      // 3 km in an Indian city is ten minutes on a two-wheeler, not four. An
      // optimistic ETA is always wrong in the direction that annoys people.
      expect(etaFrom(3000).inMinutes, greaterThanOrEqualTo(9));
    });
  });

  group('WasherPosition', () {
    WasherPosition at(DateTime when) => WasherPosition(
      location: const LatLng(latitude: 19.05, longitude: 72.85),
      recordedAt: when,
    );

    final now = DateTime.utc(2026, 9, 13, 10);

    test('reports its own age', () {
      expect(
        at(now.subtract(const Duration(seconds: 30))).age(now: now),
        const Duration(seconds: 30),
      );
    });

    test('a fresh fix is not stale', () {
      expect(
        at(now.subtract(const Duration(seconds: 45))).isStale(now: now),
        isFalse,
      );
    });

    test('a fix older than two minutes is', () {
      // A dot that keeps being drawn as current has the customer conclude the
      // washer has stopped, when the phone has simply lost signal.
      expect(
        at(now.subtract(const Duration(minutes: 3))).isStale(now: now),
        isTrue,
      );
    });

    test('round-trips through the broadcast payload', () {
      final original = WasherPosition(
        location: const LatLng(latitude: 19.0283, longitude: 72.8397),
        recordedAt: now,
        heading: 91.5,
      );
      final decoded = WasherPosition.fromJson(original.toJson());

      expect(decoded.location.latitude, closeTo(19.0283, 1e-9));
      expect(decoded.location.longitude, closeTo(72.8397, 1e-9));
      expect(decoded.recordedAt, now);
      expect(decoded.heading, 91.5);
    });

    test('parses the view row, distance included', () {
      final parsed = WasherPosition.fromJson(const {
        'latitude': 19.05,
        'longitude': 72.85,
        'recorded_at': '2026-09-13T10:00:00Z',
        'heading': null,
        'distance_metres': 1450,
      });
      expect(parsed.heading, isNull);
      expect(parsed.distanceMetres, 1450);
    });

    test('a broadcast carries no distance — the washer phone does not know '
        'where the door is', () {
      final parsed = WasherPosition.fromJson(const {
        'latitude': 19.05,
        'longitude': 72.85,
        'recorded_at': '2026-09-13T10:00:00Z',
      });
      expect(parsed.distanceMetres, isNull);
    });
  });

  group('metresBetween', () {
    test('measures a known distance', () {
      // Marine Drive to Bandra, about 8 km as the crow flies.
      const marineDrive = LatLng(latitude: 18.9440, longitude: 72.8240);
      const bandra = LatLng(latitude: 19.0176, longitude: 72.8300);
      expect(metresBetween(marineDrive, bandra), closeTo(8200, 400));
    });

    test('is zero for a point and itself', () {
      const point = LatLng(latitude: 19.05, longitude: 72.85);
      expect(metresBetween(point, point), 0);
    });
  });

  group('a broadcast told where the door is', () {
    final when = DateTime.utc(2026, 9, 13, 10);
    const door = LatLng(latitude: 18.944, longitude: 72.824);

    /// What the washer's phone sends: a point and a time, nothing else.
    WasherPosition broadcast(LatLng at) =>
        WasherPosition(location: at, recordedAt: when);

    final stored = WasherPosition(
      location: const LatLng(latitude: 18.962, longitude: 72.833),
      recordedAt: when.subtract(const Duration(seconds: 15)),
      distanceMetres: 2206,
      destination: door,
    );

    test('keeps the destination the stored fix knew', () {
      // Without this the pin leaves the map every fifteen seconds and the
      // camera re-frames on the washer alone.
      expect(
        broadcast(
          const LatLng(latitude: 18.955, longitude: 72.830),
        ).toldTheDestinationBy(stored).destination,
        door,
      );
    });

    test('recomputes the distance instead of carrying the old one', () {
      // Carrying it forward would report how far away the washer *was*, and
      // the ETA would sit still while they drove.
      final closer = broadcast(
        const LatLng(latitude: 18.950, longitude: 72.826),
      ).toldTheDestinationBy(stored);

      expect(closer.distanceMetres, lessThan(stored.distanceMetres!));
      expect(closer.distanceMetres, closeTo(700, 200));
    });

    test('a stored fix keeps the distance PostGIS measured', () {
      expect(stored.toldTheDestinationBy(null).distanceMetres, 2206);
    });

    test('the first fix of all is left alone', () {
      final first = broadcast(const LatLng(latitude: 18.95, longitude: 72.83));
      expect(first.toldTheDestinationBy(null).destination, isNull);
      expect(first.toldTheDestinationBy(null).distanceMetres, isNull);
    });

    test('the location and time are always the new ones', () {
      const moved = LatLng(latitude: 18.950, longitude: 72.826);
      final merged = broadcast(moved).toldTheDestinationBy(stored);
      expect(merged.location, moved);
      expect(merged.recordedAt, when);
    });
  });

  group('FakeTrackingRepository', () {
    test('a watcher gets the seeded position before any broadcast', () async {
      final repo = FakeTrackingRepository()
        ..seed(
          'b1',
          WasherPosition(
            location: const LatLng(latitude: 19.05, longitude: 72.85),
            recordedAt: DateTime.utc(2026, 9, 13, 10),
          ),
        );
      addTearDown(repo.dispose);

      // Otherwise the map is blank until the next fifteen-second tick, which
      // is the first thing a customer sees when they open tracking.
      final first = await repo.watch('b1').first;
      expect(first.location.latitude, 19.05);
    });

    test('publishing reaches a live watcher', () async {
      final repo = FakeTrackingRepository();
      addTearDown(repo.dispose);

      final received = <WasherPosition>[];
      final sub = repo.watch('b1').listen(received.add);
      addTearDown(sub.cancel);

      await repo.publish(
        bookingId: 'b1',
        at: const LatLng(latitude: 19.06, longitude: 72.86),
      );
      await Future<void>.delayed(Duration.zero);

      expect(received, hasLength(1));
      expect(received.single.location.longitude, 72.86);
    });

    test('a later broadcast still knows where the door is', () async {
      // The live path is the one that blanks things: a broadcast carries a
      // point and a time and nothing else, so a stream that passes it straight
      // through drops the destination pin off the map and turns the ETA back
      // into "moving towards you" every fifteen seconds.
      final repo = FakeTrackingRepository()
        ..seed(
          'b1',
          WasherPosition(
            location: const LatLng(latitude: 18.962, longitude: 72.833),
            recordedAt: DateTime.utc(2026, 9, 13, 10),
            distanceMetres: 2206,
            destination: const LatLng(latitude: 18.944, longitude: 72.824),
          ),
        );
      addTearDown(repo.dispose);

      final received = <WasherPosition>[];
      final sub = repo.watch('b1').listen(received.add);
      addTearDown(sub.cancel);

      await repo.publish(
        bookingId: 'b1',
        at: const LatLng(latitude: 18.950, longitude: 72.826),
      );
      await Future<void>.delayed(Duration.zero);

      expect(received, hasLength(2));
      expect(received.last.destination, isNotNull);
      expect(received.last.distanceMetres, lessThan(2206));
    });
  });
}
