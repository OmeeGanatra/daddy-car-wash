// Riverpod 3 moved Override out of the main barrel.
import 'dart:async';
import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod/misc.dart' show Override;
import 'package:washer/features/jobs/camera_source.dart';
import 'package:washer/features/jobs/location_source.dart';
import 'package:washer/features/outbox/outbox_controller.dart';
import 'package:washer/src/l10n/app_strings.dart';

/// Everything a screen needs, faked.
class TestDeps {
  TestDeps({Profile? profile, WasherProfile? washer, this.retryInterval})
    : auth = FakeAuthService(),
      profiles = FakeProfileRepository(initial: profile),
      addresses = FakeAddressRepository(),
      vehicles = FakeVehicleRepository(),
      bookings = FakeBookingRepository(),
      washers = FakeWasherRepository(profile: washer),
      jobs = FakeWasherJobRepository(),
      camera = FakeCameraSource(),
      outbox = InMemoryOutboxStore(),
      tracking = FakeTrackingRepository(),
      location = FakeLocationSource(),
      push = NoopPushService(),
      notifications = FakeNotificationRepository(),
      earnings = FakeEarningsRepository();

  final FakeAuthService auth;
  final FakeProfileRepository profiles;
  final FakeAddressRepository addresses;
  final FakeVehicleRepository vehicles;
  final FakeBookingRepository bookings;
  final FakeWasherRepository washers;
  final FakeWasherJobRepository jobs;
  final FakeCameraSource camera;

  /// The outbox's storage, so a test can inspect what is still queued.
  final InMemoryOutboxStore outbox;

  /// How long the outbox waits before retrying, or null for never.
  final Duration? retryInterval;

  final FakeTrackingRepository tracking;
  final NoopPushService push;
  final FakeNotificationRepository notifications;
  final FakeEarningsRepository earnings;
  final FakeLocationSource location;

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
    // No map token: the tracking screen's textual fallback is what most tests
    // exercise, and a real map needs platform channels a widget test has not
    // got. The map's own behaviour is tested through its builder seam.
    mapboxPublicToken: '',
  );

  List<Override> get overrides => [
    configProvider.overrideWithValue(config),
    authServiceProvider.overrideWithValue(auth),
    profileRepositoryProvider.overrideWithValue(profiles),
    addressRepositoryProvider.overrideWithValue(addresses),
    vehicleRepositoryProvider.overrideWithValue(vehicles),
    bookingRepositoryProvider.overrideWithValue(bookings),
    washerRepositoryProvider.overrideWithValue(washers),
    washerJobRepositoryProvider.overrideWithValue(jobs),
    cameraSourceProvider.overrideWithValue(camera),
    outboxStoreProvider.overrideWith((ref) async => outbox),
    trackingRepositoryProvider.overrideWithValue(tracking),
    pushServiceProvider.overrideWithValue(push),
    notificationRepositoryProvider.overrideWithValue(notifications),
    earningsRepositoryProvider.overrideWithValue(earnings),
    PushRegistrar.appNameProvider.overrideWithValue('washer'),
    locationSourceProvider.overrideWithValue(location),
    // No background retry by default: a test that deliberately leaves work
    // queued would otherwise end with a timer pending, which the test binding
    // treats as a leak. The retry is exercised on its own terms in
    // offline_test.dart.
    outboxRetryIntervalProvider.overrideWithValue(retryInterval),
  ];

  /// Signs in and waits for the session to reach the providers.
  ///
  /// The explicit listen matters: without a subscriber, authStateProvider is
  /// not kept alive between reads, and a provider that watches it evaluates
  /// against a null session — which silently short-circuits the repository
  /// calls a test is trying to exercise.
  /// Subscribes to the stage and settles, without signing in.
  ///
  /// Reading a stage cold creates its FutureProvider dependencies on the spot,
  /// and a freshly created one is always loading — so a cold read reports
  /// `resolving` no matter what the real answer is.
  Future<void> warm(WidgetTester tester) async {
    container.listen(washerStageProvider, (_, _) {});
    await tester.pumpAndSettle();
    await tester.pumpAndSettle();
  }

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
      ..listen(washerStageProvider, (_, _) {});

    // Pump until the session actually resolves rather than guessing how many
    // settle cycles the provider graph needs. Each layer — auth, then profile,
    // then the rest — takes its own turn.
    for (var i = 0; i < 10; i++) {
      await tester.pumpAndSettle();
      final current = container.read(washerStageProvider);
      // signedOut counts as unresolved here: the whole point of this helper
      // is to land on a signed-IN stage.
      if (current != WasherStage.resolving &&
          current != WasherStage.signedOut) {
        return;
      }
    }
    throw StateError(
      'Session never resolved: still ${container.read(washerStageProvider)}',
    );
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
  Locale locale = const Locale('en'),
}) {
  return UncontrolledProviderScope(
    container: deps.container,
    child: MaterialApp(
      // The real delegates, so a test asserting a label is asserting what the
      // catalogue says rather than a literal that has drifted from it.
      localizationsDelegates: const [
        AppStrings.delegate,
        DcwStrings.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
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

/// A washer cleared to take jobs.
WasherProfile activeWasher() => const WasherProfile(
  userId: 'p1',
  status: WasherStatus.active,
  supplyModel: SupplyModel.partner,
  kycStatus: KycStatus.verified,
  jobsCompleted: 42,
  ratingAvg: 4.7,
);

/// A washer in any state other than active.
WasherProfile washerWith(WasherStatus status) => WasherProfile(
  userId: 'p1',
  status: status,
  supplyModel: SupplyModel.partner,
  kycStatus: status == WasherStatus.active
      ? KycStatus.verified
      : KycStatus.pending,
);

/// Wraps [child] in a real router, for screens that navigate.
///
/// Destinations are stubs: this exercises that the screen *navigates*, without
/// dragging the destination's own dependencies into the test.
Widget routedHarness(
  Widget child, {
  required TestDeps deps,
  Map<String, String> stubDestinations = const {},
  Locale locale = const Locale('en'),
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
      // The real delegates, so a test asserting a label is asserting what the
      // catalogue says rather than a literal that has drifted from it.
      localizationsDelegates: const [
        AppStrings.delegate,
        DcwStrings.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('en'), Locale('hi')],
      locale: locale,
      theme: DcwTheme.light(),
      routerConfig: router,
    ),
  );
}

/// A camera that always produces the same one-pixel photograph.
///
/// Returns null when [refuse] is set, which is what a washer backing out of
/// the camera looks like — a case that must not count as a photo taken.
class FakeCameraSource implements CameraSource {
  bool refuse = false;
  int captures = 0;

  @override
  Future<List<int>?> capture() async {
    captures++;
    return refuse ? null : const [0xFF, 0xD8, 0xFF, 0xD9];
  }
}

/// A GPS that emits exactly what a test tells it to.
class FakeLocationSource implements LocationSource {
  final _fixes = StreamController<LocationFix>.broadcast();

  bool granted = true;
  bool wasAsked = false;
  int watchCount = 0;

  @override
  Future<bool> hasPermission() async => granted;

  @override
  Future<bool> requestPermission() async {
    wasAsked = true;
    return granted;
  }

  /// Whether a subscriber is currently listening.
  ///
  /// The GPS stopping is not observable from watchCount — that only says it
  /// started. This is what proves it was let go of.
  bool get isStreaming => _listeners > 0;
  int _listeners = 0;

  @override
  Stream<LocationFix> watch({int minimumDistanceMetres = 30}) {
    watchCount++;
    return _fixes.stream
        .transform(
          StreamTransformer<LocationFix, LocationFix>.fromHandlers(
            handleData: (fix, sink) => sink.add(fix),
          ),
        )
        .asBroadcastStream(
          onListen: (_) => _listeners++,
          onCancel: (_) => _listeners--,
        );
  }

  void emit(double latitude, double longitude) => _fixes.add(
    LocationFix(
      at: LatLng(latitude: latitude, longitude: longitude),
    ),
  );

  Future<void> dispose() => _fixes.close();
}
