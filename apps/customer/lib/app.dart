import 'package:customer/placeholder_home.dart';
import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

/// Root of the customer app.
class CustomerApp extends StatelessWidget {
  const CustomerApp({required this.config, super.key});

  final DcwConfig config;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: config.flavor.displayName,
      theme: DcwTheme.light(),
      darkTheme: DcwTheme.dark(),
      debugShowCheckedModeBanner: false,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      // en_IN first so currency, dates and digit grouping default to Indian
      // conventions rather than US ones.
      supportedLocales: const [Locale('en', 'IN'), Locale('hi', 'IN')],
      builder: (context, child) {
        if (child == null) return const SizedBox.shrink();
        if (!config.flavor.showsEnvironmentBanner) return child;
        return Banner(
          message: config.flavor.key.toUpperCase(),
          location: BannerLocation.topEnd,
          child: child,
        );
      },
      home: PlaceholderHome(config: config),
    );
  }
}
