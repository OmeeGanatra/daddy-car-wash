import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:washer/features/account/account_actions.dart';
import 'package:washer/features/status/status_screen.dart';
import 'package:washer/router/routes.dart';
import 'package:washer/src/l10n/app_strings.dart';

/// Who the washer is, and the two settings they ever change.
///
/// The checklist is here as well as on the gate screen on purpose: a washer
/// whose account is paused mid-shift finds out from the job list going quiet,
/// and this is where they look first. See DECISIONS.md D130.
class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final colors = context.colors;
    final profile = ref.watch(myProfileProvider);
    final washer = ref.watch(myWasherProfileProvider);

    return Scaffold(
      appBar: AppBar(title: Text(s.statusTitle)),
      body: ListView(
        padding: const EdgeInsets.all(DcwSpacing.lg),
        children: [
          if (profile.value case final me?) ...[
            Text(me.fullName ?? '', style: context.text.headingMedium),
            const SizedBox(height: DcwSpacing.xxs),
            Text(
              me.maskedPhone,
              style: context.text.bodyMedium.copyWith(
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: DcwSpacing.xl),
          ],

          if (washer.value case final w?) ...[
            ChecklistRow(
              label: s.statusIdentityVerified,
              isDone: w.kycStatus.isVerified,
            ),
            ChecklistRow(
              label: s.statusApprovedToWork,
              isDone: w.canWork,
            ),
            const SizedBox(height: DcwSpacing.xl),
          ],

          DcwButton(
            label: s.languageTitle,
            icon: Icons.translate_rounded,
            variant: DcwButtonVariant.secondary,
            onPressed: () => context.push(Routes.language),
            isFullWidth: true,
          ),
          const SizedBox(height: DcwSpacing.sm),
          DcwButton(
            label: s.accountHelp,
            icon: Icons.support_agent_rounded,
            variant: DcwButtonVariant.secondary,
            onPressed: () => openPage(DcwLinks.support),
            isFullWidth: true,
          ),
          const SizedBox(height: DcwSpacing.lg),
          Wrap(
            alignment: WrapAlignment.center,
            children: [
              TextButton(
                onPressed: () => openPage(DcwLinks.privacy),
                child: Text(s.accountPrivacy),
              ),
              TextButton(
                onPressed: () => openPage(DcwLinks.partnerTerms),
                child: Text(s.accountTerms),
              ),
            ],
          ),
          const SizedBox(height: DcwSpacing.xxl),
          DcwButton(
            label: s.jobsSignOut,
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
