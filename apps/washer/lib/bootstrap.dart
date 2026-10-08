import 'dart:async';
import 'dart:ui';
import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:washer/app.dart';
import 'package:washer/features/outbox/device_outbox_store.dart';
import 'package:washer/features/outbox/outbox_controller.dart';
import 'package:washer/features/settings/locale_controller.dart';

/// Starts the washer app for a given [flavor].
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
    firebaseIosApiKey: const String.fromEnvironment('DCW_FIREBASE_IOS_API_KEY'),
    firebaseAndroidApiKey: const String.fromEnvironment(
      'DCW_FIREBASE_ANDROID_API_KEY',
    ),
    firebaseWebApiKey: const String.fromEnvironment('DCW_FIREBASE_WEB_API_KEY'),
  );

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    // Sentry is wired in once the DSN exists; see DECISIONS.md D033.
  };

  if (!config.isComplete) {
    runApp(_MisconfiguredApp(config: config));
    return;
  }

  // The auth service is created first because the backend client needs its
  // token callback: every request carries the caller's token, the API gateway
  // checks it, and row-level security resolves who they are from its `sub`.
  // Firebase and the dev provider plug into the same callback.
  final AuthService authService;
  final PushService? pushService;
  try {
    (auth: authService, push: pushService) = await _servicesFor(config);
  } on SignInUnavailable catch (error) {
    // A build that cannot sign anyone in says so, and why, on its first
    // screen, rather than on the first code somebody asks for.
    runApp(_MisconfiguredApp(config: config, problem: error.message));
    return;
  }
  final client = await DcwBackend.initialize(
    config,
    accessToken: () async => (await authService.idToken()).valueOrNull,
  );

  // Opened here rather than lazily inside the provider: a washer who is
  // already offline when the app starts must still find last shift's queued
  // work, and a store that fails to open should fail loudly at launch rather
  // than silently swallow the first photograph of the day.
  final outboxStore = await DeviceOutboxStore.open();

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
        // Dev keeps the default, which does nothing: there is no Firebase
        // project behind a local stack to push through.
        if (pushService != null)
          pushServiceProvider.overrideWithValue(pushService),
        // Which app this is, so a device token is filed against the right
        // one. Both apps ship the same package; a token under the wrong
        // name sends a customer their washer's notifications.
        PushRegistrar.appNameProvider.overrideWithValue('washer'),
        // The language this device is pushed in follows the language it is
        // read in. Re-registered on every token, so changing it in the app
        // changes the next notification.
        PushRegistrar.localeProvider.overrideWith(
          (ref) =>
              ref.watch(localeProvider)?.languageCode ??
              PlatformDispatcher.instance.locale.languageCode,
        ),
        outboxStoreProvider.overrideWith((ref) async => outboxStore),
      ],
      child: const WasherApp(),
    ),
  );
}

/// Shown when a --dart-define is missing, naming which one, or when sign-in
/// cannot start, saying why.
class _MisconfiguredApp extends StatelessWidget {
  const _MisconfiguredApp({required this.config, this.problem});

  final DcwConfig config;
  final String? problem;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Text(
              'Build is not configured.\n\n'
              '${problem ?? 'Missing: ${config.missingKeys.join(', ')}'}\n\n'
              'See the README for the full run command.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}

/// Which sign-in and push a build uses.
///
/// Dev signs in as a seeded profile, so the whole app is exercisable against a
/// real local database without a phone; without a token the client is `anon`,
/// RLS hides everything, and every screen renders its empty state. It has no
/// push. Every other build signs in with a real phone number and receives push
/// through Firebase. See DECISIONS.md D144 and D151.
Future<({AuthService auth, PushService? push})> _servicesFor(
  DcwConfig config,
) async {
  if (config.flavor == DcwFlavor.dev) {
    return (
      auth: LocalDevAuthService(
        flavor: config.flavor,
        firebaseUid: 'fb_seed_washer_0000000001',
        phone: '+919876420001',
      ),
      push: null,
    );
  }
  final firebase = await DcwFirebase.start(config, DcwFirebaseApp.washer);
  return (auth: firebase.auth, push: firebase.push);
}
