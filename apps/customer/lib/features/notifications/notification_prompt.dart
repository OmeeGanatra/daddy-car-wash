import 'dart:async';
import 'package:customer/src/l10n/app_strings.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Asks for notification permission, once there is a reason to.
///
/// Shown only to a customer who has a booking. Asked on first launch, "can we
/// send you notifications" is a question about nothing and the answer is no —
/// and the platform grants exactly one prompt, so a no is permanent.
class NotificationPrompt extends ConsumerWidget {
  const NotificationPrompt({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final registration = ref.watch(pushRegistrarProvider);
    final bookings = ref.watch(myBookingsProvider).value ?? const <Booking>[];
    final colors = context.colors;

    if (!registration.mayAsk || bookings.isEmpty) {
      return const SizedBox.shrink();
    }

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
            Text(s.notifyPromptTitle, style: context.text.headingSmall),
            const SizedBox(height: DcwSpacing.xs),
            Text(
              s.notifyPromptBody,
              style: context.text.bodySmall.copyWith(
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: DcwSpacing.md),
            DcwButton(
              label: s.notifyPromptAction,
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
