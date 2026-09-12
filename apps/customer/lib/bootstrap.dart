import 'dart:async';

import 'package:customer/app.dart';
import 'package:dcw_core/dcw_core.dart';
import 'package:flutter/material.dart';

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

  runZonedGuarded(
    () => runApp(CustomerApp(config: config)),
    (error, stack) {
      debugPrintStack(stackTrace: stack, label: error.toString());
    },
  );
}
