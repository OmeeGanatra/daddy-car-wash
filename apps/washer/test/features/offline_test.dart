import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:washer/features/jobs/job_screen.dart';
import 'package:washer/features/jobs/jobs_screen.dart';
import 'package:washer/features/outbox/outbox_controller.dart';

import '../harness.dart';
import 'job_flow_test.dart' show aChecklist, aJob;

void main() {
  late TestDeps deps;

  tearDown(() => deps.dispose());

  Future<void> pumpJob(
    WidgetTester tester, {
    required WasherJob job,
    List<ChecklistEntry> checklist = const [],
    Duration? retryInterval,
  }) async {
    deps = TestDeps(
      profile: completeProfile(),
      washer: activeWasher(),
      retryInterval: retryInterval,
    );
    deps.jobs.seedJob(job);
    checklist.forEach(deps.jobs.seedChecklist);
    await tester.pumpWidget(
      harness(const JobScreen(bookingId: 'b1'), deps: deps),
    );
    await deps.signIn(tester);
    await tester.pumpAndSettle();
  }

  Future<void> takePhotos(WidgetTester tester, int count) async {
    const labels = ['Front', 'Rear', 'Left', 'Right'];
    for (var i = 0; i < count; i++) {
      await tester.tap(find.text(labels[i]));
      await tester.pumpAndSettle();
    }
  }

  group('working without signal', () {
    testWidgets('a checklist tick sticks even though the server refused it', (
      tester,
    ) async {
      await pumpJob(
        tester,
        job: aJob(status: BookingStatus.inProgress),
        checklist: aChecklist(),
      );
      deps.jobs.persistentFailure = const NetworkFailure.offline();

      await tester.tap(find.text('Wheels and arches'));
      await tester.pumpAndSettle();

      // The washer did the work. Un-ticking the box in front of them because
      // a request failed would be a lie about what happened.
      final box = tester.widget<CheckboxListTile>(
        find.widgetWithText(CheckboxListTile, 'Wheels and arches'),
      );
      expect(box.value, isTrue);
      expect(find.text('1 of 3'), findsOneWidget);
    });

    testWidgets('a photo taken offline shows as taken, not missing', (
      tester,
    ) async {
      await pumpJob(tester, job: aJob(status: BookingStatus.washerArrived));
      deps.jobs.persistentFailure = const NetworkFailure.offline();

      await takePhotos(tester, 4);

      // Four captured, so the washer is not told to photograph them again…
      expect(find.text('0 of 4'), findsNothing);
      expect(find.text('4 of 4'), findsOneWidget);
    });

    testWidgets('but the gate stays shut until the server actually has them', (
      tester,
    ) async {
      await pumpJob(tester, job: aJob(status: BookingStatus.washerArrived));
      deps.jobs.persistentFailure = const NetworkFailure.offline();

      await takePhotos(tester, 4);

      // …and is told the truth about why the job cannot start yet. The server
      // counts rows, not intentions.
      expect(
        find.text('4 changes still to upload — waiting for signal'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<DcwButton>(
              find.widgetWithText(DcwButton, 'Start the wash'),
            )
            .onPressed,
        isNull,
      );
    });

    testWidgets('the queue drains by itself once the connection returns', (
      tester,
    ) async {
      // The only test that lets the retry timer run. A washer walking out of a
      // basement does not tap anything; the queue has to notice on its own.
      await pumpJob(
        tester,
        job: aJob(status: BookingStatus.washerArrived),
        retryInterval: const Duration(milliseconds: 50),
      );
      deps.jobs.persistentFailure = const NetworkFailure.offline();
      await takePhotos(tester, 4);
      expect(await deps.outbox.load(), hasLength(4));

      deps.jobs.persistentFailure = null;
      await tester.pump(const Duration(milliseconds: 60));
      await tester.pumpAndSettle();

      expect(await deps.outbox.load(), isEmpty);
      expect(find.textContaining('still to upload'), findsNothing);
    });

    testWidgets('queued work survives the screen being rebuilt', (
      tester,
    ) async {
      await pumpJob(tester, job: aJob(status: BookingStatus.washerArrived));
      deps.jobs.persistentFailure = const NetworkFailure.offline();
      await takePhotos(tester, 2);

      // The queue lives in the store, not the widget, so a rebuild — a phone
      // rotating, a job reopened — must not lose two photographs.
      await tester.pumpWidget(
        harness(const JobScreen(bookingId: 'b1'), deps: deps),
      );
      await tester.pumpAndSettle();

      expect(find.text('2 of 4'), findsOneWidget);
    });
  });

  group('the banner', () {
    Future<void> pumpBoard(WidgetTester tester) async {
      await tester.pumpWidget(harness(const JobsScreen(), deps: deps));
      await tester.pumpAndSettle();
    }

    testWidgets('says nothing when there is nothing waiting', (tester) async {
      await pumpJob(tester, job: aJob(status: BookingStatus.washerArrived));
      await pumpBoard(tester);

      expect(find.textContaining('waiting to upload'), findsNothing);
    });

    testWidgets('counts what is waiting, and offers a retry', (tester) async {
      await pumpJob(tester, job: aJob(status: BookingStatus.washerArrived));
      deps.jobs.persistentFailure = const NetworkFailure.offline();
      await takePhotos(tester, 3);
      await pumpBoard(tester);

      expect(
        find.text(
          '3 changes waiting to upload. They will send when you have signal.',
        ),
        findsOneWidget,
      );
      expect(find.text('Retry'), findsOneWidget);
    });

    testWidgets('work that can never be sent is escalated, not hidden', (
      tester,
    ) async {
      await pumpJob(tester, job: aJob(status: BookingStatus.washerArrived));
      deps.jobs.persistentFailure = const UnexpectedFailure('broken');

      await takePhotos(tester, 1);
      for (var i = 0; i < OutboxEntry.maxAttempts; i++) {
        await deps.container.read(outboxProvider.notifier).flush();
      }
      await pumpBoard(tester);

      expect(
        find.text('1 change could not be uploaded. Tell your supervisor.'),
        findsOneWidget,
      );
      // No retry button: retrying is what already failed eight times.
      expect(find.text('Retry'), findsNothing);
    });
  });

  testWidgets('starting a wash is never queued', (tester) async {
    // The code is read aloud by a customer standing there. Queuing it would
    // fail later, when the one thing that fixes it — asking again — is gone.
    await pumpJob(tester, job: aJob(status: BookingStatus.washerArrived));
    await takePhotos(tester, 4);
    deps.jobs.persistentFailure = const NetworkFailure.offline();

    await tester.enterText(find.byType(EditableText).first, '123456');
    await tester.pumpAndSettle();

    expect(await deps.outbox.load(), isEmpty);
    expect(find.text('Start the wash'), findsOneWidget);
    expect(
      find.text('No connection. Your last action did not go through.'),
      findsOneWidget,
    );

    // Riverpod 3 retries a failed provider on its own with a backoff, so the
    // refetch this failure triggered is still scheduled. Letting it succeed
    // is both what happens on a real phone and what leaves the test with no
    // timer pending.
    deps.jobs.persistentFailure = null;
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  });
}
