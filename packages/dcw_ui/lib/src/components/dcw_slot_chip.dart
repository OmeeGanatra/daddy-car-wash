import 'package:dcw_ui/src/l10n/dcw_strings.dart';
import 'package:dcw_ui/src/theme/dcw_theme.dart';
import 'package:dcw_ui/src/tokens/dcw_motion.dart';
import 'package:dcw_ui/src/tokens/dcw_spacing.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Why a slot cannot be booked. Drives both the visual treatment and what
/// assistive tech announces, so a disabled chip explains itself rather than
/// simply refusing to respond.
enum DcwSlotUnavailableReason { none, past, full, insideLeadTime }

/// A selectable time window in the booking funnel.
class DcwSlotChip extends StatelessWidget {
  const DcwSlotChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.remainingCapacity,
    this.unavailable = DcwSlotUnavailableReason.none,
    super.key,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  /// Shown when supply is genuinely tight. Hidden above three, because
  /// "8 left" is not information, it is noise.
  final int? remainingCapacity;

  final DcwSlotUnavailableReason unavailable;

  bool get _isEnabled => unavailable == DcwSlotUnavailableReason.none;

  /// Why assistive tech says the chip will not respond.
  ///
  /// Takes the catalogue rather than being a bare getter, which is what it
  /// was: three English sentences that also disagreed with the three keys
  /// already sitting in `dcw_en.arb` for exactly this — a sighted user was
  /// told "Gone" and a screen-reader user "This time has passed".
  String _unavailableHint(DcwStrings strings) => switch (unavailable) {
    DcwSlotUnavailableReason.none => '',
    DcwSlotUnavailableReason.past => strings.slotPast,
    DcwSlotUnavailableReason.full => strings.slotFullyBooked,
    DcwSlotUnavailableReason.insideLeadTime => strings.slotTooSoon,
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final strings = DcwStrings.of(context);
    final showCapacity =
        _isEnabled && remainingCapacity != null && remainingCapacity! <= 3;

    final background = isSelected
        ? colors.brand
        : _isEnabled
        ? colors.surfaceRaised
        : colors.surfaceSunken;
    final foreground = isSelected
        ? colors.onBrand
        : _isEnabled
        ? colors.textPrimary
        : colors.textDisabled;

    return Semantics(
      button: true,
      selected: isSelected,
      enabled: _isEnabled,
      label: label,
      hint: _isEnabled ? null : _unavailableHint(strings),
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: DcwSize.minTapTarget),
        child: Material(
          color: background,
          borderRadius: DcwRadius.allMd,
          child: InkWell(
            onTap: _isEnabled
                ? () {
                    HapticFeedback.selectionClick().ignore();
                    onTap();
                  }
                : null,
            borderRadius: DcwRadius.allMd,
            child: AnimatedContainer(
              duration: DcwMotion.respecting(context, DcwMotion.instant),
              padding: const EdgeInsets.symmetric(
                horizontal: DcwSpacing.lg,
                vertical: DcwSpacing.md,
              ),
              decoration: BoxDecoration(
                borderRadius: DcwRadius.allMd,
                border: Border.all(
                  color: isSelected ? colors.brand : colors.border,
                  width: isSelected ? 2 : 1,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: context.text.label.copyWith(color: foreground),
                  ),
                  if (showCapacity)
                    Text(
                      strings.slotPlacesLeft(remainingCapacity!),
                      style: context.text.labelSmall.copyWith(
                        color: colors.warning,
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
