import 'package:customer/router/app_router.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Root of the customer app.
class CustomerApp extends ConsumerWidget {
  const CustomerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(configProvider);
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: config.flavor.displayName,
      theme: DcwTheme.light(),
      darkTheme: DcwTheme.dark(),
      routerConfig: router,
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
    );
  }
}
