import 'package:dcw_core/dcw_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:washer/features/jobs/job_screen.dart';

import '../harness.dart';
import 'job_flow_test.dart' show aJob;

void main() {
  late TestDeps deps;

  tearDown(() async {
    await deps.location.dispose();
    await deps.tracking.dispose();
    await deps.push.dispose();
    deps.dispose();
  });

  Future<void> pump(
    WidgetTester tester, {
    required BookingStatus status,
  }) async {
    deps = TestDeps(profile: completeProfile(), washer: activeWasher());
    deps.jobs.seedJob(aJob(status: status, line1: 'Flat 4B'));
    await tester.pumpWidget(
      harness(const JobScreen(bookingId: 'b1'), deps: deps),
    );
    await deps.signIn(tester);
    await tester.pumpAndSettle();
  }

  testWidgets('no customer phone number appears anywhere on the job', (
    tester,
  ) async {
    // The whole reason masked calling exists. washer_job_v has no phone
    // column, the app has no field to put one in, and this asserts the
    // screen cannot start showing one by accident.
    await pump(tester, status: BookingStatus.washerArrived);

    expect(find.textContaining('+91'), findsNothing);
    expect(find.textContaining('98765'), findsNothing);
  });

  testWidgets('calling is offered once the washer is at the address', (
    tester,
  ) async {
    await pump(tester, status: BookingStatus.washerArrived);
    expect(find.text('Call the customer'), findsOneWidget);
  });

  testWidgets('and while the wash is under way', (tester) async {
    await pump(tester, status: BookingStatus.inProgress);
    expect(find.text('Call the customer'), findsOneWidget);
  });

  testWidgets('not before the washer has set out', (tester) async {
    // They have nothing to say yet, and the customer did not agree to a call
    // from a stranger the moment a job was assigned.
    await pump(tester, status: BookingStatus.assigned);
    expect(find.text('Call the customer'), findsNothing);
  });

  testWidgets('not once the job is done', (tester) async {
    await pump(tester, status: BookingStatus.completed);
    expect(find.text('Call the customer'), findsNothing);
  });

  testWidgets('asks the platform to ring both, and shows no number back', (
    tester,
  ) async {
    await pump(tester, status: BookingStatus.washerArrived);

    await tester.ensureVisible(find.text('Call the customer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Call the customer'));
    await tester.pumpAndSettle();

    expect(deps.jobs.calls, ['b1']);
    expect(find.textContaining('+91'), findsNothing);
  });

  testWidgets('an unconfigured provider is reported, not swallowed', (
    tester,
  ) async {
    await pump(tester, status: BookingStatus.washerArrived);
    deps.jobs.nextFailure = const UnexpectedFailure('provider_unconfigured');

    await tester.ensureVisible(find.text('Call the customer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Call the customer'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Could not place the call'),
      findsOneWidget,
    );
  });
}
