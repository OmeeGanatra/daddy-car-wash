import 'dart:async';

import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:washer/features/outbox/outbox_controller.dart';

/// Says plainly when work has not reached the server.
///
/// A washer who ticked a checklist in a basement deserves to know the app is
/// still carrying it, rather than discovering at the gate that the job will
/// not complete. Silence here is the failure mode: work that quietly never
/// arrives is indistinguishable from work never done.
class OutboxBanner extends ConsumerWidget {
  const OutboxBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(outboxProvider);
    if (summary.isClear) return const SizedBox.shrink();

    final colors = context.colors;
    final isDead = summary.dead > 0;

    return Padding(
      padding: const EdgeInsets.only(bottom: DcwSpacing.lg),
      child: Container(
        padding: const EdgeInsets.all(DcwSpacing.md),
        decoration: BoxDecoration(
          color: isDead ? colors.onDanger : colors.onWarning,
          borderRadius: DcwRadius.allMd,
        ),
        child: Row(
          children: [
            Icon(
              isDead
                  ? Icons.error_outline_rounded
                  : Icons.cloud_upload_outlined,
              color: isDead ? colors.danger : colors.warning,
            ),
            const SizedBox(width: DcwSpacing.sm),
            Expanded(
              child: Text(
                isDead
                    ? '${summary.dead} ${_things(summary.dead)} could not be '
                          'uploaded. Tell your supervisor.'
                    : '${summary.pending} ${_things(summary.pending)} waiting '
                          'to upload. They will send when you have signal.',
                style: context.text.bodySmall.copyWith(
                  color: isDead ? colors.danger : colors.warning,
                ),
              ),
            ),
            if (!isDead)
              TextButton(
                onPressed: () =>
                    unawaited(ref.read(outboxProvider.notifier).flush()),
                child: const Text('Retry'),
              ),
          ],
        ),
      ),
    );
  }

  String _things(int count) => count == 1 ? 'change' : 'changes';
}
