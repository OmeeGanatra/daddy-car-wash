import 'package:customer/features/bookings/tracking_screen.dart';
import 'package:customer/features/map/tracking_map.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../harness.dart';
import 'tracking_test.dart' show booking;

/// Stands in for the real map, which needs a GL renderer a widget test has
/// not got. What is under test is when a map is drawn and with what, not how
/// Mapbox paints it.
class _FakeMap extends StatelessWidget {
  const _FakeMap({required this.data});

  final TrackingMapData data;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      const Text('MAP'),
      Text('washer ${data.washer.latitude},${data.washer.longitude}'),
      Text(
        data.destination == null
            ? 'no destination'
            : 'to ${data.destination!.latitude},${data.destination!.longitude}',
      ),
    ],
  );
}

void main() {
  late TestDeps deps;

  tearDown(() async {
    await deps.tracking.dispose();
    deps.dispose();
  });

  Future<void> pump(
    WidgetTester tester, {
    WasherPosition? at,
    bool withMap = true,
  }) async {
    deps = TestDeps(profile: completeProfile());
    deps.bookings.seed(booking());
    if (at != null) deps.tracking.seed('b1', at);
    await tester.pumpWidget(
      harness(
        const TrackingScreen(bookingId: 'b1'),
        deps: deps,
        extraOverrides: [
          trackingMapBuilderProvider.overrideWithValue(
            withMap ? (context, data) => _FakeMap(data: data) : null,
          ),
        ],
      ),
    );
    await deps.signIn(tester);
    await tester.pumpAndSettle();
  }

  WasherPosition fix({
    Duration age = Duration.zero,
    LatLng? destination = const LatLng(latitude: 19.06, longitude: 72.86),
  }) => WasherPosition(
    location: const LatLng(latitude: 19.05, longitude: 72.85),
    recordedAt: DateTime.now().toUtc().subtract(age),
    distanceMetres: 1500,
    destination: destination,
  );

  testWidgets('the map is drawn once a position is known', (tester) async {
    await pump(tester, at: fix());

    expect(find.text('MAP'), findsOneWidget);
    expect(find.text('washer 19.05,72.85'), findsOneWidget);
    expect(find.text('to 19.06,72.86'), findsOneWidget);
  });

  testWidgets('there is no map before the first fix', (tester) async {
    // An empty map frame is worse than none: it looks like the app is broken
    // rather than like the washer has not set out.
    await pump(tester);
    expect(find.text('MAP'), findsNothing);
    expect(find.textContaining('Waiting for'), findsOneWidget);
  });

  testWidgets('a stale fix is not drawn', (tester) async {
    // A dot that has not moved in five minutes reads as a washer who stopped,
    // which is a support call. The sentence says what actually happened.
    await pump(tester, at: fix(age: const Duration(minutes: 5)));

    expect(find.text('MAP'), findsNothing);
    expect(find.textContaining('signal may have dropped'), findsOneWidget);
  });

  testWidgets('a build with no token shows the rest of the screen', (
    tester,
  ) async {
    // Not a grey rectangle and not an error. Distance and ETA are what the
    // customer asked; the map is the nice part on top.
    await pump(tester, at: fix(), withMap: false);

    expect(find.text('MAP'), findsNothing);
    expect(find.text('About 5 minutes away'), findsOneWidget);
    expect(find.text('1.5 km away'), findsOneWidget);
  });

  testWidgets('a position with no destination still draws the washer', (
    tester,
  ) async {
    await pump(tester, at: fix(destination: null));

    expect(find.text('MAP'), findsOneWidget);
    expect(find.text('no destination'), findsOneWidget);
  });
}
