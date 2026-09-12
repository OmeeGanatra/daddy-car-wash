import 'dart:async';

import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:washer/features/jobs/job_controller.dart';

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
    final items = ref.watch(jobChecklistProvider(bookingId));
    final colors = context.colors;

    if (items.isLoading && items.value == null) {
      return const DcwShimmer(height: 120);
    }

    final list = items.value ?? const <ChecklistEntry>[];
    if (list.isEmpty) return const SizedBox.shrink();

    final done = list.where((i) => i.isDone).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('Checklist', style: context.text.headingSmall),
            const Spacer(),
            Text(
              '$done of ${list.length}',
              style: context.text.bodySmall.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: DcwSpacing.sm),
        for (final item in list)
          CheckboxListTile(
            value: item.isDone,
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
                    'Optional',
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
