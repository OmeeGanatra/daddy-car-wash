import 'package:customer/features/auth/otp_screen.dart';
import 'package:customer/features/auth/phone_screen.dart';
import 'package:customer/features/auth/profile_screen.dart';
import 'package:customer/router/routes.dart';
import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../harness.dart';

void main() {
  late TestDeps deps;

  setUp(() => deps = TestDeps());
  tearDown(() => deps.dispose());

  group('PhoneScreen', () {
    testWidgets('renders the entry state', (tester) async {
      await tester.pumpWidget(harness(const PhoneScreen(), deps: deps));
      expect(find.text('What is your number?'), findsOneWidget);
      expect(find.text('+91'), findsOneWidget);
      expect(find.text('Send code'), findsOneWidget);
    });

    testWidgets('rejects a number that is not an Indian mobile', (
      tester,
    ) async {
      await tester.pumpWidget(harness(const PhoneScreen(), deps: deps));
      await tester.enterText(find.byType(TextField), '12345');
      await tester.tap(find.text('Send code'));
      await tester.pump();

      expect(find.text('Enter a valid Indian mobile number'), findsOneWidget);
      // Nothing was sent, so the user has not spent an attempt.
      expect(deps.auth.issued, isEmpty);
    });

    testWidgets('rejects a landline-style leading digit', (tester) async {
      await tester.pumpWidget(harness(const PhoneScreen(), deps: deps));
      await tester.enterText(find.byType(TextField), '1234567890');
      await tester.tap(find.text('Send code'));
      await tester.pump();

      expect(find.text('Enter a valid Indian mobile number'), findsOneWidget);
    });

    testWidgets('sends a code and moves on for a valid number', (tester) async {
      await tester.pumpWidget(
        routedHarness(
          const PhoneScreen(),
          deps: deps,
          stubDestinations: {Routes.otp: 'otp step'},
        ),
      );
      await tester.enterText(find.byType(TextField), '9876543210');
      await tester.tap(find.text('Send code'));
      await tester.pumpAndSettle();

      expect(deps.auth.issued, hasLength(1));
      expect(deps.auth.issued.single.phone, '+919876543210');
      // And it actually navigates, rather than silently succeeding in place.
      expect(find.text('otp step'), findsOneWidget);
    });

    testWidgets('surfaces a network failure in language a user understands', (
      tester,
    ) async {
      deps.auth.nextSendFailure = const NetworkFailure.offline();
      await tester.pumpWidget(harness(const PhoneScreen(), deps: deps));
      await tester.enterText(find.byType(TextField), '9876543210');
      await tester.tap(find.text('Send code'));
      await tester.pumpAndSettle();

      expect(find.textContaining('No connection'), findsOneWidget);
    });

    testWidgets('survives 200% text scale', (tester) async {
      await tester.pumpWidget(
        harness(const PhoneScreen(), deps: deps, textScale: 2),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('renders in dark theme', (tester) async {
      await tester.pumpWidget(
        harness(const PhoneScreen(), deps: deps, brightness: Brightness.dark),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('OtpScreen', () {
    /// Puts a challenge in flight without going through the phone screen, so
    /// this group tests the OTP screen rather than the one before it.
    Future<void> reachOtpStep(WidgetTester tester) async {
      await deps.container
          .read(authControllerProvider.notifier)
          .sendCode('9876543210');
      await tester.pumpWidget(harness(const OtpScreen(), deps: deps));
      await tester.pumpAndSettle();
    }

    testWidgets('shows six boxes and the number it was sent to', (
      tester,
    ) async {
      await reachOtpStep(tester);
      expect(find.byType(DcwOtpField), findsOneWidget);
      expect(find.textContaining('+919876543210'), findsOneWidget);
    });

    testWidgets('a wrong code reports how many attempts remain', (
      tester,
    ) async {
      await reachOtpStep(tester);
      await tester.enterText(find.byType(TextField), '000000');
      await tester.pumpAndSettle();

      // Telling the user what is left beats a bare "incorrect".
      expect(find.textContaining('attempts left'), findsOneWidget);
    });

    testWidgets('a correct code signs the user in', (tester) async {
      await reachOtpStep(tester);
      await tester.enterText(find.byType(TextField), '123456');
      await tester.pumpAndSettle();

      expect(deps.auth.currentUser, isNotNull);
      expect(deps.auth.currentUser!.phone, '+919876543210');
    });

    testWidgets('survives 200% text scale', (tester) async {
      await reachOtpStep(tester);
      await tester.pumpWidget(
        harness(const OtpScreen(), deps: deps, textScale: 2),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('ProfileScreen', () {
    testWidgets(
      'says so when the session has gone, rather than doing nothing',
      (tester) async {
        await tester.pumpWidget(harness(const ProfileScreen(), deps: deps));
        await tester.enterText(find.byType(TextField).first, 'Asha Menon');
        await tester.tap(find.text('Continue'));
        await tester.pump();

        expect(find.textContaining('session expired'), findsOneWidget);
      },
    );

    testWidgets('refuses an empty name', (tester) async {
      await tester.pumpWidget(harness(const ProfileScreen(), deps: deps));
      await tester.tap(find.text('Continue'));
      await tester.pump();

      expect(find.text('Please enter your name'), findsOneWidget);
    });

    testWidgets('refuses a name containing digits', (tester) async {
      await tester.pumpWidget(harness(const ProfileScreen(), deps: deps));
      await tester.enterText(find.byType(TextField).first, 'User123');
      await tester.tap(find.text('Continue'));
      await tester.pump();

      expect(find.text('Please enter your name'), findsOneWidget);
    });

    testWidgets('reports a save failure without losing what was typed', (
      tester,
    ) async {
      // Sign in first, so the screen has a user to attach the profile to.
      final challenge = (await deps.auth.sendOtp('+919876543210')).valueOrNull!;
      await deps.auth.verifyOtp(challenge, '123456');

      await tester.pumpWidget(harness(const ProfileScreen(), deps: deps));
      // Lets the auth stream reach the provider the screen is watching.
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'Asha Menon');

      // Targeted at create specifically: a shared hook would be consumed by
      // myProfileProvider's own fetch before the screen ever calls create.
      deps.profiles.nextCreateFailure = const NetworkFailure.offline();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(find.textContaining('No connection'), findsOneWidget);
      // The name is still in the field; the user should not have to retype it.
      // Asserted on the controller rather than by finding text, since the
      // label and the editable both render it.
      final field = tester.widget<TextField>(find.byType(TextField).first);
      expect(field.controller?.text, 'Asha Menon');
    });
  });
}
