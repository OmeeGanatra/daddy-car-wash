import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:washer/features/jobs/job_screen.dart';
import 'package:washer/features/jobs/maps_launcher.dart';

import '../harness.dart';

WasherJob aJob({
  BookingStatus status = BookingStatus.assigned,
  String? line1,
  PaymentMode mode = PaymentMode.online,
}) => WasherJob(
  bookingId: 'b1',
  bookingCode: 'DCW-2609-0001',
  status: status,
  scheduledStart: DateTime.utc(2026, 9, 20, 4, 30),
  scheduledEnd: DateTime.utc(2026, 9, 20, 5, 30),
  paymentMode: mode,
  totalPaise: const Paise(123600),
  serviceName: 'Premium Wash',
  durationMinutes: 60,
  make: 'Honda',
  model: 'City',
  vehicleClass: VehicleClass.sedan,
  line1: line1,
  registrationNo: line1 == null ? null : 'MH12AB1234',
  landmark: 'Near Shivaji Park',
  city: 'Mumbai',
  pincode: '400050',
);

List<ChecklistEntry> aChecklist({bool allDone = false}) => [
  ChecklistEntry(
    id: 'c1',
    bookingId: 'b1',
    labelSnapshot: 'Wheels and arches',
    isMandatory: true,
    isDone: allDone,
  ),
  ChecklistEntry(
    id: 'c2',
    bookingId: 'b1',
    labelSnapshot: 'Interior vacuum',
    isMandatory: true,
    isDone: allDone,
  ),
  const ChecklistEntry(
    id: 'c3',
    bookingId: 'b1',
    labelSnapshot: 'Tyre dressing',
    isMandatory: false,
    isDone: false,
  ),
];

void main() {
  late TestDeps deps;

  tearDown(() => deps.dispose());

  Future<void> pump(
    WidgetTester tester, {
    required WasherJob job,
    List<ChecklistEntry> checklist = const [],
    double textScale = 1.0,
  }) async {
    deps = TestDeps(profile: completeProfile(), washer: activeWasher());
    deps.jobs.seedJob(job);
    checklist.forEach(deps.jobs.seedChecklist);
    await tester.pumpWidget(
      harness(
        const JobScreen(bookingId: 'b1'),
        deps: deps,
        textScale: textScale,
      ),
    );
    await deps.signIn(tester);
    await tester.pumpAndSettle();
  }

  /// Scrolls the job list to the bottom.
  ///
  /// The action area is below the fold on a test-sized screen, and a ListView
  /// does not build what it has not scrolled to — so an assertion about the
  /// button fails for a reason that has nothing to do with the button.
  Future<void> scrollToAction(WidgetTester tester) async {
    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();
  }

  Future<void> takePhotos(WidgetTester tester, int count) async {
    const labels = ['Front', 'Rear', 'Left', 'Right'];
    for (var i = 0; i < count; i++) {
      // ensureVisible, because the photo tiles sit below the fold on a
      // test-sized screen once the sharing banner and checklist are above
      // them, and tapping an off-screen tile hits the page behind it.
      await tester.ensureVisible(find.text(labels[i]));
      await tester.pumpAndSettle();
      await tester.tap(find.text(labels[i]));
      await tester.pumpAndSettle();
    }
  }

  group('address redaction', () {
    testWidgets('an unassigned job never shows the doorstep', (tester) async {
      await pump(tester, job: aJob());

      expect(find.textContaining('Near Shivaji Park'), findsOneWidget);
      expect(find.textContaining('Flat 4B'), findsNothing);
      expect(find.textContaining('MH12AB1234'), findsNothing);
      expect(
        find.text('The full address appears when you set out.'),
        findsOneWidget,
      );
    });

    testWidgets('an en-route job shows the address and the plate', (
      tester,
    ) async {
      await pump(
        tester,
        job: aJob(
          status: BookingStatus.washerEnRoute,
          line1: 'Flat 4B, Sea View',
        ),
      );

      expect(find.textContaining('Flat 4B, Sea View'), findsOneWidget);
      expect(find.textContaining('MH12AB1234'), findsOneWidget);
    });
  });

  group('step progression', () {
    testWidgets('offers exactly the action the server step allows', (
      tester,
    ) async {
      await pump(tester, job: aJob());
      expect(find.text('I am on my way'), findsOneWidget);
      expect(find.text('I have arrived'), findsNothing);

      await tester.tap(find.text('I am on my way'));
      await tester.pumpAndSettle();

      expect(find.text('I have arrived'), findsOneWidget);
      expect(find.text('I am on my way'), findsNothing);
    });

    testWidgets('a completed job offers nothing further', (tester) async {
      await pump(tester, job: aJob(status: BookingStatus.completed));
      expect(find.text('Job complete'), findsOneWidget);
      expect(find.text('I am on my way'), findsNothing);
    });
  });

  group('the photo gate', () {
    testWidgets('start is blocked, and says how many photos are missing', (
      tester,
    ) async {
      await pump(tester, job: aJob(status: BookingStatus.washerArrived));

      expect(find.text('4 more photos needed first'), findsOneWidget);
      expect(
        tester
            .widget<DcwButton>(find.widgetWithText(DcwButton, 'Start the wash'))
            .onPressed,
        isNull,
      );
    });

    testWidgets('the count falls as photos are taken', (tester) async {
      await pump(tester, job: aJob(status: BookingStatus.washerArrived));

      await takePhotos(tester, 3);
      expect(find.text('1 more photo needed first'), findsOneWidget);

      await takePhotos(tester, 4);
      expect(find.textContaining('needed first'), findsNothing);
    });

    testWidgets('backing out of the camera does not count as a photo', (
      tester,
    ) async {
      await pump(tester, job: aJob(status: BookingStatus.washerArrived));
      deps.camera.refuse = true;

      await takePhotos(tester, 4);

      expect(deps.camera.captures, 4);
      expect(find.text('4 more photos needed first'), findsOneWidget);
    });
  });

  group('the start code', () {
    testWidgets('the right code starts the wash', (tester) async {
      await pump(tester, job: aJob(status: BookingStatus.washerArrived));
      await takePhotos(tester, 4);

      await tester.enterText(find.byType(EditableText).first, '123456');
      await tester.pumpAndSettle();

      expect(deps.jobs.submittedCodes, contains('123456'));
      expect(find.text('Finish the job'), findsOneWidget);
    });

    testWidgets('a wrong code is cleared so the next attempt is a new one', (
      tester,
    ) async {
      await pump(tester, job: aJob(status: BookingStatus.washerArrived));
      await takePhotos(tester, 4);

      await tester.enterText(find.byType(EditableText).first, '000000');
      await tester.pumpAndSettle();

      expect(
        find.text('That code is not right. Ask the customer to read it again.'),
        findsOneWidget,
      );
      // Still on the same step, with an empty field.
      expect(find.text('Start the wash'), findsOneWidget);
      final field = tester.widget<EditableText>(
        find.byType(EditableText).first,
      );
      expect(field.controller.text, isEmpty);
    });
  });

  group('the completion gate', () {
    testWidgets('the checklist blocks before the photos do', (tester) async {
      await pump(
        tester,
        job: aJob(status: BookingStatus.inProgress),
        checklist: aChecklist(),
      );

      // Two mandatory items outstanding, and no after photos either. The
      // checklist is named first because it is what the washer is standing
      // there doing.
      await scrollToAction(tester);
      expect(find.text('2 checklist items left'), findsOneWidget);
      expect(find.textContaining('photos needed'), findsNothing);
    });

    testWidgets('ticking the last mandatory item reveals the photo gate', (
      tester,
    ) async {
      await pump(
        tester,
        job: aJob(status: BookingStatus.inProgress),
        checklist: aChecklist(),
      );

      await tester.tap(find.text('Wheels and arches'));
      await tester.pumpAndSettle();
      await scrollToAction(tester);
      expect(find.text('1 checklist item left'), findsOneWidget);

      await tester.tap(find.text('Interior vacuum'));
      await tester.pumpAndSettle();

      // The optional item is still unticked and must not block.
      expect(find.text('4 more photos needed first'), findsOneWidget);
    });

    testWidgets('all three gates satisfied completes the job', (tester) async {
      await pump(
        tester,
        job: aJob(status: BookingStatus.inProgress),
        checklist: aChecklist(allDone: true),
      );

      await takePhotos(tester, 4);
      await tester.enterText(find.byType(EditableText).first, '123456');
      await tester.pumpAndSettle();

      expect(find.text('Job complete'), findsOneWidget);
    });
  });

  group('cash', () {
    testWidgets('a COD job says what to collect', (tester) async {
      await pump(tester, job: aJob(mode: PaymentMode.cod));
      expect(
        find.textContaining('Collect ₹1,236 in cash'),
        findsOneWidget,
      );
    });

    testWidgets('an online job does not', (tester) async {
      await pump(tester, job: aJob());
      expect(find.textContaining('in cash'), findsNothing);
    });
  });

  testWidgets('survives 200% text scale', (tester) async {
    await pump(
      tester,
      job: aJob(status: BookingStatus.inProgress),
      checklist: aChecklist(),
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
  });

  group('directions', () {
    /// Records what the maps app would have been asked to open.
    ({List<(LatLng, String)> asked, MapsLauncher launch}) launcher({
      bool opens = true,
    }) {
      final asked = <(LatLng, String)>[];
      return (
        asked: asked,
        launch: (at, label) async {
          asked.add((at, label));
          return opens;
        },
      );
    }

    Future<void> open(
      WidgetTester tester, {
      required WasherJob job,
      MapsLauncher? launch,
    }) async {
      deps = TestDeps(profile: completeProfile(), washer: activeWasher());
      deps.jobs.seedJob(job);
      await tester.pumpWidget(
        harness(
          const JobScreen(bookingId: 'b1'),
          deps: deps,
          extraOverrides: [
            if (launch != null) mapsLauncherProvider.overrideWithValue(launch),
          ],
        ),
      );
      await deps.signIn(tester);
      await tester.pumpAndSettle();
    }

    testWidgets('hands the door to the phone, not a map in the card', (
      tester,
    ) async {
      // A washer crossing Mumbai needs turn-by-turn, which we are not
      // building. A static map here would be a picture of what they need.
      final maps = launcher();
      await open(
        tester,
        job: aJob().copyWith(
          location: const LatLng(latitude: 19.05, longitude: 72.83),
        ),
        launch: maps.launch,
      );
      await tester.tap(find.text('Directions'));
      await tester.pumpAndSettle();

      expect(maps.asked.single.$1.latitude, 19.05);
    });

    testWidgets('says so when nothing can open it', (tester) async {
      // The launcher simply returns false on a phone with nothing registered
      // for the URL, which is silent unless it is said out loud.
      await open(
        tester,
        job: aJob().copyWith(
          location: const LatLng(latitude: 19.05, longitude: 72.83),
        ),
        launch: launcher(opens: false).launch,
      );
      await tester.tap(find.text('Directions'));
      await tester.pumpAndSettle();

      expect(find.textContaining('No maps app'), findsOneWidget);
    });

    testWidgets('is not offered once the washer has arrived', (tester) async {
      // Directions to where you are standing is noise on a screen that is
      // otherwise a checklist.
      await open(
        tester,
        job: aJob(status: BookingStatus.washerArrived, line1: '12 Hill Road')
            .copyWith(
              location: const LatLng(latitude: 19.05, longitude: 72.83),
            ),
        launch: launcher().launch,
      );

      expect(find.text('Directions'), findsNothing);
    });

    testWidgets('is not offered when the job has no point yet', (tester) async {
      await open(tester, job: aJob(), launch: launcher().launch);

      expect(find.text('Directions'), findsNothing);
    });
  });
}
