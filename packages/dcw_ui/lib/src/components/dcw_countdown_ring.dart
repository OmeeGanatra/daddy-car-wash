import 'dart:async';
import 'package:dcw_ui/src/l10n/dcw_strings.dart';

import 'package:dcw_ui/src/theme/dcw_theme.dart';
import 'package:flutter/material.dart';

/// A shrinking ring with the seconds remaining in the middle.
///
/// Used on the washer's offer card, where the window is 45 seconds. Drives
/// itself from a deadline rather than a duration, so it stays correct if the
/// widget rebuilds, the app is backgrounded, or the offer arrived while the
/// phone was locked.
class DcwCountdownRing extends StatefulWidget {
  const DcwCountdownRing({
    required this.deadline,
    required this.total,
    this.size = 64,
    this.onExpired,
    super.key,
  });

  /// When the offer stops being acceptable. Server-issued.
  final DateTime deadline;

  /// The full window, used to compute how much ring to draw.
  final Duration total;

  final double size;
  final VoidCallback? onExpired;

  @override
  State<DcwCountdownRing> createState() => _DcwCountdownRingState();
}

class _DcwCountdownRingState extends State<DcwCountdownRing> {
  Timer? _timer;
  late Duration _remaining = _computeRemaining();
  bool _notified = false;

  Duration _computeRemaining() {
    final left = widget.deadline.difference(DateTime.now());
    return left.isNegative ? Duration.zero : left;
  }

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 200), (_) {
      final next = _computeRemaining();
      if (!mounted) return;
      setState(() => _remaining = next);
      if (next == Duration.zero && !_notified) {
        _notified = true;
        widget.onExpired?.call();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final seconds = (_remaining.inMilliseconds / 1000).ceil();
    final fraction = widget.total.inMilliseconds == 0
        ? 0.0
        : (_remaining.inMilliseconds / widget.total.inMilliseconds).clamp(
            0.0,
            1.0,
          );

    // Urgency is carried by colour as well as by the number, because a washer
    // glances at this while holding a bucket.
    final ringColor = fraction > 0.5
        ? colors.success
        : fraction > 0.25
        ? colors.warning
        : colors.danger;

    return Semantics(
      label: DcwStrings.of(context).offerSecondsToAccept(seconds),
      liveRegion: true,
      excludeSemantics: true,
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            SizedBox.expand(
              child: CircularProgressIndicator(
                value: fraction,
                strokeWidth: 4,
                backgroundColor: colors.surfaceSunken,
                valueColor: AlwaysStoppedAnimation(ringColor),
              ),
            ),
            Text(
              '$seconds',
              style: context.text.headingSmall.copyWith(color: ringColor),
            ),
          ],
        ),
      ),
    );
  }
}
