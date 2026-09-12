import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Shown to a washer who has signed in but is not cleared to work.
///
/// Each status gets its own message, because "you cannot work" tells a washer
/// nothing about whether to wait, act, or call support.
class StatusScreen extends ConsumerWidget {
  const StatusScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final washer = ref.watch(myWasherProfileProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Your account'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            tooltip: 'Sign out',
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
          title: 'Could not load your account',
          message: 'Check your connection and try again.',
          onRetry: () => ref.invalidate(myWasherProfileProvider),
        ),
        empty: (context) => const DcwEmptyState(
          title: 'You have not applied yet',
          message: 'Speak to your area manager to get set up.',
          icon: Icons.badge_outlined,
        ),
        loaded: (context) {
          final profile = washer.value!;
          return Padding(
            padding: const EdgeInsets.all(DcwSpacing.xxl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _StatusBadge(status: profile.status),
                const SizedBox(height: DcwSpacing.xl),
                Text(profile.blockedHeadline, style: context.text.headingLarge),
                const SizedBox(height: DcwSpacing.sm),
                Text(
                  profile.blockedDetail,
                  style: context.text.bodyLarge.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: DcwSpacing.xxxl),
                _ChecklistRow(
                  label: 'Identity verified',
                  isDone: profile.kycStatus.isVerified,
                ),
                _ChecklistRow(
                  label: 'Approved to work',
                  isDone: profile.canWork,
                ),
                const Spacer(),
                DcwButton(
                  label: 'Refresh',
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
        switch (status) {
          WasherStatus.applied => 'Applied',
          WasherStatus.underReview => 'Under review',
          WasherStatus.active => 'Active',
          WasherStatus.paused => 'Paused',
          WasherStatus.blocked => 'Blocked',
        },
        style: context.text.labelSmall.copyWith(color: foreground),
      ),
    );
  }
}

class _ChecklistRow extends StatelessWidget {
  const _ChecklistRow({required this.label, required this.isDone});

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
