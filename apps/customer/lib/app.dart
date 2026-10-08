import 'package:customer/features/settings/locale_controller.dart';
import 'package:customer/router/app_router.dart';
import 'package:customer/src/l10n/app_strings.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/foundation.dart';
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
    final locale = ref.watch(localeProvider);

    // Held here rather than in a screen: a tapped notification can arrive
    // while any screen is on top, including none at all during a cold start,
    // and a registrar owned by a screen would miss both.
    ref.listen(pushRegistrarProvider, (previous, next) {
      if (next.pendingLink == null) return;
      final link = ref.read(pushRegistrarProvider.notifier).takePendingLink();
      // Read-and-clear, so a rebuild does not navigate to the same
      // notification a second time.
      if (link != null) router.go(link);
    });

    return MaterialApp.router(
      title: config.flavor.displayName,
      theme: DcwTheme.light(),
      darkTheme: DcwTheme.dark(),
      routerConfig: router,
      debugShowCheckedModeBanner: false,
      // Null follows the phone. Flutter resolves it against supportedLocales,
      // so a device set to a language we do not have falls back to the first
      // entry rather than to whatever Flutter's default happens to be.
      locale: locale,
      localizationsDelegates: const [
        AppStrings.delegate,
        DcwStrings.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      // en_IN first so currency, dates and digit grouping default to Indian
      // conventions rather than US ones.
      // dcw-lint-ignore: dcw_no_copy_in_screens — ISO 3166 country codes,
      // which are the same two letters in every language.
      supportedLocales: const [Locale('en', 'IN'), Locale('hi', 'IN')],
      builder: (context, child) {
        if (child == null) return const SizedBox.shrink();
        // In a desktop browser the app is a phone-width column, not a phone
        // layout stretched across a monitor (D161).
        final framed = kIsWeb ? _WebFrame(child: child) : child;
        if (!config.flavor.showsEnvironmentBanner) return framed;
        return Banner(
          message: config.flavor.key.toUpperCase(),
          location: BannerLocation.topEnd,
          child: framed,
        );
      },
    );
  }
}

class _WebFrame extends StatelessWidget {
  const _WebFrame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.colors.surfaceSunken,
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: child,
      ),
    ),
  );
}
