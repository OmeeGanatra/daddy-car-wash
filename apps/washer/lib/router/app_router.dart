import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:washer/features/account/account_screen.dart';
import 'package:washer/features/auth/otp_screen.dart';
import 'package:washer/features/auth/phone_screen.dart';
import 'package:washer/features/auth/profile_screen.dart';
import 'package:washer/features/earnings/earnings_screen.dart';
import 'package:washer/features/jobs/job_screen.dart';
import 'package:washer/features/jobs/jobs_screen.dart';
import 'package:washer/features/settings/language_screen.dart';
import 'package:washer/features/shell/jobs_shell.dart';
import 'package:washer/features/status/status_screen.dart';
import 'package:washer/router/routes.dart';

/// The washer app's router.
///
/// The gating that matters here is the extra one: a washer who has
/// authenticated but is not yet `active` must not reach the job list. The
/// spec requires the app to show them their onboarding state instead, and
/// doing it in the redirect means no screen has to remember to check.
final Provider<GoRouter> routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: Routes.jobs,
    refreshListenable: _StageListenable(ref),
    redirect: (context, state) {
      final stage = ref.read(washerStageProvider);
      final location = state.matchedLocation;

      switch (stage) {
        case WasherStage.resolving:
          return location == Routes.splash ? null : Routes.splash;
        case WasherStage.signedOut:
          return Routes.publicRoutes.contains(location) ? null : Routes.phone;
        case WasherStage.needsProfile:
          return location == Routes.profile ? null : Routes.profile;
        case WasherStage.notActive:
          // The database will refuse them work anyway; this is so they are
          // told why rather than meeting an empty list.
          return location == Routes.status ? null : Routes.status;
        case WasherStage.ready:
          // Splash included: it is where the washer was parked while the
          // session resolved, and nothing else redirects away from it.
          return _isTransient(location) ? Routes.jobs : null;
      }
    },
    routes: [
      GoRoute(
        path: Routes.splash,
        builder: (context, state) => const DcwSplash(),
      ),
      GoRoute(
        path: Routes.phone,
        builder: (context, state) => const PhoneScreen(),
      ),
      GoRoute(
        path: Routes.otp,
        builder: (context, state) => const OtpScreen(),
      ),
      GoRoute(
        path: Routes.profile,
        builder: (context, state) => const ProfileScreen(),
      ),
      GoRoute(
        path: Routes.status,
        builder: (context, state) => const StatusScreen(),
      ),
      // The three tabs. A job lives inside the Jobs branch rather than over
      // the bar: a washer mid-job who checks their earnings and comes back
      // should find the job exactly where they left it, photographs and all.
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => JobsShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.jobs,
                builder: (context, state) => const JobsScreen(),
                routes: [
                  GoRoute(
                    path: 'job/:id',
                    builder: (context, state) =>
                        JobScreen(bookingId: state.pathParameters['id']!),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.earnings,
                builder: (context, state) => const EarningsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.account,
                builder: (context, state) => const AccountScreen(),
              ),
            ],
          ),
        ],
      ),

      // Over the bar: a setting, not a place.
      GoRoute(
        path: Routes.language,
        builder: (context, state) => const LanguageScreen(),
      ),
    ],
  );
});

/// Locations a cleared washer must leave.
bool _isTransient(String location) =>
    Routes.publicRoutes.contains(location) ||
    location == Routes.profile ||
    location == Routes.status ||
    location == Routes.splash;

class _StageListenable extends ChangeNotifier {
  _StageListenable(this._ref) {
    _ref.listen(washerStageProvider, (_, _) => notifyListeners());
  }

  final Ref _ref;
}
