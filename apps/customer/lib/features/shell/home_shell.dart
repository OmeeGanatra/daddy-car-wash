import 'package:customer/src/l10n/app_strings.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// The signed-in app, with its three places to be.
///
/// Three rather than five. A bottom bar is a promise that the app has a small
/// number of top-level things in it, and this one genuinely does: book a wash,
/// see your washes, change your details. Everything else — cars, addresses,
/// language, help — is reached from Account and pushed over the bar, because
/// those are errands rather than destinations.
///
/// The booking funnel is pushed over the bar too. A funnel with a tab bar
/// under it invites somebody to wander off halfway through and lose the draft.
class HomeShell extends StatelessWidget {
  const HomeShell({required this.shell, super.key});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);

    return Scaffold(
      body: shell,
      bottomNavigationBar: DcwNavBar(
        currentIndex: shell.currentIndex,
        // `initialLocation: true` only when the tab is already selected, so a
        // second tap on the current tab pops back to its root — the behaviour
        // every tabbed app has and nobody thinks about until it is missing.
        onSelect: (index) =>
            shell.goBranch(index, initialLocation: index == shell.currentIndex),
        destinations: [
          DcwNavDestination(
            label: s.navHome,
            icon: Icons.home_outlined,
            selectedIcon: Icons.home_rounded,
          ),
          DcwNavDestination(
            label: s.navBookings,
            icon: Icons.receipt_long_outlined,
            selectedIcon: Icons.receipt_long_rounded,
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
