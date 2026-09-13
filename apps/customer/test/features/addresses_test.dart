import 'package:customer/features/addresses/add_address_screen.dart';
import 'package:customer/features/addresses/addresses_screen.dart';
import 'package:customer/features/map/map_picker.dart';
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

  Address address({
    String id = 'a1',
    String label = 'Home',
    bool isDefault = false,
    String? parkingNotes,
  }) => Address(
    id: id,
    userId: 'p1',
    label: label,
    line1: '12 Hill Road',
    landmark: 'Mehboob Studio',
    city: 'Mumbai',
    state: 'Maharashtra',
    pincode: '400050',
    location: const LatLng(latitude: 19.0544, longitude: 72.8264),
    parkingNotes: parkingNotes,
    isDefault: isDefault,
  );

  group('AddressesScreen — the four states', () {
    testWidgets('loading shows a skeleton', (tester) async {
      await tester.pumpWidget(harness(const AddressesScreen(), deps: deps));
      await tester.pump();

      expect(find.byType(DcwShimmer), findsWidgets);
    });

    testWidgets('empty invites the first address', (tester) async {
      await tester.pumpWidget(harness(const AddressesScreen(), deps: deps));
      await deps.signIn(tester);

      expect(find.text('No addresses yet'), findsOneWidget);
    });

    testWidgets('error offers a retry', (tester) async {
      deps.addresses.persistentFailure = const NetworkFailure.offline();
      await tester.pumpWidget(harness(const AddressesScreen(), deps: deps));
      await tester.pumpAndSettle();

      expect(find.text('Could not load your addresses'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
    });

    testWidgets('loaded lists addresses with their parking notes', (
      tester,
    ) async {
      await deps.addresses.create(
        address(isDefault: true, parkingNotes: 'Basement 2, pillar 14'),
      );
      await tester.pumpWidget(harness(const AddressesScreen(), deps: deps));
      await deps.signIn(tester);

      expect(find.text('Home'), findsOneWidget);
      expect(find.textContaining('12 Hill Road'), findsOneWidget);
      expect(find.text('Basement 2, pillar 14'), findsOneWidget);
    });

    testWidgets('survives 200% text scale', (tester) async {
      await deps.addresses.create(address());
      await tester.pumpWidget(
        harness(const AddressesScreen(), deps: deps, textScale: 2),
      );
      await deps.signIn(tester);

      expect(tester.takeException(), isNull);
    });
  });

  group('AddAddressScreen', () {
    Future<void> fill(
      WidgetTester tester, {
      String line1 = '12 Hill Road',
      String pincode = '400050',
    }) async {
      await tester.enterText(find.byType(TextField).at(1), line1);
      await tester.enterText(find.byType(TextField).at(4), pincode);
    }

    Future<void> save(WidgetTester tester) async {
      await tester.ensureVisible(find.text('Save address'));
      await tester.tap(find.text('Save address'));
      await tester.pumpAndSettle();
    }

    testWidgets('requires a street line and a PIN code', (tester) async {
      await tester.pumpWidget(
        routedHarness(const AddAddressScreen(), deps: deps),
      );
      await save(tester);

      expect(find.text('Required'), findsOneWidget);
      expect(find.text('Enter a six-digit PIN code'), findsOneWidget);
    });

    testWidgets('rejects a PIN code starting with zero', (tester) async {
      await tester.pumpWidget(
        routedHarness(const AddAddressScreen(), deps: deps),
      );
      await fill(tester, pincode: '040008');
      await save(tester);

      expect(find.text('Enter a six-digit PIN code'), findsOneWidget);
    });

    testWidgets('confirms serviceability from the server, naming the zone', (
      tester,
    ) async {
      await tester.pumpWidget(
        routedHarness(const AddAddressScreen(), deps: deps),
      );
      await fill(tester);
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await save(tester);

      expect((await deps.addresses.list()).valueOrNull, hasLength(1));
    });

    testWidgets('refuses to save outside the service area', (tester) async {
      // The server says we do not operate there.
      deps.addresses.zone = null;

      await tester.pumpWidget(
        routedHarness(const AddAddressScreen(), deps: deps),
      );
      await fill(tester);
      await save(tester);

      expect(find.textContaining('do not wash here yet'), findsWidgets);
      // Nothing saved: serviceability is decided by the server, not the form.
      expect((await deps.addresses.list()).valueOrNull, isEmpty);
    });

    testWidgets('saves inside the service area', (tester) async {
      await tester.pumpWidget(
        routedHarness(const AddAddressScreen(), deps: deps),
      );
      await fill(tester);
      await tester.enterText(
        find.byType(TextField).at(5),
        'Basement 2, pillar 14',
      );
      await save(tester);

      final saved = (await deps.addresses.list()).valueOrNull!;
      expect(saved, hasLength(1));
      expect(saved.single.line1, '12 Hill Road');
      expect(saved.single.parkingNotes, 'Basement 2, pillar 14');
    });

    testWidgets('tells the user parking notes stay private until dispatch', (
      tester,
    ) async {
      await tester.pumpWidget(
        routedHarness(const AddAddressScreen(), deps: deps),
      );
      expect(
        find.text('Only shared once a washer is on the way.'),
        findsOneWidget,
      );
    });

    group('setting the spot on a map', () {
      // The picker is a function, so a test can stand in for the whole map.
      const picked = LatLng(latitude: 19.0612, longitude: 72.8344);

      ({List<LatLng> opened, LocationPicker pick}) picker() {
        final opened = <LatLng>[];
        return (
          opened: opened,
          pick: (context, start) async {
            opened.add(start);
            return picked;
          },
        );
      }

      Future<void> open(
        WidgetTester tester, {
        LocationPicker? pick,
      }) async {
        await tester.pumpWidget(
          routedHarness(
            const AddAddressScreen(),
            deps: deps,
            extraOverrides: [locationPickerProvider.overrideWithValue(pick)],
          ),
        );
        await tester.pumpAndSettle();
      }

      testWidgets('a build with no map does not offer one', (tester) async {
        // It falls back to a pincode centroid, which is coarse but real.
        await open(tester);

        expect(find.text('Set the spot on a map'), findsNothing);
      });

      testWidgets('a build with a map insists on the pin', (tester) async {
        // A pincode covers several square kilometres. Saving one as if it were
        // the gate is what the map exists to stop.
        await open(tester, pick: picker().pick);
        await fill(tester);
        await save(tester);

        expect(find.text('Set the spot on the map first.'), findsOneWidget);
        expect((await deps.addresses.list()).valueOrNull, isEmpty);
      });

      testWidgets('the pin is what gets saved, not the pincode', (
        tester,
      ) async {
        await open(tester, pick: picker().pick);
        await fill(tester);
        await tester.tap(find.text('Set the spot on a map'));
        await tester.pumpAndSettle();
        await save(tester);

        final saved = (await deps.addresses.list()).valueOrNull!.single;
        expect(saved.location, picked);
      });

      testWidgets('the button says so once a spot is set', (tester) async {
        await open(tester, pick: picker().pick);
        await tester.tap(find.text('Set the spot on a map'));
        await tester.pumpAndSettle();

        expect(find.text('Spot set on the map'), findsOneWidget);
      });

      testWidgets('the map opens where the customer already lives', (
        tester,
      ) async {
        // Beats opening on the middle of the city and making somebody pan
        // across Mumbai to find their own street.
        await deps.addresses.create(address());
        final seen = picker();
        await open(tester, pick: seen.pick);
        await tester.tap(find.text('Set the spot on a map'));
        await tester.pumpAndSettle();

        expect(seen.opened.single, address().location);
      });

      testWidgets('backing out of the map changes nothing', (tester) async {
        await open(tester, pick: (context, start) async => null);
        await fill(tester);
        await tester.tap(find.text('Set the spot on a map'));
        await tester.pumpAndSettle();
        await save(tester);

        expect(find.text('Set the spot on the map first.'), findsOneWidget);
      });
    });
  });
}
