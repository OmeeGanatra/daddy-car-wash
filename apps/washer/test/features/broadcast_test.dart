import 'package:dcw_core/dcw_core.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:washer/features/jobs/job_screen.dart';

import '../harness.dart';
import 'job_flow_test.dart' show aJob;

void main() {
  late TestDeps deps;

  tearDown(() async {
    await deps.location.dispose();
    await deps.tracking.dispose();
    deps.dispose();
  });

  Future<void> pump(
    WidgetTester tester, {
    required BookingStatus status,
    bool grantLocation = true,
  }) async {
    deps = TestDeps(profile: completeProfile(), washer: activeWasher());
    deps.location.granted = grantLocation;
    deps.jobs.seedJob(aJob(status: status, line1: 'Flat 4B'));
    await tester.pumpWidget(
      harness(const JobScreen(bookingId: 'b1'), deps: deps),
    );
    await deps.signIn(tester);
    await tester.pumpAndSettle();
  }

  group('when the GPS runs', () {
    testWidgets('not before the washer has set out', (tester) async {
      // The server would refuse the write anyway, but refusing it after the
      // fact still costs the washer their battery for the whole wait.
      await pump(tester, status: BookingStatus.assigned);

      expect(deps.location.watchCount, 0);
      expect(deps.location.wasAsked, isFalse);
    });

    testWidgets('once they are en route', (tester) async {
      await pump(tester, status: BookingStatus.washerEnRoute);
      expect(deps.location.watchCount, 1);
    });

    testWidgets('while the wash is under way', (tester) async {
      await pump(tester, status: BookingStatus.inProgress);
      expect(deps.location.watchCount, 1);
    });

    testWidgets('not once the job is finished', (tester) async {
      await pump(tester, status: BookingStatus.completed);
      expect(deps.location.watchCount, 0);
    });
  });

  group('publishing', () {
    testWidgets('a fix reaches the customer', (tester) async {
      await pump(tester, status: BookingStatus.washerEnRoute);

      deps.location.emit(19.05, 72.85);
      await tester.pumpAndSettle();

      expect(deps.tracking.published, hasLength(1));
      expect(deps.tracking.published.single.location.latitude, 19.05);
      expect(deps.tracking.published.single.location.longitude, 72.85);
    });

    testWidgets('a dropped fix is not retried', (tester) async {
      // The next fix supersedes it completely. Replaying a stale position is
      // the one thing a live map must not do.
      await pump(tester, status: BookingStatus.washerEnRoute);
      deps.tracking.nextFailure = const NetworkFailure.offline();

      deps.location.emit(19.05, 72.85);
      await tester.pumpAndSettle();
      deps.location.emit(19.06, 72.86);
      await tester.pumpAndSettle();

      expect(deps.tracking.published, hasLength(1));
      expect(deps.tracking.published.single.location.longitude, 72.86);
    });
  });

  group('letting go', () {
    testWidgets('the GPS stops when the washer leaves the job screen', (
      tester,
    ) async {
      // This is what autoDispose buys, and it is not Riverpod's default.
      // Without it the generator outlives the screen and the phone keeps
      // taking fixes after the washer has walked away from the job.
      await pump(tester, status: BookingStatus.washerEnRoute);
      expect(deps.location.isStreaming, isTrue);

      await tester.pumpWidget(harness(const SizedBox.shrink(), deps: deps));
      await tester.pumpAndSettle();

      expect(deps.location.isStreaming, isFalse);
    });
  });

  group('permission', () {
    testWidgets('is asked for only when a job is in hand', (tester) async {
      await pump(tester, status: BookingStatus.washerEnRoute);
      expect(deps.location.watchCount, 1);
    });

    testWidgets('a refusal is told to the washer, not swallowed', (
      tester,
    ) async {
      // The customer on the other end is staring at a screen that will never
      // update, with no way of knowing why.
      await pump(
        tester,
        status: BookingStatus.washerEnRoute,
        grantLocation: false,
      );

      expect(deps.location.wasAsked, isTrue);
      expect(deps.location.watchCount, 0);
      expect(
        find.textContaining('The customer cannot see you'),
        findsOneWidget,
      );
    });

    testWidgets('sharing is confirmed while it works', (tester) async {
      await pump(tester, status: BookingStatus.washerEnRoute);
      expect(
        find.text('The customer can see you on the way.'),
        findsOneWidget,
      );
    });

    testWidgets('nothing is said about sharing before the job starts', (
      tester,
    ) async {
      await pump(tester, status: BookingStatus.assigned);
      expect(find.textContaining('customer can see you'), findsNothing);
      expect(find.textContaining('customer cannot see you'), findsNothing);
    });
  });
}
