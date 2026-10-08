import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:washer/features/status/apply_form.dart';
import 'package:washer/features/status/washer_status_label.dart';
import 'package:washer/src/l10n/app_strings.dart';

/// What to say instead of the job list, as a headline and a detail.
///
/// Lives here rather than on WasherProfile: a model shared by two apps and the
/// ops console cannot reach a string catalogue, so copy on it can only ever be
/// English. Public so a test can walk every status without a widget tree.
///
/// Each state gets its own message because "you cannot work" is useless — the
/// washer needs to know whether to wait, act, or call support.
(String, String) blockedCopy(AppStrings s, WasherStatus status) =>
    switch (status) {
      WasherStatus.applied => (s.statusAppliedTitle, s.statusAppliedBody),
      WasherStatus.underReview => (
        s.statusUnderReviewTitle,
        s.statusUnderReviewBody,
      ),
      WasherStatus.active => ('', ''),
      WasherStatus.paused => (s.statusPausedTitle, s.statusPausedBody),
      WasherStatus.blocked => (s.statusBlockedTitle, s.statusBlockedBody),
    };

/// Shown to a washer who has signed in but is not cleared to work.
///
/// Each status gets its own message, because "you cannot work" tells a washer
/// nothing about whether to wait, act, or call support.
class StatusScreen extends ConsumerWidget {
  const StatusScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final colors = context.colors;
    final washer = ref.watch(myWasherProfileProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(s.statusTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            tooltip: s.statusSignOut,
            onPressed: () => ref.read(authServiceProvider).signOut(),
          ),
        ],
      ),
      body: DcwAsyncView(
        isLoading: washer.isLoading,
        hasError: washer.hasError,
        // A washer with no washer_profiles row has not applied yet, which is
        // a real state rather than an error.
        isEmpty: !washer.isLoading && !washer.hasError && washer.value == null,
        loading: (context) => const Padding(
          padding: EdgeInsets.all(DcwSpacing.xxl),
          child: Column(
            children: [
              DcwShimmer(height: 28, width: 220),
              SizedBox(height: DcwSpacing.md),
              DcwShimmer(height: 64),
            ],
          ),
        ),
        error: (context) => DcwErrorState(
          title: s.statusLoadFailed,
          message: s.statusLoadFailedBody,
          onRetry: () => ref.invalidate(myWasherProfileProvider),
        ),
        // One number is one account with one role (D006). A customer's number
        // signed in here can never apply; say so rather than offer a form the
        // server will refuse.
        empty: (context) =>
            ref.watch(myProfileProvider).value?.role == UserRole.customer
            ? DcwEmptyState(
                title: s.statusCustomerNumberTitle,
                message: s.statusCustomerNumberBody,
                icon: Icons.person_off_outlined,
              )
            : const ApplyForm(),
        loaded: (context) {
          final profile = washer.value!;
          final (headline, detail) = blockedCopy(s, profile.status);
          return Padding(
            padding: const EdgeInsets.all(DcwSpacing.xxl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _StatusBadge(status: profile.status),
                const SizedBox(height: DcwSpacing.xl),
                Text(headline, style: context.text.headingLarge),
                const SizedBox(height: DcwSpacing.sm),
                Text(
                  detail,
                  style: context.text.bodyLarge.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: DcwSpacing.xxxl),
                ChecklistRow(
                  label: s.statusIdentityVerified,
                  isDone: profile.kycStatus.isVerified,
                ),
                ChecklistRow(
                  label: s.statusApprovedToWork,
                  isDone: profile.canWork,
                ),
                const Spacer(),
                DcwButton(
                  label: s.statusRefresh,
                  onPressed: () => ref.invalidate(myWasherProfileProvider),
                  variant: DcwButtonVariant.secondary,
                  icon: Icons.refresh_rounded,
                  isFullWidth: true,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final WasherStatus status;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final (background, foreground) = switch (status) {
      WasherStatus.blocked => (colors.onDanger, colors.danger),
      WasherStatus.paused => (colors.onWarning, colors.warning),
      WasherStatus.active => (colors.onSuccess, colors.success),
      _ => (colors.surfaceSunken, colors.textSecondary),
    };

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: DcwSpacing.md,
        vertical: DcwSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: DcwRadius.allPill,
      ),
      child: Text(
        washerStatusLabel(AppStrings.of(context), status),
        style: context.text.labelSmall.copyWith(color: foreground),
      ),
    );
  }
}

/// One line of "what is still outstanding".
///
/// Shared with the account screen, which shows the same two facts to a washer
/// who is already working and wants to check nothing has lapsed.
class ChecklistRow extends StatelessWidget {
  const ChecklistRow({required this.label, required this.isDone, super.key});

  final String label;
  final bool isDone;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: DcwSpacing.sm),
      child: Row(
        children: [
          Icon(
            isDone
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            color: isDone ? colors.success : colors.textDisabled,
          ),
          const SizedBox(width: DcwSpacing.md),
          Text(
            label,
            style: context.text.bodyLarge.copyWith(
              color: isDone ? colors.textPrimary : colors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
