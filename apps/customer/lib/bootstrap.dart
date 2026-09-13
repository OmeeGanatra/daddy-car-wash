import 'dart:async';
import 'dart:ui';
import 'package:customer/app.dart';
import 'package:customer/features/settings/locale_controller.dart';
import 'package:customer/router/app_router.dart';
import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Starts the app for a given [flavor].
///
/// The flavor arrives as an argument rather than being read from the
/// environment, so an entry point cannot be built against the wrong backend by
/// forgetting a --dart-define.
Future<void> bootstrap(DcwFlavor flavor) async {
  // Everything runs inside the guarded zone, binding initialisation included.
  // Initialising the binding in one zone and calling runApp in another makes
  // zone-specific configuration — which is to say our error handling — apply
  // inconsistently, and Flutter warns about exactly that.
  await runZonedGuarded(
    () => _run(flavor),
    (error, stack) {
      debugPrintStack(stackTrace: stack, label: error.toString());
    },
  );
}

Future<void> _run(DcwFlavor flavor) async {
  WidgetsFlutterBinding.ensureInitialized();

  final config = DcwConfig(
    flavor: flavor,
    supabaseUrl: const String.fromEnvironment('DCW_SUPABASE_URL'),
    supabasePublishableKey: const String.fromEnvironment(
      'DCW_SUPABASE_PUBLISHABLE_KEY',
    ),
    firebaseProjectId: const String.fromEnvironment('DCW_FIREBASE_PROJECT_ID'),
    mapboxPublicToken: const String.fromEnvironment('DCW_MAPBOX_PUBLIC_TOKEN'),
  );

  // Errors inside the framework and errors escaping our own async work reach
  // different places by default. Both are routed here so neither can be lost.
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    // Sentry is wired in once the DSN exists; see DECISIONS.md D033.
  };

  if (!config.isComplete) {
    // Fail visibly rather than at the first network call in front of a user.
    runApp(_MisconfiguredApp(config: config));
    return;
  }

  // The auth service is created first because the Supabase client needs its
  // token callback: Postgres validates the JWT and resolves RLS from its
  // `sub`. Firebase plugs into the same callback, so none of this wiring
  // changes when the real provider replaces the dev one.
  final authService = _authServiceFor(config);
  final preferences = await _preferences();
  final client = await DcwBackend.initialize(
    config,
    accessToken: () async => (await authService.idToken()).valueOrNull,
  );

  runApp(
    ProviderScope(
      overrides: [
        configProvider.overrideWithValue(config),
        // Catalogue rows follow the interface language rather than the
        // server's default, which is English.
        contentLanguageProvider.overrideWith(
          (ref) => ref.watch(contentLanguageOverrideProvider),
        ),
        supabaseClientProvider.overrideWithValue(client),
        authServiceProvider.overrideWithValue(authService),
        // Read before the first frame, not after it. The router redirects on
        // whatever this says at startup, so a value that arrives late shows a
        // returning customer the intro carousel and then snatches it away.
        hasSeenOnboardingProvider.overrideWith(
          () => HasSeenOnboarding(preferences),
        ),
        // Which app this is, so a device token is filed against the right
        // one. Both apps ship the same package; a token under the wrong
        // name sends a customer their washer's notifications.
        PushRegistrar.appNameProvider.overrideWithValue('customer'),
        // The language this device is pushed in follows the language it is
        // read in. Re-registered on every token, so changing it in the app
        // changes the next notification.
        PushRegistrar.localeProvider.overrideWith(
          (ref) =>
              ref.watch(localeProvider)?.languageCode ??
              PlatformDispatcher.instance.locale.languageCode,
        ),
      ],
      child: const CustomerApp(),
    ),
  );
}

/// Local storage, or null if the platform will not give it up.
///
/// Nothing here is worth failing a launch over: without it the app runs, the
/// carousel comes back on every start, and the language follows the phone.
Future<SharedPreferences?> _preferences() async {
  try {
    return await SharedPreferences.getInstance();
  } on Object {
    return null;
  }
}

/// Shown when a --dart-define is missing, naming which one.
class _MisconfiguredApp extends StatelessWidget {
  const _MisconfiguredApp({required this.config});

  final DcwConfig config;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Text(
              'Build is not configured.\n\n'
              'Missing: ${config.missingKeys.join(', ')}\n\n'
              'See the README for the full run command.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}

/// Which authentication provider a build uses.
///
/// Dev signs in as a seeded profile so the whole app is exercisable against a
/// real local database; without a token the client is `anon`, RLS hides
/// everything, and every screen renders its empty state. Staging and prod get
/// the fake until the Firebase console is initialised (D041), and the real
/// provider after that — a one-line change here.
AuthService _authServiceFor(DcwConfig config) {
  if (config.flavor == DcwFlavor.dev) {
    return LocalDevAuthService(
      flavor: config.flavor,
      firebaseUid: 'fb_seed_customer_00000001',
      phone: '+919876510001',
    );
  }
  return FakeAuthService();
}
