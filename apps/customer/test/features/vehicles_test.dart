import 'package:customer/features/vehicles/add_vehicle_screen.dart';
import 'package:customer/features/vehicles/vehicles_screen.dart';
import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../harness.dart';

void main() {
  late TestDeps deps;

  setUp(() => deps = TestDeps(profile: completeProfile()));
  tearDown(() => deps.dispose());

  Vehicle vehicle({
    String id = 'v1',
    String make = 'Honda',
    String model = 'City',
    String registration = 'MH12AB1234',
    VehicleClass vehicleClass = VehicleClass.sedan,
    bool isDefault = false,
  }) => Vehicle(
    id: id,
    userId: 'p1',
    make: make,
    model: model,
    registrationNo: registration,
    vehicleClass: vehicleClass,
    isDefault: isDefault,
  );

  group('VehiclesScreen — the four states', () {
    testWidgets('loading shows a skeleton, never a bare spinner', (
      tester,
    ) async {
      await tester.pumpWidget(harness(const VehiclesScreen(), deps: deps));
      // A single frame: nothing has resolved yet.
      await tester.pump();

      expect(find.byType(DcwShimmer), findsWidgets);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('empty invites the first vehicle', (tester) async {
      await tester.pumpWidget(harness(const VehiclesScreen(), deps: deps));
      await deps.signIn(tester);

      expect(find.text('No vehicles yet'), findsOneWidget);
      expect(find.text('Add vehicle'), findsWidgets);
    });

    testWidgets('error offers a retry', (tester) async {
      // Persistent, not one-shot: the session arriving triggers a refetch,
      // which would consume a one-shot failure and let the screen recover
      // before the assertion runs.
      deps.vehicles.persistentFailure = const NetworkFailure.offline();
      await tester.pumpWidget(harness(const VehiclesScreen(), deps: deps));
      await tester.pumpAndSettle();

      expect(find.text('Could not load your vehicles'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
    });

    testWidgets('loaded lists the vehicles', (tester) async {
      await deps.vehicles.create(vehicle(isDefault: true));
      await deps.vehicles.create(
        vehicle(
          id: 'v2',
          make: 'Tata',
          model: 'Nexon',
          registration: 'MH01CD5678',
          vehicleClass: VehicleClass.suv,
        ),
      );

      await tester.pumpWidget(harness(const VehiclesScreen(), deps: deps));
      await deps.signIn(tester);

      expect(find.byType(DcwVehicleCard), findsNWidgets(2));
      expect(find.text('Honda City'), findsOneWidget);
      // Formatted the way it is written on the car.
      expect(find.text('MH 12 AB 1234'), findsOneWidget);
      expect(find.text('Default'), findsOneWidget);
    });

    testWidgets('survives 200% text scale', (tester) async {
      await deps.vehicles.create(vehicle());
      await tester.pumpWidget(
        harness(const VehiclesScreen(), deps: deps, textScale: 2),
      );
      await deps.signIn(tester);

      expect(tester.takeException(), isNull);
    });
  });

  group('AddVehicleScreen', () {
    /// Fills the three required fields.
    Future<void> fillRequired(
      WidgetTester tester, {
      String make = 'Honda',
      String model = 'City',
      String registration = 'MH12AB1234',
    }) async {
      await tester.enterText(find.byType(TextField).at(0), make);
      await tester.enterText(find.byType(TextField).at(1), model);
      await tester.enterText(find.byType(TextField).at(2), registration);
    }

    Future<void> save(WidgetTester tester) async {
      await tester.ensureVisible(find.text('Save vehicle'));
      await tester.tap(find.text('Save vehicle'));
      await tester.pumpAndSettle();
    }

    testWidgets('requires make, model and a valid plate', (tester) async {
      await tester.pumpWidget(
        routedHarness(const AddVehicleScreen(), deps: deps),
      );
      await save(tester);

      expect(find.text('Required'), findsNWidgets(2));
      expect(
        find.text('Use the format MH12AB1234 or 22BH1234A'),
        findsOneWidget,
      );
    });

    testWidgets('rejects a malformed plate', (tester) async {
      await tester.pumpWidget(
        routedHarness(const AddVehicleScreen(), deps: deps),
      );
      await fillRequired(tester, registration: 'ABCD');
      await save(tester);

      expect(
        find.text('Use the format MH12AB1234 or 22BH1234A'),
        findsOneWidget,
      );
      expect((await deps.vehicles.list()).valueOrNull, isEmpty);
    });

    testWidgets('accepts the Bharat series', (tester) async {
      await tester.pumpWidget(
        routedHarness(const AddVehicleScreen(), deps: deps),
      );
      await fillRequired(
        tester,
        make: 'Tata',
        model: 'Nexon',
        registration: '22BH1234A',
      );
      await save(tester);

      final saved = (await deps.vehicles.list()).valueOrNull!;
      expect(saved.single.registrationNo, '22BH1234A');
    });

    testWidgets('normalises a spaced lower-case plate before saving', (
      tester,
    ) async {
      await tester.pumpWidget(
        routedHarness(const AddVehicleScreen(), deps: deps),
      );
      await fillRequired(tester, registration: 'mh 12 ab 1234');
      await save(tester);

      // What reaches the database must satisfy its CHECK constraint.
      final saved = (await deps.vehicles.list()).valueOrNull!;
      expect(saved.single.registrationNo, 'MH12AB1234');
    });

    testWidgets('the vehicle class is a deliberate choice, and it sticks', (
      tester,
    ) async {
      await tester.pumpWidget(
        routedHarness(const AddVehicleScreen(), deps: deps),
      );
      await fillRequired(tester, make: 'Mahindra', model: 'XUV700');

      // Scrolled into view first: the chips sit below the fold on a phone.
      await tester.ensureVisible(find.text('SUV'));
      await tester.tap(find.text('SUV'));
      await tester.pump();
      await save(tester);

      final saved = (await deps.vehicles.list()).valueOrNull!;
      expect(saved.single.vehicleClass, VehicleClass.suv);
    });

    testWidgets('reports a duplicate rather than failing silently', (
      tester,
    ) async {
      deps.vehicles.nextFailure = const ConflictFailure.slotFull();
      await tester.pumpWidget(
        routedHarness(const AddVehicleScreen(), deps: deps),
      );
      await fillRequired(tester);
      await save(tester);

      expect(find.textContaining('already added'), findsOneWidget);
    });

    testWidgets('survives 200% text scale', (tester) async {
      await tester.pumpWidget(
        routedHarness(const AddVehicleScreen(), deps: deps),
      );
      expect(tester.takeException(), isNull);
    });
  });
}
