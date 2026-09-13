import 'dart:async';

import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:washer/features/jobs/job_controller.dart';
import 'package:washer/features/outbox/pending_work.dart';
import 'package:washer/src/l10n/app_strings.dart';

/// What this job requires, as the customer was promised it.
///
/// The labels are the snapshot taken when the booking was made, not today's
/// catalogue: a service redefined next month must not silently change what
/// someone already paid for.
class ChecklistSection extends ConsumerWidget {
  const ChecklistSection({required this.bookingId, super.key});

  final String bookingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final items = ref.watch(jobChecklistProvider(bookingId));
    final colors = context.colors;

    if (items.isLoading && items.value == null) {
      return const DcwShimmer(height: 120);
    }

    final list = items.value ?? const <ChecklistEntry>[];
    if (list.isEmpty) return const SizedBox.shrink();

    // A tick the washer made offline shows as ticked. They did the work; the
    // fact that the server has not heard yet is the outbox's problem to
    // report, not a reason to un-tick a box in front of them.
    final queued = ref.watch(pendingWorkProvider(bookingId)).checklistTicks;
    bool isDone(ChecklistEntry item) => queued[item.id] ?? item.isDone;

    final done = list.where(isDone).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(s.checklistTitle, style: context.text.headingSmall),
            const Spacer(),
            Text(
              s.checklistProgress(done, list.length),
              style: context.text.bodySmall.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: DcwSpacing.sm),
        for (final item in list)
          CheckboxListTile(
            value: isDone(item),
            onChanged: (value) => unawaited(
              ref
                  .read(jobControllerProvider.notifier)
                  .setChecklistItem(
                    bookingId,
                    item.id,
                    isDone: value ?? false,
                  ),
            ),
            title: Text(item.labelSnapshot, style: context.text.bodyMedium),
            // Optional items are marked as such rather than hidden: a washer
            // who does them anyway should get credit, and one who skips them
            // should know it is allowed.
            subtitle: item.isMandatory
                ? null
                : Text(
                    s.checklistOptional,
                    style: context.text.labelSmall.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
            dense: true,
          ),
      ],
    );
  }
}
