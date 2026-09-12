import 'dart:async';

import 'package:customer/app.dart';
import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Starts the app for a given [flavor].
///
/// The flavor arrives as an argument rather than being read from the
/// environment, so an entry point cannot be built against the wrong backend by
/// forgetting a --dart-define.
Future<void> bootstrap(DcwFlavor flavor) async {
  WidgetsFlutterBinding.ensureInitialized();

  final config = DcwConfig(
    flavor: flavor,
    supabaseUrl: const String.fromEnvironment('DCW_SUPABASE_URL'),
    supabasePublishableKey: const String.fromEnvironment(
      'DCW_SUPABASE_PUBLISHABLE_KEY',
    ),
    firebaseProjectId: const String.fromEnvironment('DCW_FIREBASE_PROJECT_ID'),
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

  final client = await DcwBackend.initialize(config);

  // Firebase phone auth is not reachable until the project's Authentication
  // section has been initialised in the console. Until then the flow runs
  // against the fake, which behaves identically from the app's point of view —
  // so the screens, routing and rate limiting are all exercised for real.
  // Swapped for the Firebase implementation in one line; see DECISIONS.md D041.
  final authService = FakeAuthService();

  runZonedGuarded(
    () => runApp(
      ProviderScope(
        overrides: [
          configProvider.overrideWithValue(config),
          supabaseClientProvider.overrideWithValue(client),
          authServiceProvider.overrideWithValue(authService),
        ],
        child: const CustomerApp(),
      ),
    ),
    (error, stack) {
      debugPrintStack(stackTrace: stack, label: error.toString());
    },
  );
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
