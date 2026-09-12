import 'dart:async';

import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:washer/app.dart';

/// Starts the washer app for a given [flavor].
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

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    // Sentry is wired in once the DSN exists; see DECISIONS.md D033.
  };

  if (!config.isComplete) {
    runApp(_MisconfiguredApp(config: config));
    return;
  }

  final client = await DcwBackend.initialize(config);

  // See DECISIONS.md D041: the fake stands in until the Firebase console has
  // been initialised, which keeps routing, gating and rate limiting exercised
  // for real in the meantime.
  final authService = FakeAuthService();

  runZonedGuarded(
    () => runApp(
      ProviderScope(
        overrides: [
          configProvider.overrideWithValue(config),
          supabaseClientProvider.overrideWithValue(client),
          authServiceProvider.overrideWithValue(authService),
        ],
        child: const WasherApp(),
      ),
    ),
    (error, stack) {
      debugPrintStack(stackTrace: stack, label: error.toString());
    },
  );
}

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
