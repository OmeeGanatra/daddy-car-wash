import 'package:customer/features/addresses/addresses_screen.dart';
import 'package:customer/features/vehicles/vehicles_screen.dart';
import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../harness.dart';

/// Removing an address or a car.
///
/// Both repositories had softDelete implemented and nothing called it, so the
/// lists could be added to and never pruned — they filled up with sold cars
/// and old flats that the booking funnel then made you scroll past.
void main() {
  late TestDeps deps;

  tearDown(() async {
    await deps.tracking.dispose();
    deps.dispose();
  });

  const address = Address(
    id: 'a1',
    userId: 'u1',
    label: 'Home',
    line1: '12 Hill Road',
    city: 'Mumbai',
    state: 'MH',
    pincode: '400050',
    location: LatLng(latitude: 19.05, longitude: 72.83),
  );

  const vehicle = Vehicle(
    id: 'v1',
    userId: 'u1',
    make: 'Honda',
    model: 'City',
    registrationNo: 'MH01AB1234',
    vehicleClass: VehicleClass.sedan,
  );

  Future<void> openAddresses(WidgetTester tester) async {
    deps = TestDeps(profile: completeProfile());
    await deps.addresses.create(address);
    await tester.pumpWidget(harness(const AddressesScreen(), deps: deps));
    await deps.signIn(tester);
    await tester.pumpAndSettle();
  }

  Future<void> openVehicles(WidgetTester tester) async {
    deps = TestDeps(profile: completeProfile());
    await deps.vehicles.create(vehicle);
    await tester.pumpWidget(harness(const VehiclesScreen(), deps: deps));
    await deps.signIn(tester);
    await tester.pumpAndSettle();
  }

  Future<void> tapRemove(WidgetTester tester) async {
    await tester.tap(find.byIcon(Icons.delete_outline_rounded));
    await tester.pumpAndSettle();
  }

  group('addresses', () {
    testWidgets('asks before removing', (tester) async {
      // Not a swipe: a swipe that deletes is a swipe somebody makes by
      // accident while scrolling a list.
      await openAddresses(tester);
      await tapRemove(tester);

      expect(find.text('Remove this address?'), findsOneWidget);
      expect(find.text('Keep it'), findsOneWidget);
      expect(find.text('12 Hill Road, Mumbai, 400050'), findsOneWidget);
    });

    testWidgets('keeping it changes nothing', (tester) async {
      await openAddresses(tester);
      await tapRemove(tester);
      await tester.tap(find.text('Keep it'));
      await tester.pumpAndSettle();

      expect(find.text('Home'), findsOneWidget);
    });

    testWidgets('removing it takes it off the list', (tester) async {
      await openAddresses(tester);
      await tapRemove(tester);
      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();

      expect(find.text('Home'), findsNothing);
      expect(find.text('No addresses yet'), findsOneWidget);
    });

    testWidgets('a live booking refuses, and says what to do about it', (
      tester,
    ) async {
      // The one refusal in this app a customer can clear themselves. The
      // server enforces it with a trigger; this is the app explaining it.
      await openAddresses(tester);
      deps.addresses.nextFailure = const ConflictFailure.inUse();
      await tapRemove(tester);
      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();

      expect(find.textContaining('has not finished'), findsOneWidget);
      expect(find.text('Remove'), findsOneWidget);
    });

    testWidgets('a refusal leaves the address where it was', (tester) async {
      await openAddresses(tester);
      deps.addresses.nextFailure = const ConflictFailure.inUse();
      await tapRemove(tester);
      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keep it'));
      await tester.pumpAndSettle();

      expect(find.text('Home'), findsOneWidget);
    });
  });

  group('vehicles', () {
    testWidgets('asks before removing', (tester) async {
      await openVehicles(tester);
      await tapRemove(tester);

      expect(find.text('Remove this car?'), findsOneWidget);
    });

    testWidgets('removing it takes it off the list', (tester) async {
      await openVehicles(tester);
      await tapRemove(tester);
      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Honda City'), findsNothing);
    });

    testWidgets('a car being washed cannot be removed', (tester) async {
      await openVehicles(tester);
      deps.vehicles.nextFailure = const ConflictFailure.inUse();
      await tapRemove(tester);
      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();

      expect(find.textContaining('has not finished'), findsOneWidget);
    });
  });

  testWidgets('the sheet survives 200% text scale, refusal included', (
    tester,
  ) async {
    // It overflowed the first time: the sheet was a fixed-height Column, and
    // the refusal adds a line. A sheet that breaks when somebody has large
    // text set is a sheet that breaks for the people most likely to be using
    // large text.
    deps = TestDeps(profile: completeProfile());
    await deps.addresses.create(address);
    await tester.pumpWidget(
      harness(const AddressesScreen(), deps: deps, textScale: 2),
    );
    await deps.signIn(tester);
    await tester.pumpAndSettle();

    deps.addresses.nextFailure = const ConflictFailure.inUse();
    await tapRemove(tester);
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
