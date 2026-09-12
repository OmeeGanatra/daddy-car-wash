import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_ui/src/theme/dcw_theme.dart';
import 'package:dcw_ui/src/tokens/dcw_money.dart';
import 'package:dcw_ui/src/tokens/dcw_spacing.dart';
import 'package:flutter/material.dart';

/// How a price line reads.
enum DcwPriceRowStyle {
  /// A normal charge.
  normal,

  /// A discount. Rendered in success colour with a minus sign.
  discount,

  /// The final total. Heavier, with a rule above it.
  total,

  /// Tax, surge, round-off. Quieter than a normal line.
  subtle,
}

/// One line of a price breakdown.
///
/// The spec requires every line be visible — base, add-ons, travel, surge,
/// coupon, GST, total. This renders exactly one of them, and always with
/// tabular figures so the rupee column stays aligned as digits change.
class DcwPriceRow extends StatelessWidget {
  const DcwPriceRow({
    required this.label,
    required this.amount,
    this.style = DcwPriceRowStyle.normal,
    this.caption,
    this.showExactPaise = false,
    super.key,
  });

  final String label;
  final Paise amount;
  final DcwPriceRowStyle style;

  /// Secondary detail, e.g. "Zone 3" or "1.2x peak".
  final String? caption;

  /// Invoices show paise; a booking summary usually should not.
  final bool showExactPaise;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isTotal = style == DcwPriceRowStyle.total;

    final valueColor = switch (style) {
      DcwPriceRowStyle.discount => colors.success,
      DcwPriceRowStyle.subtle => colors.textSecondary,
      _ => colors.textPrimary,
    };

    final labelStyle = isTotal
        ? context.text.headingSmall
        : context.text.bodyMedium.copyWith(
            color: style == DcwPriceRowStyle.subtle
                ? colors.textSecondary
                : colors.textPrimary,
          );

    final valueStyle = (isTotal ? context.text.headingSmall : context.text.mono)
        .copyWith(color: valueColor);

    final figure = showExactPaise
        ? DcwMoney.formatExact(amount)
        : DcwMoney.format(amount);
    final rendered = style == DcwPriceRowStyle.discount ? '− $figure' : figure;

    return Semantics(
      // Read as one statement rather than two disconnected fragments.
      label: '$label, $rendered',
      excludeSemantics: true,
      child: Column(
        children: [
          if (isTotal)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: DcwSpacing.md),
              child: Divider(color: colors.border),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: DcwSpacing.xs),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: labelStyle),
                      if (caption != null)
                        Text(
                          caption!,
                          style: context.text.labelSmall.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: DcwSpacing.lg),
                Text(rendered, style: valueStyle),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
