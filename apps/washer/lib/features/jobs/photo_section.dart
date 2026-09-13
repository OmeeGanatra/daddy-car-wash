import 'dart:async';

import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:washer/features/jobs/camera_source.dart';
import 'package:washer/features/jobs/job_controller.dart';
import 'package:washer/features/outbox/pending_work.dart';
import 'package:washer/src/l10n/app_strings.dart';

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
    final s = AppStrings.of(context);
    final photos = ref.watch(jobPhotosProvider(bookingId));
    final colors = context.colors;
    final uploaded = {
      for (final photo in photos.value ?? const <JobPhoto>[])
        if (photo.phase == phase) photo.angle,
    };
    // A photograph waiting to upload counts as taken for display. Showing an
    // empty tile would have the washer photograph the same panel twice.
    final queued = ref.watch(pendingWorkProvider(bookingId)).anglesFor(phase);
    final taken = {...uploaded, ...queued};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              phase == PhotoPhase.before ? s.photosBefore : s.photosAfter,
              style: context.text.headingSmall,
            ),
            const Spacer(),
            Text(
              s.photosProgress(taken.length, _angles.length),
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
                  isWaiting: queued.contains(angle),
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
    required this.isWaiting,
    required this.onTap,
  });

  final PhotoAngle angle;
  final bool isTaken;

  /// Taken, but not yet on the server.
  final bool isWaiting;
  final VoidCallback onTap;

  /// Which side of the car this is, in the washer's language.
  ///
  /// Takes the catalogue rather than being a getter: `angleFront` and its five
  /// siblings were already translated in `app_hi.arb`, and this switch
  /// returned English past all of them. See DECISIONS.md D135.
  String _label(AppStrings s) => switch (angle) {
    PhotoAngle.front => s.angleFront,
    PhotoAngle.rear => s.angleRear,
    PhotoAngle.left => s.angleLeft,
    PhotoAngle.right => s.angleRight,
    PhotoAngle.interior => s.angleInterior,
    PhotoAngle.other => s.angleOther,
  };

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = context.colors;
    final angleLabel = _label(s);

    return Semantics(
      button: true,
      label: switch ((isTaken, isWaiting)) {
        (true, true) => s.photoWaiting(angleLabel),
        (true, false) => s.photoTaken(angleLabel),
        _ => s.photoTake(angleLabel),
      },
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
                  switch ((isTaken, isWaiting)) {
                    (true, true) => Icons.cloud_upload_outlined,
                    (true, false) => Icons.check_circle_rounded,
                    _ => Icons.photo_camera_outlined,
                  },
                  color: isTaken ? colors.success : colors.textSecondary,
                ),
                const SizedBox(height: DcwSpacing.xxs),
                Text(
                  angleLabel,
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
