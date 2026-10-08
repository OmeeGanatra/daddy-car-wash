// Riverpod 3 moved Override out of the main barrel.
import 'package:customer/router/app_router.dart';
import 'package:customer/src/l10n/app_strings.dart';
import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod/misc.dart' show Override;

/// Everything a screen needs, faked.
class TestDeps {
  TestDeps({Profile? profile})
    : auth = FakeAuthService(),
      profiles = FakeProfileRepository(initial: profile),
      addresses = FakeAddressRepository(),
      vehicles = FakeVehicleRepository(),
      bookings = FakeBookingRepository(),
      tracking = FakeTrackingRepository(),
      push = NoopPushService(),
      notifications = FakeNotificationRepository(),
      support = FakeSupportRepository(),
      payments = FakePaymentRepository(),
      location = FakeLocationSource();

  final FakeAuthService auth;
  final FakeProfileRepository profiles;
  final FakeAddressRepository addresses;
  final FakeVehicleRepository vehicles;
  final FakeBookingRepository bookings;
  final FakeTrackingRepository tracking;
  final NoopPushService push;
  final FakeNotificationRepository notifications;
  final FakeSupportRepository support;
  final FakePaymentRepository payments;

  /// The customer app reads a fix to centre the map picker. Without an
  /// override the real Geolocator answers, which in a test means a platform
  /// channel that is not there.
  final FakeLocationSource location;

  /// Shared between the test body and the widget tree, so a test can drive a
  /// controller directly rather than clicking through the screen that
  /// normally would — which keeps one screen's test from depending on
  /// another's routing.
  late final ProviderContainer container = ProviderContainer(
    overrides: overrides,
  );

  ProviderContainer? _extended;

  /// The same fakes, plus overrides a single test needs.
  ///
  /// Cached, because a container rebuilt on every pump would lose the state
  /// the test just set up in it.
  ProviderContainer containerWith(List<Override> extra) {
    if (extra.isEmpty) return container;
    return _extended ??= ProviderContainer(overrides: [...overrides, ...extra]);
  }

  static const config = DcwConfig(
    flavor: DcwFlavor.dev,
    supabaseUrl: 'http://localhost:54321',
    supabasePublishableKey: 'test',
    firebaseProjectId: 'test',
    // No map token: the tracking screen's textual fallback is what most tests
    // exercise, and a real map needs platform channels a widget test has not
    // got. The map's own behaviour is tested through its builder seam.
    mapboxPublicToken: '',
    // Dev builds sign in as a seeded profile and never start Firebase.
    firebaseIosApiKey: '',
    firebaseAndroidApiKey: '',
    firebaseWebApiKey: '',
  );

  List<Override> get overrides => [
    configProvider.overrideWithValue(config),
    authServiceProvider.overrideWithValue(auth),
    profileRepositoryProvider.overrideWithValue(profiles),
    addressRepositoryProvider.overrideWithValue(addresses),
    vehicleRepositoryProvider.overrideWithValue(vehicles),
    bookingRepositoryProvider.overrideWithValue(bookings),
    trackingRepositoryProvider.overrideWithValue(tracking),
    pushServiceProvider.overrideWithValue(push),
    notificationRepositoryProvider.overrideWithValue(notifications),
    supportRepositoryProvider.overrideWithValue(support),
    paymentRepositoryProvider.overrideWithValue(payments),
    locationSourceProvider.overrideWithValue(location),
    PushRegistrar.appNameProvider.overrideWithValue('customer'),
  ];

  /// Signs in and waits for the session to reach the providers.
  ///
  /// The explicit listen matters: without a subscriber, authStateProvider is
  /// not kept alive between reads, and a provider that watches it evaluates
  /// against a null session — which silently short-circuits the repository
  /// calls a test is trying to exercise.
  Future<void> signIn(
    WidgetTester tester, {
    String phone = '+919876543210',
  }) async {
    final challenge = (await auth.sendOtp(phone)).valueOrNull!;
    await auth.verifyOtp(challenge, '123456');

    // Keeping the stage subscribed transitively warms every provider it
    // depends on. Without a subscriber they are recreated on each read, and a
    // freshly created FutureProvider is always loading.
    container
      ..listen(authStateProvider, (_, _) {})
      ..listen(sessionStageProvider, (_, _) {});

    // Pump until the session actually resolves rather than guessing how many
    // settle cycles the provider graph needs. Each layer — auth, then profile,
    // then the rest — takes its own turn.
    for (var i = 0; i < 10; i++) {
      await tester.pumpAndSettle();
      final current = container.read(sessionStageProvider);
      // signedOut counts as unresolved here: the whole point of this helper
      // is to land on a signed-IN stage.
      if (current != SessionStage.resolving &&
          current != SessionStage.signedOut) {
        return;
      }
    }
    throw StateError(
      'Session never resolved: still ${container.read(sessionStageProvider)}',
    );
  }

  void dispose() {
    _extended?.dispose();
    container.dispose();
    auth.dispose();
  }
}

/// Wraps [child] in the real theme and a scope of fakes.
///
/// Uses the production theme so a test exercises the same tokens users see,
/// rather than Flutter's defaults.
Widget harness(
  Widget child, {
  required TestDeps deps,
  Brightness brightness = Brightness.light,
  double textScale = 1.0,
  Locale locale = const Locale('en'),
  List<Override> extraOverrides = const [],
}) {
  return UncontrolledProviderScope(
    container: deps.containerWith(extraOverrides),
    child: MaterialApp(
      // The real delegates, so a test asserting "No bookings yet" is
      // asserting what the catalogue says rather than a literal that has
      // drifted from it.
      localizationsDelegates: const [
        AppStrings.delegate,
        DcwStrings.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        // The real app carries this too. Without it a Hindi test warns that
        // the locale is unsupported, which is a warning about the test rather
        // than about the app.
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('en'), Locale('hi')],
      locale: locale,
      theme: brightness == Brightness.light
          ? DcwTheme.light()
          : DcwTheme.dark(),
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
        child: child,
      ),
    ),
  );
}

/// A profile that has completed sign-up.
Profile completeProfile() => const Profile(
  id: 'p1',
  firebaseUid: 'fb_test_0000000000000000',
  phone: '+919876543210',
  role: UserRole.customer,
  fullName: 'Asha Menon',
);

/// Marks onboarding as already seen, for tests that start past it.
Override onboardingSeen() =>
    hasSeenOnboardingProvider.overrideWith(_SeenOnboarding.new);

class _SeenOnboarding extends HasSeenOnboarding {
  @override
  bool build() => true;
}

/// Wraps [child] in a real router, for screens that navigate.
///
/// Destinations are stubs: this exercises that the screen *navigates*, without
/// dragging the destination's own dependencies into the test.
Widget routedHarness(
  Widget child, {
  required TestDeps deps,
  Map<String, String> stubDestinations = const {},
  Locale locale = const Locale('en'),
  List<Override> extraOverrides = const [],
}) {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (context, state) => child),
      for (final entry in stubDestinations.entries)
        GoRoute(
          path: entry.key,
          builder: (context, state) => Scaffold(
            body: Center(child: Text(entry.value)),
          ),
        ),
    ],
  );

  return UncontrolledProviderScope(
    container: deps.containerWith(extraOverrides),
    child: MaterialApp.router(
      // The real delegates, so a test asserting "No bookings yet" is
      // asserting what the catalogue says rather than a literal that has
      // drifted from it.
      localizationsDelegates: const [
        AppStrings.delegate,
        DcwStrings.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        // The real app carries this too. Without it a Hindi test warns that
        // the locale is unsupported, which is a warning about the test rather
        // than about the app.
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('en'), Locale('hi')],
      locale: locale,
      theme: DcwTheme.light(),
      routerConfig: router,
    ),
  );
}
