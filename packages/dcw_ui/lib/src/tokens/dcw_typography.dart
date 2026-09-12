import 'package:flutter/material.dart';

/// The type ramp.
///
/// Headers are a bold geometric sans; body is a clean UI sans. Font families
/// are named in one place so bundling the real faces later is a single change
/// rather than a sweep through every style.
@immutable
class DcwTypography extends ThemeExtension<DcwTypography> {
  const DcwTypography({
    required this.displayLarge,
    required this.displaySmall,
    required this.headingLarge,
    required this.headingMedium,
    required this.headingSmall,
    required this.bodyLarge,
    required this.bodyMedium,
    required this.bodySmall,
    required this.label,
    required this.labelSmall,
    required this.mono,
  });

  /// Built against a colour so every style arrives already legible; components
  /// never need to remember to set one.
  factory DcwTypography.forColor(Color color) {
    // Applied rather than passed, so that while the faces are unbundled the
    // styles carry no fontFamily at all — and naming them later is still a
    // one-line change in exactly one place.
    TextStyle withFamily(TextStyle base, String? family) =>
        family == null ? base : base.copyWith(fontFamily: family);

    TextStyle heading(
      double size,
      double height,
      FontWeight weight, [
      double tracking = -0.2,
    ]) => withFamily(
      TextStyle(
        fontSize: size,
        height: height / size,
        fontWeight: weight,
        letterSpacing: tracking,
        color: color,
      ),
      headingFamily,
    );
    TextStyle body(
      double size,
      double height,
      FontWeight weight, [
      double tracking = 0,
    ]) => withFamily(
      TextStyle(
        fontSize: size,
        height: height / size,
        fontWeight: weight,
        letterSpacing: tracking,
        color: color,
      ),
      bodyFamily,
    );

    return DcwTypography(
      displayLarge: heading(40, 46, FontWeight.w800, -0.8),
      displaySmall: heading(32, 38, FontWeight.w800, -0.6),
      headingLarge: heading(26, 32, FontWeight.w700, -0.4),
      headingMedium: heading(21, 27, FontWeight.w700, -0.3),
      headingSmall: heading(17, 23, FontWeight.w700),
      bodyLarge: body(17, 25, FontWeight.w400),
      bodyMedium: body(15, 22, FontWeight.w400),
      bodySmall: body(13, 19, FontWeight.w400),
      label: body(15, 20, FontWeight.w600, 0.1),
      labelSmall: body(12, 16, FontWeight.w600, 0.4),
      // Tabular figures keep a price column aligned as digits change.
      mono: body(15, 22, FontWeight.w500).copyWith(
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }

  /// Swap these two once the real faces are licensed and bundled.
  static const String? headingFamily = null;
  static const String? bodyFamily = null;

  final TextStyle displayLarge;
  final TextStyle displaySmall;
  final TextStyle headingLarge;
  final TextStyle headingMedium;
  final TextStyle headingSmall;
  final TextStyle bodyLarge;
  final TextStyle bodyMedium;
  final TextStyle bodySmall;
  final TextStyle label;
  final TextStyle labelSmall;

  /// Tabular figures. Use for money, codes, counts and timers.
  final TextStyle mono;

  @override
  DcwTypography copyWith({
    TextStyle? displayLarge,
    TextStyle? displaySmall,
    TextStyle? headingLarge,
    TextStyle? headingMedium,
    TextStyle? headingSmall,
    TextStyle? bodyLarge,
    TextStyle? bodyMedium,
    TextStyle? bodySmall,
    TextStyle? label,
    TextStyle? labelSmall,
    TextStyle? mono,
  }) => DcwTypography(
    displayLarge: displayLarge ?? this.displayLarge,
    displaySmall: displaySmall ?? this.displaySmall,
    headingLarge: headingLarge ?? this.headingLarge,
    headingMedium: headingMedium ?? this.headingMedium,
    headingSmall: headingSmall ?? this.headingSmall,
    bodyLarge: bodyLarge ?? this.bodyLarge,
    bodyMedium: bodyMedium ?? this.bodyMedium,
    bodySmall: bodySmall ?? this.bodySmall,
    label: label ?? this.label,
    labelSmall: labelSmall ?? this.labelSmall,
    mono: mono ?? this.mono,
  );

  @override
  DcwTypography lerp(ThemeExtension<DcwTypography>? other, double t) {
    if (other is! DcwTypography) return this;
    return DcwTypography(
      displayLarge: TextStyle.lerp(displayLarge, other.displayLarge, t)!,
      displaySmall: TextStyle.lerp(displaySmall, other.displaySmall, t)!,
      headingLarge: TextStyle.lerp(headingLarge, other.headingLarge, t)!,
      headingMedium: TextStyle.lerp(headingMedium, other.headingMedium, t)!,
      headingSmall: TextStyle.lerp(headingSmall, other.headingSmall, t)!,
      bodyLarge: TextStyle.lerp(bodyLarge, other.bodyLarge, t)!,
      bodyMedium: TextStyle.lerp(bodyMedium, other.bodyMedium, t)!,
      bodySmall: TextStyle.lerp(bodySmall, other.bodySmall, t)!,
      label: TextStyle.lerp(label, other.label, t)!,
      labelSmall: TextStyle.lerp(labelSmall, other.labelSmall, t)!,
      mono: TextStyle.lerp(mono, other.mono, t)!,
    );
  }
}
