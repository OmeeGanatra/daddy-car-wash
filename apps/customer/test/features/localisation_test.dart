import 'package:customer/features/bookings/bookings_screen.dart';
import 'package:customer/features/bookings/tracking_screen.dart';
import 'package:customer/features/onboarding/onboarding_screen.dart';
import 'package:customer/features/settings/language_screen.dart';
import 'package:customer/features/settings/locale_controller.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../harness.dart';
import 'tracking_test.dart' show booking;

void main() {
  late TestDeps deps;

  tearDown(() async {
    await deps.tracking.dispose();
    deps.dispose();
  });

  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    required Locale locale,
    bool signIn = true,
  }) async {
    deps = TestDeps(profile: completeProfile());
    await tester.pumpWidget(harness(child, deps: deps, locale: locale));
    if (signIn) await deps.signIn(tester);
    await tester.pumpAndSettle();
  }

  group('Hindi', () {
    testWidgets('renders tracking, ETA and distance included', (tester) async {
      // Every sentence on this screen was an English literal while the
      // catalogue sat beside it fully translated. A screen can hold a complete
      // catalogue and use none of it, and only switching the locale shows it.
      deps = TestDeps(profile: completeProfile());
      deps.bookings.seed(booking());
      deps.tracking.seed(
        'b1',
        WasherPosition(
          location: const LatLng(latitude: 19.05, longitude: 72.85),
          recordedAt: DateTime.now().toUtc(),
          distanceMetres: 1500,
          destination: const LatLng(latitude: 19.06, longitude: 72.86),
        ),
      );
      await tester.pumpWidget(
        harness(
          const TrackingScreen(bookingId: 'b1'),
          deps: deps,
          locale: const Locale('hi'),
        ),
      );
      await deps.signIn(tester);
      await tester.pumpAndSettle();

      expect(find.text('लगभग 5 मिनट दूर'), findsOneWidget);
      expect(find.text('1.5 किमी दूर'), findsOneWidget);
      expect(find.textContaining('minutes away'), findsNothing);
    });

    testWidgets('renders the onboarding carousel', (tester) async {
      await pump(
        tester,
        const OnboardingScreen(),
        locale: const Locale('hi'),
        signIn: false,
      );

      expect(find.text('हम आपकी कार तक आते हैं'), findsOneWidget);
      expect(find.text('शुरू करें'), findsNothing);
      expect(find.text('We come to your car'), findsNothing);
    });

    testWidgets('renders a booking status, which lived on the model', (
      tester,
    ) async {
      // Booking.statusLabel was a switch of English sentences on a model
      // shared with the washer app and the ops console, where no catalogue
      // reaches. It rendered on four screens, this one included.
      deps = TestDeps(profile: completeProfile());
      deps.bookings.seed(booking());
      await tester.pumpWidget(
        harness(
          const BookingsScreen(),
          deps: deps,
          locale: const Locale('hi'),
        ),
      );
      await deps.signIn(tester);
      await tester.pumpAndSettle();

      expect(find.text('रास्ते में'), findsOneWidget);
      expect(find.text('On the way'), findsNothing);
    });

    testWidgets('renders an empty state', (tester) async {
      await pump(
        tester,
        const BookingsScreen(),
        locale: const Locale('hi'),
      );

      expect(find.text('आपकी बुकिंग'), findsOneWidget);
      expect(find.text('अभी कोई बुकिंग नहीं'), findsOneWidget);
      expect(find.text('No bookings yet'), findsNothing);
    });
  });

  group('the language picker', () {
    testWidgets('offers matching the phone first, and names each language in '
        'itself', (tester) async {
      // "Hindi" written in English means nothing to somebody who only reads
      // Hindi — exactly the person this screen exists for.
      await pump(
        tester,
        const LanguageScreen(),
        locale: const Locale('en'),
        signIn: false,
      );

      expect(find.text('Match my phone'), findsOneWidget);
      expect(find.text('English'), findsOneWidget);
      expect(find.text('हिन्दी'), findsOneWidget);
    });

    testWidgets('choosing Hindi changes the app', (tester) async {
      deps = TestDeps(profile: completeProfile());
      await tester.pumpWidget(
        harness(const _LocaleProbe(), deps: deps),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('हिन्दी'));
      await tester.pumpAndSettle();

      expect(
        deps.container.read(localeProvider)?.languageCode,
        'hi',
      );
    });
  });

  group('English', () {
    testWidgets('is what a device with no Hindi gets', (tester) async {
      await pump(tester, const BookingsScreen(), locale: const Locale('en'));

      expect(find.text('Your bookings'), findsOneWidget);
      expect(find.text('No bookings yet'), findsOneWidget);
    });

    testWidgets('is the fallback for a language we do not have', (
      tester,
    ) async {
      // A phone set to Tamil gets English rather than a crash or a blank
      // screen, because en is first in supportedLocales.
      await pump(tester, const BookingsScreen(), locale: const Locale('ta'));
      expect(find.text('Your bookings'), findsOneWidget);
    });
  });
}

/// Renders the picker and nothing else, so the tap has one target.
class _LocaleProbe extends StatelessWidget {
  const _LocaleProbe();

  @override
  Widget build(BuildContext context) => const LanguageScreen();
}
