import 'package:customer/features/account/account_actions.dart';
import 'package:customer/router/routes.dart';
import 'package:customer/src/l10n/app_strings.dart';
import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Everything that is about the customer rather than about a wash.
///
/// This is the list the home screen used to be. Home is now what somebody
/// opens the app for; these are the errands they do a handful of times a year,
/// and burying them one tap down is the whole point of having a tab for them.
class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final colors = context.colors;
    final profile = ref.watch(myProfileProvider);

    return Scaffold(
      appBar: AppBar(title: Text(s.accountTitle)),
      body: ListView(
        padding: const EdgeInsets.all(DcwSpacing.lg),
        children: [
          if (profile.value case final me?) ...[
            Text(
              me.fullName ?? s.homeThere,
              style: context.text.headingMedium,
            ),
            const SizedBox(height: DcwSpacing.xxs),
            Text(
              // Masked, always. The full number is the customer's and this
              // screen has no reason to hold it up to a shoulder-surfer.
              me.maskedPhone,
              style: context.text.bodyMedium.copyWith(
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: DcwSpacing.xl),
          ],

          _Row(
            icon: Icons.directions_car_rounded,
            label: s.homeVehicles,
            onTap: () => context.push(Routes.vehicles),
          ),
          _Row(
            icon: Icons.location_on_rounded,
            label: s.homeAddresses,
            onTap: () => context.push(Routes.addresses),
          ),
          const SizedBox(height: DcwSpacing.lg),
          _Row(
            icon: Icons.translate_rounded,
            label: s.languageTitle,
            onTap: () => context.push(Routes.language),
          ),
          _Row(
            icon: Icons.notifications_none_rounded,
            label: s.homeNotifications,
            onTap: () => context.push(Routes.notificationSettings),
          ),
          _Row(
            icon: Icons.support_agent_rounded,
            label: s.homeHelp,
            onTap: () => context.push(Routes.support),
          ),
          const SizedBox(height: DcwSpacing.lg),
          _Row(
            icon: Icons.privacy_tip_outlined,
            label: s.accountPrivacy,
            onTap: () => openPage(DcwLinks.privacy),
          ),
          _Row(
            icon: Icons.description_outlined,
            label: s.accountTerms,
            onTap: () => openPage(DcwLinks.terms),
          ),
          const SizedBox(height: DcwSpacing.xxxl),
          DcwButton(
            label: s.homeSignOut,
            icon: Icons.logout_rounded,
            variant: DcwButtonVariant.ghost,
            onPressed: () => ref.read(authServiceProvider).signOut(),
            isFullWidth: true,
          ),
          const SizedBox(height: DcwSpacing.sm),
          const DeleteAccountButton(),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Material(
      color: colors.surfaceRaised,
      borderRadius: DcwRadius.allLg,
      child: InkWell(
        onTap: onTap,
        borderRadius: DcwRadius.allLg,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: DcwSpacing.lg,
            vertical: DcwSpacing.md,
          ),
          margin: const EdgeInsets.only(bottom: DcwSpacing.sm),
          decoration: BoxDecoration(
            borderRadius: DcwRadius.allLg,
            border: Border.all(color: colors.border),
          ),
          child: Row(
            children: [
              Icon(icon, color: colors.brand, size: DcwSize.iconLg),
              const SizedBox(width: DcwSpacing.md),
              Expanded(child: Text(label, style: context.text.bodyLarge)),
              Icon(
                Icons.chevron_right_rounded,
                color: colors.textSecondary,
                size: DcwSize.iconLg,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
