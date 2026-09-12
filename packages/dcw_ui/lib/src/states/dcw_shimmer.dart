import 'dart:async';

import 'package:dcw_ui/src/theme/dcw_theme.dart';
import 'package:dcw_ui/src/tokens/dcw_motion.dart';
import 'package:dcw_ui/src/tokens/dcw_spacing.dart';
import 'package:flutter/material.dart';

/// A shimmering placeholder block.
///
/// The spec bans a bare spinner on first paint, and it is right to: a skeleton
/// tells the user what is about to appear and roughly how much of it, so the
/// screen resolves into something they were already expecting.
class DcwShimmer extends StatefulWidget {
  const DcwShimmer({
    this.width,
    this.height = 16,
    this.borderRadius = DcwRadius.allSm,
    super.key,
  });

  /// A circular placeholder, for avatars.
  const DcwShimmer.circle({double size = DcwSize.avatarMd, Key? key})
    : this(
        width: size,
        height: size,
        borderRadius: DcwRadius.allPill,
        key: key,
      );

  final double? width;
  final double height;
  final BorderRadius borderRadius;

  @override
  State<DcwShimmer> createState() => _DcwShimmerState();
}

class _DcwShimmerState extends State<DcwShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: DcwMotion.shimmer,
  );

  @override
  void initState() {
    super.initState();
    // Under reduced motion the placeholder still appears; it simply does not
    // sweep. Removing the block entirely would change the layout.
    if (!WidgetsBinding
        .instance
        .platformDispatcher
        .accessibilityFeatures
        .disableAnimations) {
      // A repeating ticker's future never completes by design.
      unawaited(_controller.repeat());
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return Container(
            width: widget.width,
            height: widget.height,
            decoration: BoxDecoration(
              borderRadius: widget.borderRadius,
              gradient: LinearGradient(
                begin: Alignment(-1 - 2 * _controller.value, 0),
                end: Alignment(1 - 2 * _controller.value, 0),
                colors: [
                  colors.shimmerBase,
                  colors.shimmerHighlight,
                  colors.shimmerBase,
                ],
                stops: const [0.1, 0.5, 0.9],
              ),
            ),
          );
        },
      ),
    );
  }
}
