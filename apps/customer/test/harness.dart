import 'package:customer/router/app_router.dart';
import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
// Riverpod 3 moved Override out of the main barrel.
import 'package:riverpod/misc.dart' show Override;

/// Everything a screen needs, faked.
class TestDeps {
  TestDeps({Profile? profile})
    : auth = FakeAuthService(),
      profiles = FakeProfileRepository(initial: profile),
      addresses = FakeAddressRepository(),
      vehicles = FakeVehicleRepository();

  final FakeAuthService auth;
  final FakeProfileRepository profiles;
  final FakeAddressRepository addresses;
  final FakeVehicleRepository vehicles;

  /// Shared between the test body and the widget tree, so a test can drive a
  /// controller directly rather than clicking through the screen that
  /// normally would — which keeps one screen's test from depending on
  /// another's routing.
  late final ProviderContainer container = ProviderContainer(
    overrides: overrides,
  );

  static const config = DcwConfig(
    flavor: DcwFlavor.dev,
    supabaseUrl: 'http://localhost:54321',
    supabasePublishableKey: 'test',
    firebaseProjectId: 'test',
  );

  List<Override> get overrides => [
    configProvider.overrideWithValue(config),
    authServiceProvider.overrideWithValue(auth),
    profileRepositoryProvider.overrideWithValue(profiles),
    addressRepositoryProvider.overrideWithValue(addresses),
    vehicleRepositoryProvider.overrideWithValue(vehicles),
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
    container.listen(authStateProvider, (_, _) {});

    // Two cycles, not one. The first lets the auth stream reach
    // authStateProvider; the second lets every provider that watches it
    // re-run and complete its own fetch.
    await tester.pumpAndSettle();
    await tester.pumpAndSettle();
  }

  void dispose() {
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
}) {
  return UncontrolledProviderScope(
    container: deps.container,
    child: MaterialApp(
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
    container: deps.container,
    child: MaterialApp.router(
      theme: DcwTheme.light(),
      routerConfig: router,
    ),
  );
}
