import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The active washer's shell. Offers and the live job flow arrive in M4.
class JobsScreen extends ConsumerWidget {
  const JobsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final profile = ref.watch(myProfileProvider).value;
    final washer = ref.watch(myWasherProfileProvider).value;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Your jobs'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            tooltip: 'Sign out',
            onPressed: () => ref.read(authServiceProvider).signOut(),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(DcwSpacing.xxl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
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
            const SizedBox(height: DcwSpacing.xxxl),
            const Expanded(
              child: DcwEmptyState(
                title: 'No jobs right now',
                message: 'Offers will appear here when work is nearby.',
                icon: Icons.local_car_wash_outlined,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
