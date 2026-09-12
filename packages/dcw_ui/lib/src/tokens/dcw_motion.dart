import 'package:flutter/widgets.dart';

/// Durations and curves.
///
/// Every animated surface in the product uses one of these. A one-off
/// `Duration(milliseconds: 237)` is how an interface ends up feeling
/// inconsistent without anyone being able to say why.
abstract final class DcwMotion {
  /// State changes on a control the finger is already touching.
  static const Duration instant = Duration(milliseconds: 80);

  /// Most transitions: a sheet opening, a card expanding.
  static const Duration quick = Duration(milliseconds: 180);

  /// Page transitions and hero flights.
  static const Duration standard = Duration(milliseconds: 280);

  /// Deliberate, attention-drawing motion. Used rarely.
  static const Duration slow = Duration(milliseconds: 450);

  /// One sweep of a loading shimmer.
  static const Duration shimmer = Duration(milliseconds: 1400);

  /// Entering the screen.
  static const Curve enter = Curves.easeOutCubic;

  /// Leaving it.
  static const Curve exit = Curves.easeInCubic;

  /// Both ends.
  static const Curve standardCurve = Curves.easeInOutCubic;

  /// A small overshoot, for confirmations only.
  static const Curve emphasised = Curves.easeOutBack;

  /// Collapses a duration to zero when the platform asks for reduced motion.
  ///
  /// Respecting this is not optional: for some users animation causes actual
  /// nausea, and the setting exists because they asked for it.
  static Duration respecting(BuildContext context, Duration duration) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
}
