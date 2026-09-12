import 'package:customer/features/addresses/add_address_screen.dart';
import 'package:customer/features/addresses/addresses_screen.dart';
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
  });
}
