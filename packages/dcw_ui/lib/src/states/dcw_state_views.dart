import 'package:dcw_ui/src/components/dcw_button.dart';
import 'package:dcw_ui/src/l10n/dcw_strings.dart';
import 'package:dcw_ui/src/theme/dcw_theme.dart';
import 'package:dcw_ui/src/tokens/dcw_spacing.dart';
import 'package:flutter/material.dart';

/// Shown when a surface loaded successfully and there is genuinely nothing
/// there.
///
/// Distinct from an error on purpose: "you have no bookings yet" and "we could
/// not load your bookings" demand completely different things of the user, and
/// conflating them is how people end up retrying something that worked.
class DcwEmptyState extends StatelessWidget {
  const DcwEmptyState({
    required this.title,
    this.message,
    this.icon,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final String title;
  final String? message;
  final IconData? icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(DcwSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 48, color: colors.textDisabled),
              const SizedBox(height: DcwSpacing.lg),
            ],
            Text(
              title,
              style: context.text.headingSmall,
              textAlign: TextAlign.center,
            ),
            if (message != null) ...[
              const SizedBox(height: DcwSpacing.sm),
              Text(
                message!,
                style: context.text.bodyMedium.copyWith(
                  color: colors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: DcwSpacing.xl),
              DcwButton(
                label: actionLabel!,
                onPressed: onAction,
                variant: DcwButtonVariant.secondary,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Shown when a surface failed to load. Always offers a retry — an error the
/// user cannot act on is just a dead end.
class DcwErrorState extends StatelessWidget {
  const DcwErrorState({
    required this.title,
    required this.onRetry,
    this.message,
    this.retryLabel,
    super.key,
  });

  final String title;
  final String? message;
  final VoidCallback onRetry;

  /// Overrides the default. Nullable because the default is not a constant:
  /// "Try again" is `tryAgain` in the reader's language, which needs a
  /// context, which a const constructor does not have.
  final String? retryLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(DcwSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_rounded, size: 48, color: colors.danger),
            const SizedBox(height: DcwSpacing.lg),
            Text(
              title,
              style: context.text.headingSmall,
              textAlign: TextAlign.center,
            ),
            if (message != null) ...[
              const SizedBox(height: DcwSpacing.sm),
              Text(
                message!,
                style: context.text.bodyMedium.copyWith(
                  color: colors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: DcwSpacing.xl),
            DcwButton(
              label: retryLabel ?? DcwStrings.of(context).tryAgain,
              onPressed: onRetry,
              icon: Icons.refresh_rounded,
              variant: DcwButtonVariant.secondary,
            ),
          ],
        ),
      ),
    );
  }
}

/// Renders exactly one of the four states every async surface must have.
///
/// Deliberately takes plain flags rather than a Riverpod AsyncValue, so the
/// design system stays free of a state-management dependency and can be
/// widget-tested without a ProviderScope.
class DcwAsyncView extends StatelessWidget {
  const DcwAsyncView({
    required this.isLoading,
    required this.hasError,
    required this.isEmpty,
    required this.loading,
    required this.error,
    required this.empty,
    required this.loaded,
    super.key,
  });

  final bool isLoading;
  final bool hasError;
  final bool isEmpty;

  /// A skeleton of the loaded layout, never a bare spinner.
  final WidgetBuilder loading;
  final WidgetBuilder error;
  final WidgetBuilder empty;
  final WidgetBuilder loaded;

  @override
  Widget build(BuildContext context) {
    // Order matters. An error while stale data is on screen is still an error,
    // and an empty result is not a failure.
    if (isLoading) return loading(context);
    if (hasError) return error(context);
    if (isEmpty) return empty(context);
    return loaded(context);
  }
}
