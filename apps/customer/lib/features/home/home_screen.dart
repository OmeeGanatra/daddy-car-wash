import 'package:customer/router/routes.dart';
import 'package:customer/src/l10n/app_strings.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// The signed-in shell.
///
/// M1 scope: proves the session resolved and the profile loaded. The booking
/// funnel lands here in M2.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final colors = context.colors;
    final profile = ref.watch(myProfileProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Daddy Car Wash'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            tooltip: s.homeSignOut,
            onPressed: () => ref.read(authServiceProvider).signOut(),
          ),
        ],
      ),
      body: DcwAsyncView(
        isLoading: profile.isLoading,
        hasError: profile.hasError,
        isEmpty:
            !profile.isLoading && !profile.hasError && profile.value == null,
        loading: (context) => const Padding(
          padding: EdgeInsets.all(DcwSpacing.xxl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DcwShimmer(width: 220, height: 28),
              SizedBox(height: DcwSpacing.md),
              DcwShimmer(width: 160),
              SizedBox(height: DcwSpacing.xxl),
              DcwShimmer(height: 96),
            ],
          ),
        ),
        error: (context) => DcwErrorState(
          title: s.homeLoadFailed,
          message: s.commonTryAgain,
          onRetry: () => ref.invalidate(myProfileProvider),
        ),
        empty: (context) => DcwEmptyState(
          title: s.homeNoProfile,
          message: s.homeNoProfileBody,
        ),
        loaded: (context) {
          final me = profile.value!;
          return Padding(
            padding: const EdgeInsets.all(DcwSpacing.xxl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hello, ${me.fullName ?? 'there'}',
                  style: context.text.headingLarge,
                ),
                const SizedBox(height: DcwSpacing.xs),
                Text(
                  me.maskedPhone,
                  style: context.text.bodyMedium.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: DcwSpacing.xxl),
                DcwButton(
                  label: s.homeBookWash,
                  onPressed: () => context.push(Routes.book),
                  size: DcwButtonSize.lg,
                  icon: Icons.local_car_wash_rounded,
                  isFullWidth: true,
                ),
                const SizedBox(height: DcwSpacing.md),
                DcwButton(
                  label: s.homeVehicles,
                  onPressed: () => context.push(Routes.vehicles),
                  variant: DcwButtonVariant.secondary,
                  icon: Icons.directions_car_rounded,
                  isFullWidth: true,
                ),
                const SizedBox(height: DcwSpacing.md),
                DcwButton(
                  label: s.homeAddresses,
                  onPressed: () => context.push(Routes.addresses),
                  variant: DcwButtonVariant.secondary,
                  icon: Icons.location_on_rounded,
                  isFullWidth: true,
                ),
                const SizedBox(height: DcwSpacing.xxxl),
                DcwButton(
                  label: s.languageTitle,
                  onPressed: () => context.push(Routes.language),
                  variant: DcwButtonVariant.ghost,
                  icon: Icons.translate_rounded,
                  isFullWidth: true,
                ),
                const SizedBox(height: DcwSpacing.sm),
                DcwButton(
                  label: s.homeHelp,
                  onPressed: () => context.push(Routes.support),
                  variant: DcwButtonVariant.ghost,
                  icon: Icons.support_agent_rounded,
                  isFullWidth: true,
                ),
                const SizedBox(height: DcwSpacing.sm),
                DcwButton(
                  label: s.homeNotifications,
                  onPressed: () => context.push(Routes.notificationSettings),
                  variant: DcwButtonVariant.ghost,
                  icon: Icons.notifications_none_rounded,
                  isFullWidth: true,
                ),
                const SizedBox(height: DcwSpacing.sm),
                DcwButton(
                  label: s.homeBookings,
                  onPressed: () => context.push(Routes.bookings),
                  variant: DcwButtonVariant.secondary,
                  icon: Icons.receipt_long_rounded,
                  isFullWidth: true,
                ),
                const Spacer(),
              ],
            ),
          );
        },
      ),
    );
  }
}
