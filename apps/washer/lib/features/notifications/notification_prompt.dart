import 'dart:async';

import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Asks for notification permission, with the reason attached.
///
/// A card first and the system dialog second. The system dialog can only be
/// shown once — a no is permanent and there is no second chance — so it is
/// worth spending a sentence explaining why before spending the one prompt the
/// platform grants.
class NotificationPrompt extends ConsumerWidget {
  const NotificationPrompt({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final registration = ref.watch(pushRegistrarProvider);
    final colors = context.colors;

    if (!registration.mayAsk) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: DcwSpacing.lg),
      child: Container(
        padding: const EdgeInsets.all(DcwSpacing.lg),
        decoration: BoxDecoration(
          color: colors.surfaceRaised,
          borderRadius: DcwRadius.allLg,
          border: Border.all(color: colors.brand),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Do not miss a job', style: context.text.headingSmall),
            const SizedBox(height: DcwSpacing.xs),
            Text(
              'Offers last 45 seconds. Without notifications you will only see '
              'them if the app is already open.',
              style: context.text.bodySmall.copyWith(
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: DcwSpacing.md),
            DcwButton(
              label: 'Turn on notifications',
              icon: Icons.notifications_active_outlined,
              isFullWidth: true,
              onPressed: () => unawaited(
                ref.read(pushRegistrarProvider.notifier).ask(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
