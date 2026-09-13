import 'dart:async';

import 'package:dcw_ui/src/theme/dcw_theme.dart';
import 'package:dcw_ui/src/tokens/dcw_motion.dart';
import 'package:dcw_ui/src/tokens/dcw_spacing.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// One destination in a [DcwNavBar].
@immutable
class DcwNavDestination {
  const DcwNavDestination({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    this.badgeCount = 0,
  });

  final String label;

  /// Outlined when idle, filled when selected. The pair is what makes the
  /// current tab readable at a glance without relying on colour alone.
  final IconData icon;
  final IconData selectedIcon;

  /// Shown as a dot with a count. Zero shows nothing.
  final int badgeCount;
}

/// The app's bottom navigation.
///
/// Material's own `NavigationBar` is not used because it brings its own
/// colours, its own indicator shape and its own 80dp height, none of which
/// come from these tokens — and the lint that forbids raw colours cannot see
/// inside it.
///
/// Labels are always shown. A bar of unlabelled glyphs is a guessing game for
/// anyone who has not used the app before, and the two or three words cost
/// nothing.
class DcwNavBar extends StatelessWidget {
  const DcwNavBar({
    required this.destinations,
    required this.currentIndex,
    required this.onSelect,
    super.key,
  });

  final List<DcwNavDestination> destinations;
  final int currentIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceRaised,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: DcwSize.navBar,
          child: Row(
            children: [
              for (var i = 0; i < destinations.length; i++)
                Expanded(
                  child: _Destination(
                    destination: destinations[i],
                    isSelected: i == currentIndex,
                    // Fires on the selected tab too. Tapping the tab you are
                    // already on is how every tabbed app pops back to that
                    // tab's root, and swallowing it here would take that away
                    // from every caller.
                    onTap: () {
                      unawaited(HapticFeedback.selectionClick());
                      onSelect(i);
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Destination extends StatelessWidget {
  const _Destination({
    required this.destination,
    required this.isSelected,
    required this.onTap,
  });

  final DcwNavDestination destination;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final tint = isSelected ? colors.brand : colors.textSecondary;

    return Semantics(
      button: true,
      selected: isSelected,
      label: destination.label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        // A tab is the full column, not the glyph: a 24dp target in a 56dp
        // bar is a miss waiting to happen.
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Badge(
              isLabelVisible: destination.badgeCount > 0,
              label: Text('${destination.badgeCount}'),
              backgroundColor: colors.danger,
              textColor: colors.onDanger,
              child: AnimatedSwitcher(
                duration: DcwMotion.instant,
                child: Icon(
                  isSelected ? destination.selectedIcon : destination.icon,
                  key: ValueKey(isSelected),
                  color: tint,
                  size: DcwSize.iconMd,
                ),
              ),
            ),
            const SizedBox(height: DcwSpacing.xxs),
            Text(
              destination.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.text.labelSmall.copyWith(color: tint),
            ),
          ],
        ),
      ),
    );
  }
}
