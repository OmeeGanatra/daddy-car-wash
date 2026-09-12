import 'dart:async';

import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:washer/features/jobs/camera_source.dart';
import 'package:washer/features/jobs/job_controller.dart';

/// The four photographs required at one end of the job.
///
/// One tile per angle rather than a free-form gallery, because "four photos"
/// and "four photos of four different sides" are not the same evidence, and
/// only the second settles a dispute about a scratch.
class PhotoSection extends ConsumerWidget {
  const PhotoSection({
    required this.bookingId,
    required this.phase,
    super.key,
  });

  final String bookingId;
  final PhotoPhase phase;

  static const List<PhotoAngle> _angles = [
    PhotoAngle.front,
    PhotoAngle.rear,
    PhotoAngle.left,
    PhotoAngle.right,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final photos = ref.watch(jobPhotosProvider(bookingId));
    final colors = context.colors;
    final taken = {
      for (final photo in photos.value ?? const <JobPhoto>[])
        if (photo.phase == phase) photo.angle,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              phase == PhotoPhase.before ? 'Before photos' : 'After photos',
              style: context.text.headingSmall,
            ),
            const Spacer(),
            Text(
              '${taken.length} of ${_angles.length}',
              style: context.text.bodySmall.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: DcwSpacing.sm),
        Row(
          children: [
            for (final angle in _angles) ...[
              Expanded(
                child: _AngleTile(
                  angle: angle,
                  isTaken: taken.contains(angle),
                  onTap: () => unawaited(
                    _capture(context, ref, angle: angle),
                  ),
                ),
              ),
              if (angle != _angles.last) const SizedBox(width: DcwSpacing.sm),
            ],
          ],
        ),
      ],
    );
  }

  Future<void> _capture(
    BuildContext context,
    WidgetRef ref, {
    required PhotoAngle angle,
  }) async {
    final bytes = await ref.read(cameraSourceProvider).capture();
    if (bytes == null) return;
    await ref
        .read(jobControllerProvider.notifier)
        .addPhoto(
          bookingId: bookingId,
          phase: phase,
          angle: angle,
          bytes: bytes,
        );
  }
}

class _AngleTile extends StatelessWidget {
  const _AngleTile({
    required this.angle,
    required this.isTaken,
    required this.onTap,
  });

  final PhotoAngle angle;
  final bool isTaken;
  final VoidCallback onTap;

  String get _label => switch (angle) {
    PhotoAngle.front => 'Front',
    PhotoAngle.rear => 'Rear',
    PhotoAngle.left => 'Left',
    PhotoAngle.right => 'Right',
    PhotoAngle.interior => 'Inside',
    PhotoAngle.other => 'Other',
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Semantics(
      button: true,
      label: isTaken ? '$_label photo taken. Retake' : 'Take $_label photo',
      excludeSemantics: true,
      child: Material(
        color: isTaken ? colors.onSuccess : colors.surfaceSunken,
        borderRadius: DcwRadius.allMd,
        child: InkWell(
          onTap: onTap,
          borderRadius: DcwRadius.allMd,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: DcwSpacing.md),
            child: Column(
              children: [
                Icon(
                  isTaken
                      ? Icons.check_circle_rounded
                      : Icons.photo_camera_outlined,
                  color: isTaken ? colors.success : colors.textSecondary,
                ),
                const SizedBox(height: DcwSpacing.xxs),
                Text(
                  _label,
                  style: context.text.labelSmall.copyWith(
                    color: isTaken ? colors.success : colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
