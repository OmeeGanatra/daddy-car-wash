import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_ui/src/l10n/dcw_strings.dart';
import 'package:dcw_ui/src/theme/dcw_theme.dart';
import 'package:dcw_ui/src/tokens/dcw_money.dart';
import 'package:dcw_ui/src/tokens/dcw_motion.dart';
import 'package:dcw_ui/src/tokens/dcw_spacing.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// A service in the funnel's second step.
///
/// The price shown is the price for the vehicle already chosen, so a customer
/// never sees a figure that changes when they reach the review screen.
class DcwServiceCard extends StatelessWidget {
  const DcwServiceCard({
    required this.name,
    required this.price,
    required this.durationLabel,
    required this.isSelected,
    required this.onTap,
    this.description,
    this.icon,
    super.key,
  });

  final String name;
  final Paise price;
  final String durationLabel;
  final String? description;
  final IconData? icon;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Semantics(
      button: true,
      selected: isSelected,
      label: '$name, ${DcwMoney.format(price)}, $durationLabel',
      excludeSemantics: true,
      child: Material(
        color: isSelected ? colors.surfaceSunken : colors.surfaceRaised,
        borderRadius: DcwRadius.allLg,
        child: InkWell(
          onTap: () {
            HapticFeedback.selectionClick().ignore();
            onTap();
          },
          borderRadius: DcwRadius.allLg,
          child: AnimatedContainer(
            duration: DcwMotion.respecting(context, DcwMotion.instant),
            padding: const EdgeInsets.all(DcwSpacing.lg),
            decoration: BoxDecoration(
              borderRadius: DcwRadius.allLg,
              border: Border.all(
                color: isSelected ? colors.brand : colors.border,
                width: isSelected ? 2 : 1,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: DcwSize.avatarLg,
                  height: DcwSize.avatarLg,
                  decoration: BoxDecoration(
                    color: colors.surfaceSunken,
                    borderRadius: DcwRadius.allMd,
                  ),
                  child: Icon(
                    icon ?? Icons.local_car_wash_rounded,
                    color: colors.brand,
                  ),
                ),
                const SizedBox(width: DcwSpacing.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: context.text.headingSmall),
                      const SizedBox(height: DcwSpacing.xxs),
                      Row(
                        children: [
                          Icon(
                            Icons.schedule_rounded,
                            size: DcwSize.iconSm,
                            color: colors.textSecondary,
                          ),
                          const SizedBox(width: DcwSpacing.xs),
                          Text(
                            durationLabel,
                            style: context.text.labelSmall.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      if (description != null) ...[
                        const SizedBox(height: DcwSpacing.xs),
                        Text(
                          description!,
                          style: context.text.bodySmall.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: DcwSpacing.md),
                Text(
                  DcwMoney.format(price),
                  style: context.text.headingSmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The funnel's progress indicator.
class DcwStepProgress extends StatelessWidget {
  const DcwStepProgress({
    required this.current,
    required this.total,
    super.key,
  });

  /// One-based.
  final int current;
  final int total;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      label: DcwStrings.of(context).stepOf(current, total),
      excludeSemantics: true,
      child: Row(
        children: [
          for (var i = 1; i <= total; i++) ...[
            Expanded(
              child: AnimatedContainer(
                duration: DcwMotion.respecting(context, DcwMotion.quick),
                height: DcwSpacing.xs,
                decoration: BoxDecoration(
                  color: i <= current ? colors.accent : colors.border,
                  borderRadius: DcwRadius.allPill,
                ),
              ),
            ),
            if (i != total) const SizedBox(width: DcwSpacing.xs),
          ],
        ],
      ),
    );
  }
}
