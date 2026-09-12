import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_ui/src/theme/dcw_theme.dart';
import 'package:dcw_ui/src/tokens/dcw_spacing.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// A vehicle in a list or a picker.
class DcwVehicleCard extends StatelessWidget {
  const DcwVehicleCard({
    required this.title,
    required this.registration,
    required this.vehicleClass,
    this.subtitle,
    this.isSelected = false,
    this.isDefault = false,
    this.onTap,
    this.trailing,
    super.key,
  });

  /// "Honda City (2021)".
  final String title;

  /// Formatted as it appears on the car: "MH 12 AB 1234".
  final String registration;

  final VehicleClass vehicleClass;
  final String? subtitle;
  final bool isSelected;
  final bool isDefault;
  final VoidCallback? onTap;
  final Widget? trailing;

  IconData get _icon => switch (vehicleClass) {
    VehicleClass.bike => Icons.two_wheeler_rounded,
    VehicleClass.suv => Icons.airport_shuttle_rounded,
    VehicleClass.luxury => Icons.directions_car_filled_rounded,
    _ => Icons.directions_car_rounded,
  };

  String get _className => switch (vehicleClass) {
    VehicleClass.hatchback => 'Hatchback',
    VehicleClass.sedan => 'Sedan',
    VehicleClass.suv => 'SUV',
    VehicleClass.luxury => 'Luxury',
    VehicleClass.bike => 'Two wheeler',
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Semantics(
      button: onTap != null,
      selected: isSelected,
      // Read as one phrase. The registration is spelled out rather than
      // announced as a word, since "MH12AB1234" is meaningless spoken whole.
      label:
          '$title, $_className, '
          '${registration.split('').join(' ')}'
          '${isDefault ? ', default' : ''}',
      excludeSemantics: true,
      child: Material(
        color: isSelected ? colors.surfaceSunken : colors.surfaceRaised,
        borderRadius: DcwRadius.allLg,
        child: InkWell(
          onTap: onTap == null
              ? null
              : () {
                  HapticFeedback.selectionClick().ignore();
                  onTap!();
                },
          borderRadius: DcwRadius.allLg,
          child: Container(
            padding: const EdgeInsets.all(DcwSpacing.lg),
            decoration: BoxDecoration(
              borderRadius: DcwRadius.allLg,
              border: Border.all(
                color: isSelected ? colors.brand : colors.border,
                width: isSelected ? 2 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: DcwSize.avatarLg,
                  height: DcwSize.avatarLg,
                  decoration: BoxDecoration(
                    color: colors.surfaceSunken,
                    borderRadius: DcwRadius.allMd,
                  ),
                  child: Icon(_icon, color: colors.brand),
                ),
                const SizedBox(width: DcwSpacing.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              title,
                              style: context.text.headingSmall,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (isDefault) ...[
                            const SizedBox(width: DcwSpacing.sm),
                            _DefaultBadge(),
                          ],
                        ],
                      ),
                      const SizedBox(height: DcwSpacing.xxs),
                      Text(
                        registration,
                        style: context.text.mono.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                      Text(
                        subtitle ?? _className,
                        style: context.text.labelSmall.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                ?trailing,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DefaultBadge extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: DcwSpacing.sm,
        vertical: DcwSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceSunken,
        borderRadius: DcwRadius.allPill,
      ),
      child: Text(
        'Default',
        style: context.text.labelSmall.copyWith(color: colors.textSecondary),
      ),
    );
  }
}
