import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:washer/features/jobs/jobs_screen.dart';

import '../harness.dart';

WasherJob offeredJob({
  String id = 'b1',
  PaymentMode mode = PaymentMode.online,
}) => WasherJob(
  bookingId: id,
  bookingCode: 'DCW-2609-0001',
  status: BookingStatus.confirmed,
  scheduledStart: DateTime.utc(2026, 9, 20, 4, 30),
  scheduledEnd: DateTime.utc(2026, 9, 20, 5, 30),
  paymentMode: mode,
  totalPaise: const Paise(123600),
  serviceName: 'Premium Wash',
  durationMinutes: 60,
  make: 'Honda',
  model: 'City',
  vehicleClass: VehicleClass.sedan,
  landmark: 'Near Shivaji Park',
  city: 'Mumbai',
  pincode: '400050',
);

JobOffer anOffer({
  String id = 'o1',
  String bookingId = 'b1',
  Duration left = const Duration(seconds: 45),
  PaymentMode mode = PaymentMode.online,
}) {
  final now = DateTime.now().toUtc();
  return JobOffer(
    id: id,
    bookingId: bookingId,
    offeredAt: now,
    expiresAt: now.add(left),
    job: offeredJob(id: bookingId, mode: mode),
  );
}

void main() {
  late TestDeps deps;

  tearDown(() => deps.dispose());

  // Routed, because accepting an offer navigates straight into the job — the
  // washer should not have to find it again on a board they just cleared.
  Future<void> pump(
    WidgetTester tester, {
    List<JobOffer> offers = const [],
    List<WasherJob> jobs = const [],
  }) async {
    deps = TestDeps(profile: completeProfile(), washer: activeWasher());
    offers.forEach(deps.jobs.seedOffer);
    jobs.forEach(deps.jobs.seedJob);
    await tester.pumpWidget(
      routedHarness(
        const JobsScreen(),
        deps: deps,
        stubDestinations: const {'/job/:id': 'Job screen'},
      ),
    );
    await deps.signIn(tester);
    await tester.pumpAndSettle();
  }

  testWidgets('an offer shows what is needed to decide, and no more', (
    tester,
  ) async {
    await pump(tester, offers: [anOffer()]);

    expect(find.text('New job'), findsOneWidget);
    expect(find.text('Premium Wash'), findsOneWidget);
    expect(find.textContaining('Honda City'), findsOneWidget);
    // The neighbourhood, never the doorstep: this washer has not accepted yet.
    expect(find.textContaining('Near Shivaji Park'), findsOneWidget);
    expect(find.text('Accept'), findsOneWidget);
    expect(find.text('Decline'), findsOneWidget);
  });

  testWidgets('a COD offer says so before it is accepted', (tester) async {
    await pump(tester, offers: [anOffer(mode: PaymentMode.cod)]);
    expect(find.textContaining('Collect ₹1,236 in cash'), findsOneWidget);
  });

  testWidgets('accepting takes the job off the board', (tester) async {
    await pump(tester, offers: [anOffer()]);

    await tester.tap(find.text('Accept'));
    await tester.pumpAndSettle();

    expect(deps.jobs.accepted, ['o1']);
    // And lands on the job rather than leaving the washer to find it.
    expect(find.text('Job screen'), findsOneWidget);
  });

  testWidgets('declining passes it on without accepting', (tester) async {
    await pump(tester, offers: [anOffer()]);

    await tester.tap(find.text('Decline'));
    await tester.pumpAndSettle();

    expect(deps.jobs.declined, ['o1']);
    expect(deps.jobs.accepted, isEmpty);
    expect(find.text('New job'), findsNothing);
  });

  testWidgets('an offer that lapsed while the phone slept is never shown', (
    tester,
  ) async {
    // Expiry is the server's, so an offer whose deadline has passed must not
    // appear with time on the clock.
    await pump(tester, offers: [anOffer(left: const Duration(seconds: -1))]);

    expect(find.text('New job'), findsNothing);
    expect(find.text('No jobs right now'), findsOneWidget);
  });

  testWidgets('an accept that lost the race explains itself', (tester) async {
    await pump(tester, offers: [anOffer()]);
    deps.jobs.nextFailure = const NotFoundFailure('offer');

    await tester.tap(find.text('Accept'));
    await tester.pumpAndSettle();

    expect(
      find.text('That job has already gone to someone else.'),
      findsOneWidget,
    );
  });

  testWidgets('the empty board does not contradict a live offer', (
    tester,
  ) async {
    await pump(tester, offers: [anOffer()]);
    expect(find.text('No jobs right now'), findsNothing);
  });

  testWidgets('accepted work is listed with the step it is on', (tester) async {
    await pump(
      tester,
      jobs: [
        WasherJob(
          bookingId: 'b9',
          bookingCode: 'DCW-2609-0009',
          status: BookingStatus.washerEnRoute,
          scheduledStart: DateTime.utc(2026, 9, 20, 4, 30),
          scheduledEnd: DateTime.utc(2026, 9, 20, 5, 30),
          paymentMode: PaymentMode.online,
          totalPaise: const Paise(123600),
          serviceName: 'Premium Wash',
          durationMinutes: 60,
          make: 'Honda',
          model: 'City',
          vehicleClass: VehicleClass.sedan,
          line1: 'Flat 4B',
          landmark: 'Near Shivaji Park',
          city: 'Mumbai',
          pincode: '400050',
        ),
      ],
    );

    expect(find.text('Your work'), findsOneWidget);
    expect(find.text('At the address'), findsOneWidget);
  });

  testWidgets('a finished job drops off the board', (tester) async {
    await pump(
      tester,
      jobs: [
        WasherJob(
          bookingId: 'b9',
          bookingCode: 'DCW-2609-0009',
          status: BookingStatus.completed,
          scheduledStart: DateTime.utc(2026, 9, 20, 4, 30),
          scheduledEnd: DateTime.utc(2026, 9, 20, 5, 30),
          paymentMode: PaymentMode.online,
          totalPaise: const Paise(123600),
          serviceName: 'Premium Wash',
          durationMinutes: 60,
          make: 'Honda',
          model: 'City',
          vehicleClass: VehicleClass.sedan,
          landmark: 'Near Shivaji Park',
          city: 'Mumbai',
          pincode: '400050',
        ),
      ],
    );

    expect(find.text('Your work'), findsNothing);
    expect(find.text('No jobs right now'), findsOneWidget);
  });
}
