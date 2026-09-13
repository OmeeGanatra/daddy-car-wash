import 'dart:async';

import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:washer/features/jobs/job_controller.dart';
import 'package:washer/features/jobs/offer_card.dart';
import 'package:washer/features/notifications/notification_prompt.dart';
import 'package:washer/features/outbox/outbox_banner.dart';
import 'package:washer/router/routes.dart';

/// The washer's home: live offers first, then today's work.
class JobsScreen extends ConsumerWidget {
  const JobsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final profile = ref.watch(myProfileProvider).value;
    final washer = ref.watch(myWasherProfileProvider).value;
    final offers = ref.watch(openOffersProvider);
    final jobs = ref.watch(myJobsProvider);
    final controller = ref.watch(jobControllerProvider);

    ref.listen(jobControllerProvider, (previous, next) {
      final failure = next.failure;
      if (failure != null && failure != previous?.failure) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(SnackBar(content: Text(_offerError(failure))));
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('Your jobs'),
        actions: [
          IconButton(
            icon: const Icon(Icons.account_balance_wallet_outlined),
            tooltip: 'Earnings',
            onPressed: () => unawaited(context.push(Routes.earnings)),
          ),
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            tooltip: 'Sign out',
            onPressed: () => ref.read(authServiceProvider).signOut(),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref
            ..invalidate(openOffersProvider)
            ..invalidate(myJobsProvider);
        },
        child: ListView(
          padding: const EdgeInsets.all(DcwSpacing.lg),
          children: [
            Text(
              'Hello, ${profile?.fullName ?? 'there'}',
              style: context.text.headingLarge,
            ),
            if (washer != null) ...[
              const SizedBox(height: DcwSpacing.xs),
              Text(
                '${washer.jobsCompleted} jobs completed'
                '${washer.ratingAvg == null ? '' : ' · ${washer.ratingAvg} ★'}',
                style: context.text.bodyMedium.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
            const SizedBox(height: DcwSpacing.xl),

            const NotificationPrompt(),
            const OutboxBanner(),

            for (final offer in offers.value ?? const <JobOffer>[]) ...[
              OfferCard(
                offer: offer,
                isBusy: controller.busyOfferId == offer.id,
                onAccept: () async {
                  final ok = await ref
                      .read(jobControllerProvider.notifier)
                      .accept(offer.id);
                  if (ok && context.mounted) {
                    unawaited(context.push('${Routes.job}/${offer.bookingId}'));
                  }
                },
                onDecline: () => unawaited(
                  ref.read(jobControllerProvider.notifier).decline(offer.id),
                ),
                // The countdown reaching zero is not a local decision — it
                // refetches, because the server may have already passed this
                // job on and the washer should see that rather than a button
                // that will fail.
                onExpired: () => ref.invalidate(openOffersProvider),
              ),
              const SizedBox(height: DcwSpacing.lg),
            ],

            _JobsSection(
              jobs: jobs,
              hasOffers: (offers.value ?? []).isNotEmpty,
            ),
          ],
        ),
      ),
    );
  }

  String _offerError(DcwFailure failure) => switch (failure) {
    final NotFoundFailure _ => 'That job has already gone to someone else.',
    final ConflictFailure c when c.code == 'conflict.washer_unavailable' =>
      'You already have a job at that time.',
    final DcwFailure f when f.code.startsWith('network') =>
      'No connection. Check your network and try again.',
    _ => 'Something went wrong. Pull down to refresh.',
  };
}

class _JobsSection extends StatelessWidget {
  const _JobsSection({required this.jobs, required this.hasOffers});

  final AsyncValue<List<WasherJob>> jobs;
  final bool hasOffers;

  @override
  Widget build(BuildContext context) {
    final list = (jobs.value ?? const <WasherJob>[])
        .where((job) => job.step != JobStep.done)
        .toList();

    if (jobs.isLoading && jobs.value == null) {
      return const DcwShimmer(height: 96);
    }
    if (list.isEmpty) {
      // An empty board with a live offer on screen would read as a
      // contradiction, so the empty state defers to the offer above it.
      return hasOffers
          ? const SizedBox.shrink()
          : const DcwEmptyState(
              title: 'No jobs right now',
              message: 'Offers will appear here when work is nearby.',
              icon: Icons.local_car_wash_outlined,
            );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Your work', style: context.text.headingSmall),
        const SizedBox(height: DcwSpacing.md),
        for (final job in list) ...[
          _JobRow(job: job),
          const SizedBox(height: DcwSpacing.sm),
        ],
      ],
    );
  }
}

class _JobRow extends StatelessWidget {
  const _JobRow({required this.job});

  final WasherJob job;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final start = Ist.toIst(job.scheduledStart);
    final hour12 = start.hour % 12 == 0 ? 12 : start.hour % 12;
    final time =
        '$hour12:${start.minute.toString().padLeft(2, '0')} '
        '${start.hour < 12 ? 'AM' : 'PM'}';

    return Material(
      color: colors.surfaceRaised,
      borderRadius: DcwRadius.allLg,
      child: InkWell(
        borderRadius: DcwRadius.allLg,
        onTap: () => context.push('${Routes.job}/${job.bookingId}'),
        child: Container(
          padding: const EdgeInsets.all(DcwSpacing.lg),
          decoration: BoxDecoration(
            borderRadius: DcwRadius.allLg,
            border: Border.all(color: colors.border),
          ),
          child: Row(
            children: [
              Icon(job.vehicleClass.icon, color: colors.textSecondary),
              const SizedBox(width: DcwSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(job.serviceName, style: context.text.bodyLarge),
                    const SizedBox(height: DcwSpacing.xxs),
                    Text(
                      '$time · ${job.addressLabel}',
                      style: context.text.bodySmall.copyWith(
                        color: colors.textSecondary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: DcwSpacing.sm),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: DcwSpacing.sm,
                  vertical: DcwSpacing.xxs,
                ),
                decoration: BoxDecoration(
                  color: colors.surfaceSunken,
                  borderRadius: DcwRadius.allPill,
                ),
                child: Text(
                  job.step.label,
                  style: context.text.labelSmall.copyWith(color: colors.brand),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
