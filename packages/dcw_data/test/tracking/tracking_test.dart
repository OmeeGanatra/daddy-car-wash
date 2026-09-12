import 'package:dcw_data/dcw_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('haversineMetres', () {
    test('is zero for the same point', () {
      const point = LatLng(latitude: 19.05, longitude: 72.85);
      expect(haversineMetres(point, point), 0);
    });

    test('measures a known short hop', () {
      // Shivaji Park to Dadar station, roughly 1.5 km.
      const a = LatLng(latitude: 19.0283, longitude: 72.8397);
      const b = LatLng(latitude: 19.0186, longitude: 72.8434);
      expect(haversineMetres(a, b), closeTo(1150, 150));
    });

    test('is symmetric', () {
      const a = LatLng(latitude: 19.05, longitude: 72.85);
      const b = LatLng(latitude: 19.09, longitude: 72.89);
      expect(
        haversineMetres(a, b),
        closeTo(haversineMetres(b, a), 0.001),
      );
    });

    test('does not confuse latitude with longitude', () {
      // The classic PostGIS-and-everything-else trap. Swapping these puts
      // Mumbai in the Indian Ocean, and a distance that happens to look
      // plausible is how it survives review.
      const mumbai = LatLng(latitude: 19.076, longitude: 72.877);
      const swapped = LatLng(latitude: 72.877, longitude: 19.076);
      expect(haversineMetres(mumbai, swapped), greaterThan(5000000));
    });
  });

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

    test('parses the view row, which omits the heading', () {
      final parsed = WasherPosition.fromJson(const {
        'latitude': 19.05,
        'longitude': 72.85,
        'recorded_at': '2026-09-13T10:00:00Z',
        'heading': null,
      });
      expect(parsed.heading, isNull);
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
  });
}
