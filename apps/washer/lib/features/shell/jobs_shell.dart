import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:washer/src/l10n/app_strings.dart';

/// The working app, with its three places to be.
///
/// Jobs is where a washer spends the day; Earnings is the question they ask
/// at the end of it; Account is everything else. These were three icons in the
/// jobs screen's app bar, which put "sign out" one mis-tap from the button a
/// washer presses all day.
///
/// A job itself lives inside the Jobs tab rather than over the bar. A washer
/// mid-job who taps Earnings and comes back should find the job exactly where
/// they left it, photographs and all.
class JobsShell extends StatelessWidget {
  const JobsShell({required this.shell, super.key});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);

    return Scaffold(
      body: shell,
      bottomNavigationBar: DcwNavBar(
        currentIndex: shell.currentIndex,
        onSelect: (index) =>
            shell.goBranch(index, initialLocation: index == shell.currentIndex),
        destinations: [
          DcwNavDestination(
            label: s.navJobs,
            icon: Icons.local_car_wash_outlined,
            selectedIcon: Icons.local_car_wash_rounded,
          ),
          DcwNavDestination(
            label: s.navEarnings,
            icon: Icons.account_balance_wallet_outlined,
            selectedIcon: Icons.account_balance_wallet_rounded,
          ),
          DcwNavDestination(
            label: s.navAccount,
            icon: Icons.person_outline_rounded,
            selectedIcon: Icons.person_rounded,
          ),
        ],
      ),
    );
  }
}
