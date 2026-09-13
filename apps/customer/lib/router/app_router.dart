import 'package:customer/features/account/account_screen.dart';
import 'package:customer/features/addresses/add_address_screen.dart';
import 'package:customer/features/addresses/addresses_screen.dart';
import 'package:customer/features/auth/otp_screen.dart';
import 'package:customer/features/auth/phone_screen.dart';
import 'package:customer/features/auth/profile_screen.dart';
import 'package:customer/features/booking/booking_funnel_screen.dart';
import 'package:customer/features/bookings/booking_detail_screen.dart';
import 'package:customer/features/bookings/bookings_screen.dart';
import 'package:customer/features/bookings/invoice_screen.dart';
import 'package:customer/features/bookings/tracking_screen.dart';
import 'package:customer/features/home/home_screen.dart';
import 'package:customer/features/notifications/notification_settings_screen.dart';
import 'package:customer/features/onboarding/onboarding_screen.dart';
import 'package:customer/features/settings/language_screen.dart';
import 'package:customer/features/shell/home_shell.dart';
import 'package:customer/features/support/support_screen.dart';
import 'package:customer/features/vehicles/add_vehicle_screen.dart';
import 'package:customer/features/vehicles/vehicles_screen.dart';
import 'package:customer/router/routes.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Whether the intro carousel has been seen.
///
/// A typed Notifier rather than StateProvider, which Riverpod 3 removed.
/// Seeded from storage by `bootstrap` before the first frame, rather than
/// loaded asynchronously here: the router redirects on the value it can read
/// now, so a returning customer would otherwise be shown the carousel for a
/// frame before being bounced off it. Same reasoning as the resolving stage
/// below.
/// Locations a resolved session must leave: the sign-in screens, the profile
/// step, and the splash it was parked on while resolving.
bool _isTransient(String location) =>
    Routes.publicRoutes.contains(location) ||
    location == Routes.profile ||
    location == Routes.splash;

class HasSeenOnboarding extends Notifier<bool> {
  HasSeenOnboarding([this.preferences]);

  /// Versioned, so re-introducing the carousel later is a key change rather
  /// than a migration.
  static const key = 'customer.onboarding.v1';

  /// Null when the platform would not give storage up, which is a working app
  /// that re-explains itself on every launch rather than a broken one.
  final SharedPreferences? preferences;

  @override
  bool build() => preferences?.getBool(key) ?? false;

  Future<void> markSeen() async {
    state = true;
    try {
      await preferences?.setBool(key, true);
    } on Object {
      // Storage that will not take a bool is not worth interrupting a
      // first launch over. The carousel comes back next time, which is
      // annoying rather than broken.
    }
  }
}

final NotifierProvider<HasSeenOnboarding, bool> hasSeenOnboardingProvider =
    NotifierProvider<HasSeenOnboarding, bool>(HasSeenOnboarding.new);

/// The router, rebuilt whenever the session stage changes.
///
/// Guarding happens in one redirect rather than in each screen's initState:
/// a screen that checks its own auth can be reached for a frame before it
/// decides to leave, and that frame is where the flicker comes from.
final Provider<GoRouter> routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: Routes.home,
    refreshListenable: _SessionListenable(ref),
    redirect: (context, state) {
      final stage = ref.read(sessionStageProvider);
      final seenOnboarding = ref.read(hasSeenOnboardingProvider);
      final location = state.matchedLocation;

      // First launch explains the product before asking for a phone number.
      if (!seenOnboarding && location != Routes.onboarding) {
        return Routes.onboarding;
      }
      if (seenOnboarding && location == Routes.onboarding) {
        return switch (stage) {
          SessionStage.resolving => Routes.splash,
          SessionStage.signedOut => Routes.phone,
          SessionStage.needsProfile => Routes.profile,
          SessionStage.ready => Routes.home,
        };
      }

      switch (stage) {
        case SessionStage.resolving:
          // Hold still. Anything else flashes a returning user through a
          // screen they finished months ago.
          return location == Routes.splash ? null : Routes.splash;
        case SessionStage.signedOut:
          return Routes.publicRoutes.contains(location) ? null : Routes.phone;
        case SessionStage.needsProfile:
          // Authenticated but unregistered. Anywhere else would show an empty
          // shell to someone who has not told us their name yet.
          return location == Routes.profile ? null : Routes.profile;
        case SessionStage.ready:
          // A signed-in user has no business on the sign-in screens — nor on
          // the splash, which is where they were parked while the session
          // resolved. Omitting splash here strands them there forever, since
          // nothing else ever redirects away from it.
          return _isTransient(location) ? Routes.home : null;
      }
    },
    routes: [
      GoRoute(
        path: Routes.splash,
        builder: (context, state) => const DcwSplash(),
      ),
      GoRoute(
        path: Routes.onboarding,
        builder: (context, state) => const OnboardingScreen(),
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
      // The three tabs. Their own navigators, so each keeps its place while
      // the others are hidden — switching to Bookings and back does not throw
      // away the booking you had opened.
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => HomeShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.home,
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.bookings,
                builder: (context, state) => const BookingsScreen(),
                routes: [
                  // Children rather than siblings, so a booking opened from
                  // the list is inside the Bookings tab and the bar stays put.
                  GoRoute(
                    path: ':id',
                    builder: (context, state) => BookingDetailScreen(
                      bookingId: state.pathParameters['id']!,
                    ),
                    routes: [
                      GoRoute(
                        path: 'track',
                        builder: (context, state) => TrackingScreen(
                          bookingId: state.pathParameters['id']!,
                        ),
                      ),
                      GoRoute(
                        path: Routes.invoiceSuffix,
                        builder: (context, state) => InvoiceScreen(
                          bookingId: state.pathParameters['id']!,
                        ),
                      ),
                    ],
                  ),
                ],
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

      GoRoute(
        path: Routes.book,
        builder: (context, state) => const BookingFunnelScreen(),
      ),

      // Over the bar, on the root navigator. Errands and flows, not places:
      // a funnel with a tab bar under it invites somebody to wander off
      // halfway through and lose the draft.
      GoRoute(
        path: Routes.language,
        builder: (context, state) => const LanguageScreen(),
      ),
      GoRoute(
        path: Routes.support,
        builder: (context, state) => const SupportScreen(),
      ),
      GoRoute(
        path: Routes.notificationSettings,
        builder: (context, state) => const NotificationSettingsScreen(),
      ),
      GoRoute(
        path: Routes.addresses,
        builder: (context, state) => const AddressesScreen(),
        routes: [
          GoRoute(
            path: 'add',
            builder: (context, state) => const AddAddressScreen(),
          ),
        ],
      ),
      GoRoute(
        path: Routes.vehicles,
        builder: (context, state) => const VehiclesScreen(),
        routes: [
          GoRoute(
            path: 'add',
            builder: (context, state) => const AddVehicleScreen(),
          ),
        ],
      ),
    ],
  );
});

/// Nudges go_router to re-evaluate its redirect when the session changes.
class _SessionListenable extends ChangeNotifier {
  _SessionListenable(this._ref) {
    _ref
      ..listen(sessionStageProvider, (_, _) => notifyListeners())
      ..listen(hasSeenOnboardingProvider, (_, _) => notifyListeners());
  }

  final Ref _ref;
}
