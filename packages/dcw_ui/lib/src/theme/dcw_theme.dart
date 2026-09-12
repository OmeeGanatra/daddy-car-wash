import 'package:dcw_ui/src/tokens/dcw_colors.dart';
import 'package:dcw_ui/src/tokens/dcw_spacing.dart';
import 'package:dcw_ui/src/tokens/dcw_typography.dart';
import 'package:flutter/material.dart';

/// Builds the app themes.
///
/// Material 3, with dynamic colour deliberately off: this is a service people
/// trust with their car, and a brand that changes colour with the user's
/// wallpaper reads as less serious, not more personal.
abstract final class DcwTheme {
  static ThemeData light() => _build(DcwColors.light(), Brightness.light);
  static ThemeData dark() => _build(DcwColors.dark(), Brightness.dark);

  static ThemeData _build(DcwColors colors, Brightness brightness) {
    final type = DcwTypography.forColor(colors.textPrimary);

    final scheme = ColorScheme(
      brightness: brightness,
      primary: colors.brand,
      onPrimary: colors.onBrand,
      secondary: colors.accent,
      onSecondary: colors.onAccent,
      error: colors.danger,
      onError: colors.onDanger,
      surface: colors.surface,
      onSurface: colors.textPrimary,
      outline: colors.border,
      outlineVariant: colors.borderStrong,
      scrim: colors.scrim,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: colors.surface,
      splashFactory: InkSparkle.splashFactory,
      extensions: [colors, type],
      textTheme: TextTheme(
        displayLarge: type.displayLarge,
        displaySmall: type.displaySmall,
        headlineLarge: type.headingLarge,
        headlineMedium: type.headingMedium,
        headlineSmall: type.headingSmall,
        bodyLarge: type.bodyLarge,
        bodyMedium: type.bodyMedium,
        bodySmall: type.bodySmall,
        labelLarge: type.label,
        labelSmall: type.labelSmall,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: colors.surface,
        foregroundColor: colors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
        titleTextStyle: type.headingMedium,
      ),
      dividerTheme: DividerThemeData(
        color: colors.border,
        thickness: 1,
        space: 1,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colors.surfaceRaised,
        surfaceTintColor: DcwPalette.white.withValues(alpha: 0),
        shape: const RoundedRectangleBorder(borderRadius: DcwRadius.sheet),
        showDragHandle: true,
      ),
      cardTheme: CardThemeData(
        color: colors.surfaceRaised,
        surfaceTintColor: DcwPalette.white.withValues(alpha: 0),
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: DcwRadius.allLg,
          side: BorderSide(color: colors.border),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: colors.textPrimary,
        contentTextStyle: type.bodyMedium.copyWith(color: colors.surface),
        behavior: SnackBarBehavior.floating,
        shape: const RoundedRectangleBorder(borderRadius: DcwRadius.allMd),
      ),
      // Every async surface supplies its own shimmer; a bare spinner on first
      // paint is banned by the spec.
      progressIndicatorTheme: ProgressIndicatorThemeData(color: colors.accent),
    );
  }
}

/// Terse access to the design system from any widget.
extension DcwThemeContext on BuildContext {
  /// Semantic colours for the active brightness.
  DcwColors get colors => Theme.of(this).extension<DcwColors>()!;

  /// The type ramp.
  DcwTypography get text => Theme.of(this).extension<DcwTypography>()!;

  /// True when the platform has asked for reduced motion.
  bool get reduceMotion => MediaQuery.disableAnimationsOf(this);

  /// True when the user has scaled text up far enough that horizontal layouts
  /// need to become vertical ones.
  bool get isLargeTextScale =>
      MediaQuery.textScalerOf(this).scale(15) > 15 * 1.3;
}
