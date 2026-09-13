import 'package:dcw_ui/src/l10n/dcw_strings.dart';
import 'package:dcw_ui/src/theme/dcw_theme.dart';
import 'package:dcw_ui/src/tokens/dcw_motion.dart';
import 'package:dcw_ui/src/tokens/dcw_spacing.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Visual weight of a button, which is really a statement about how many of
/// them may appear on one screen.
enum DcwButtonVariant {
  /// The one action the screen exists for. At most one per screen.
  primary,

  /// A real alternative to the primary action.
  secondary,

  /// Tertiary. Carries no chrome of its own.
  ghost,

  /// Irreversible or costly. Never the default focus.
  destructive,
}

enum DcwButtonSize { sm, md, lg }

/// The product's button.
///
/// Handles its own loading state rather than leaving callers to swap in a
/// spinner, because the two common bugs — a button that resizes when it
/// starts loading, and one that can be pressed twice before the first press
/// resolves — are both avoidable here, once.
class DcwButton extends StatelessWidget {
  const DcwButton({
    required this.label,
    required this.onPressed,
    this.variant = DcwButtonVariant.primary,
    this.size = DcwButtonSize.md,
    this.icon,
    this.isLoading = false,
    this.isFullWidth = false,
    this.semanticLabel,
    super.key,
  });

  final String label;

  /// Null disables the button. A disabled button still reports its label to
  /// assistive tech, so the user learns what is unavailable rather than that
  /// nothing is there.
  final VoidCallback? onPressed;

  final DcwButtonVariant variant;
  final DcwButtonSize size;
  final IconData? icon;
  final bool isLoading;
  final bool isFullWidth;
  final String? semanticLabel;

  bool get _isEnabled => onPressed != null && !isLoading;

  double get _height => switch (size) {
    DcwButtonSize.sm => DcwSize.buttonSm,
    DcwButtonSize.md => DcwSize.buttonMd,
    DcwButtonSize.lg => DcwSize.buttonLg,
  };

  EdgeInsets get _padding => switch (size) {
    DcwButtonSize.sm => const EdgeInsets.symmetric(horizontal: DcwSpacing.md),
    DcwButtonSize.md => const EdgeInsets.symmetric(horizontal: DcwSpacing.xl),
    DcwButtonSize.lg => const EdgeInsets.symmetric(horizontal: DcwSpacing.xxl),
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    final (background, foreground, border) = switch (variant) {
      DcwButtonVariant.primary => (colors.brand, colors.onBrand, null),
      DcwButtonVariant.secondary => (
        colors.surfaceRaised,
        colors.textPrimary,
        colors.borderStrong,
      ),
      DcwButtonVariant.ghost => (
        colors.surfaceRaised.withValues(alpha: 0),
        colors.brand,
        null,
      ),
      DcwButtonVariant.destructive => (colors.danger, colors.onDanger, null),
    };

    final effectiveBackground = _isEnabled ? background : colors.surfaceSunken;
    final effectiveForeground = _isEnabled ? foreground : colors.textDisabled;

    final labelStyle =
        (size == DcwButtonSize.sm
                ? context.text.labelSmall
                : context.text.label)
            .copyWith(color: effectiveForeground);

    return Semantics(
      button: true,
      enabled: _isEnabled,
      label: semanticLabel ?? label,
      // Announced so a screen reader user knows the tap registered and the
      // app is working, rather than that nothing happened.
      hint: isLoading ? DcwStrings.of(context).loading : null,
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: DcwSize.minTapTarget,
          minWidth: isFullWidth ? double.infinity : DcwSize.minTapTarget,
        ),
        child: Material(
          color: effectiveBackground,
          borderRadius: DcwRadius.allMd,
          child: InkWell(
            onTap: _isEnabled
                ? () {
                    // ignore() rather than await: a haptic that fails on a
                    // device without a taptic engine must not surface as an
                    // error or delay the tap it accompanies.
                    HapticFeedback.selectionClick().ignore();
                    onPressed!.call();
                  }
                : null,
            borderRadius: DcwRadius.allMd,
            child: AnimatedContainer(
              duration: DcwMotion.respecting(context, DcwMotion.instant),
              height: _height,
              padding: _padding,
              decoration: BoxDecoration(
                borderRadius: DcwRadius.allMd,
                border: border == null
                    ? null
                    : Border.all(
                        color: _isEnabled ? border : colors.border,
                      ),
              ),
              child: Row(
                mainAxisSize: isFullWidth ? MainAxisSize.max : MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (isLoading)
                    SizedBox(
                      width: DcwSize.iconMd,
                      height: DcwSize.iconMd,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: effectiveForeground,
                      ),
                    )
                  else if (icon != null)
                    Icon(
                      icon,
                      size: DcwSize.iconMd,
                      color: effectiveForeground,
                    ),
                  if (isLoading || icon != null)
                    const SizedBox(width: DcwSpacing.sm),
                  Flexible(
                    child: Text(
                      label,
                      style: labelStyle,
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
