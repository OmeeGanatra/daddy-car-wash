import 'package:flutter/material.dart';

/// The brand palette.
///
/// These are the only raw colour values in the codebase. Everything else reads
/// semantic roles off the theme, which the `dcw_no_raw_color` lint enforces.
abstract final class DcwPalette {
  /// Deep navy. The brand's anchor — confident, not cutesy.
  static const navy900 = Color(0xFF06121D);
  static const navy800 = Color(0xFF0B1B2B);
  static const navy700 = Color(0xFF13293D);
  static const navy600 = Color(0xFF1D3A52);
  static const navy400 = Color(0xFF456B8A);
  static const navy200 = Color(0xFF9DB4C6);

  /// Electric cyan. Used sparingly — it marks the one thing that matters on a
  /// screen, and loses all of its force the moment it marks two.
  static const cyan600 = Color(0xFF008FBF);
  static const cyan500 = Color(0xFF00C2FF);
  static const cyan300 = Color(0xFF6FDCFF);
  static const cyan100 = Color(0xFFCCF3FF);

  /// Warm white surfaces, rather than a clinical pure white.
  static const warmWhite = Color(0xFFFBFAF8);
  static const warmGrey100 = Color(0xFFF2F0EC);
  static const warmGrey200 = Color(0xFFE4E1DB);
  static const warmGrey400 = Color(0xFFA8A49C);
  static const warmGrey600 = Color(0xFF6B6862);

  static const success = Color(0xFF12A150);
  static const successSurface = Color(0xFFE6F6ED);
  static const warning = Color(0xFFCC8A00);
  static const warningSurface = Color(0xFFFDF3DE);
  static const danger = Color(0xFFD03A2F);
  static const dangerSurface = Color(0xFFFCEBEA);

  static const white = Color(0xFFFFFFFF);
  static const black = Color(0xFF000000);
}

/// Semantic colour roles, resolved per brightness.
///
/// Components read these rather than the palette, so dark mode is a matter of
/// swapping one object and never of branching inside a widget.
@immutable
class DcwColors extends ThemeExtension<DcwColors> {
  const DcwColors({
    required this.brand,
    required this.onBrand,
    required this.accent,
    required this.onAccent,
    required this.surface,
    required this.surfaceRaised,
    required this.surfaceSunken,
    required this.border,
    required this.borderStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textDisabled,
    required this.success,
    required this.onSuccess,
    required this.warning,
    required this.onWarning,
    required this.danger,
    required this.onDanger,
    required this.shimmerBase,
    required this.shimmerHighlight,
    required this.scrim,
  });

  factory DcwColors.light() => const DcwColors(
    brand: DcwPalette.navy800,
    onBrand: DcwPalette.white,
    accent: DcwPalette.cyan500,
    onAccent: DcwPalette.navy900,
    surface: DcwPalette.warmWhite,
    surfaceRaised: DcwPalette.white,
    surfaceSunken: DcwPalette.warmGrey100,
    border: DcwPalette.warmGrey200,
    borderStrong: DcwPalette.warmGrey400,
    textPrimary: DcwPalette.navy900,
    textSecondary: DcwPalette.warmGrey600,
    textDisabled: DcwPalette.warmGrey400,
    success: DcwPalette.success,
    onSuccess: DcwPalette.successSurface,
    warning: DcwPalette.warning,
    onWarning: DcwPalette.warningSurface,
    danger: DcwPalette.danger,
    onDanger: DcwPalette.dangerSurface,
    shimmerBase: DcwPalette.warmGrey100,
    shimmerHighlight: DcwPalette.warmGrey200,
    scrim: Color(0x800B1B2B),
  );

  factory DcwColors.dark() => const DcwColors(
    brand: DcwPalette.cyan500,
    onBrand: DcwPalette.navy900,
    accent: DcwPalette.cyan300,
    onAccent: DcwPalette.navy900,
    surface: DcwPalette.navy900,
    surfaceRaised: DcwPalette.navy800,
    surfaceSunken: Color(0xFF03090F),
    border: DcwPalette.navy700,
    borderStrong: DcwPalette.navy600,
    textPrimary: DcwPalette.warmWhite,
    textSecondary: DcwPalette.navy200,
    textDisabled: DcwPalette.navy400,
    success: Color(0xFF3ECF7E),
    onSuccess: Color(0xFF0A2A18),
    warning: Color(0xFFF0B429),
    onWarning: Color(0xFF2E2107),
    danger: Color(0xFFF06A5E),
    onDanger: Color(0xFF2E0F0C),
    shimmerBase: DcwPalette.navy700,
    shimmerHighlight: DcwPalette.navy600,
    scrim: Color(0xB3000000),
  );

  final Color brand;
  final Color onBrand;
  final Color accent;
  final Color onAccent;
  final Color surface;
  final Color surfaceRaised;
  final Color surfaceSunken;
  final Color border;
  final Color borderStrong;
  final Color textPrimary;
  final Color textSecondary;
  final Color textDisabled;
  final Color success;
  final Color onSuccess;
  final Color warning;
  final Color onWarning;
  final Color danger;
  final Color onDanger;
  final Color shimmerBase;
  final Color shimmerHighlight;
  final Color scrim;

  @override
  DcwColors copyWith({
    Color? brand,
    Color? onBrand,
    Color? accent,
    Color? onAccent,
    Color? surface,
    Color? surfaceRaised,
    Color? surfaceSunken,
    Color? border,
    Color? borderStrong,
    Color? textPrimary,
    Color? textSecondary,
    Color? textDisabled,
    Color? success,
    Color? onSuccess,
    Color? warning,
    Color? onWarning,
    Color? danger,
    Color? onDanger,
    Color? shimmerBase,
    Color? shimmerHighlight,
    Color? scrim,
  }) => DcwColors(
    brand: brand ?? this.brand,
    onBrand: onBrand ?? this.onBrand,
    accent: accent ?? this.accent,
    onAccent: onAccent ?? this.onAccent,
    surface: surface ?? this.surface,
    surfaceRaised: surfaceRaised ?? this.surfaceRaised,
    surfaceSunken: surfaceSunken ?? this.surfaceSunken,
    border: border ?? this.border,
    borderStrong: borderStrong ?? this.borderStrong,
    textPrimary: textPrimary ?? this.textPrimary,
    textSecondary: textSecondary ?? this.textSecondary,
    textDisabled: textDisabled ?? this.textDisabled,
    success: success ?? this.success,
    onSuccess: onSuccess ?? this.onSuccess,
    warning: warning ?? this.warning,
    onWarning: onWarning ?? this.onWarning,
    danger: danger ?? this.danger,
    onDanger: onDanger ?? this.onDanger,
    shimmerBase: shimmerBase ?? this.shimmerBase,
    shimmerHighlight: shimmerHighlight ?? this.shimmerHighlight,
    scrim: scrim ?? this.scrim,
  );

  @override
  DcwColors lerp(ThemeExtension<DcwColors>? other, double t) {
    if (other is! DcwColors) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return DcwColors(
      brand: mix(brand, other.brand),
      onBrand: mix(onBrand, other.onBrand),
      accent: mix(accent, other.accent),
      onAccent: mix(onAccent, other.onAccent),
      surface: mix(surface, other.surface),
      surfaceRaised: mix(surfaceRaised, other.surfaceRaised),
      surfaceSunken: mix(surfaceSunken, other.surfaceSunken),
      border: mix(border, other.border),
      borderStrong: mix(borderStrong, other.borderStrong),
      textPrimary: mix(textPrimary, other.textPrimary),
      textSecondary: mix(textSecondary, other.textSecondary),
      textDisabled: mix(textDisabled, other.textDisabled),
      success: mix(success, other.success),
      onSuccess: mix(onSuccess, other.onSuccess),
      warning: mix(warning, other.warning),
      onWarning: mix(onWarning, other.onWarning),
      danger: mix(danger, other.danger),
      onDanger: mix(onDanger, other.onDanger),
      shimmerBase: mix(shimmerBase, other.shimmerBase),
      shimmerHighlight: mix(shimmerHighlight, other.shimmerHighlight),
      scrim: mix(scrim, other.scrim),
    );
  }
}
