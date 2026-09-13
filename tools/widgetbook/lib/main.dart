import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:widgetbook/widgetbook.dart';

void main() => runApp(const DesignSystemBook());

/// Visual gallery for `dcw_ui`.
///
/// Every component appears in every state it can occupy, under both
/// brightnesses and at both text scales, because "does this survive 200% text"
/// is a question best answered before a screen ships rather than after a
/// support ticket.
class DesignSystemBook extends StatelessWidget {
  const DesignSystemBook({super.key});

  @override
  Widget build(BuildContext context) {
    return Widgetbook.material(
      addons: [
        ThemeAddon<ThemeData>(
          themes: [
            WidgetbookTheme(name: 'Light', data: DcwTheme.light()),
            WidgetbookTheme(name: 'Dark', data: DcwTheme.dark()),
          ],
          themeBuilder: (context, theme, child) =>
              Theme(data: theme, child: child),
        ),
        // Defaults span 1.0 to 2.0, which is exactly the accessibility ceiling
        // the spec requires every screen to survive without clipping.
        TextScaleAddon(),
        ViewportAddon([
          Viewports.none,
          ...IosViewports.all,
          ...AndroidViewports.all,
        ]),
      ],
      directories: [
        WidgetbookCategory(
          name: 'Actions',
          children: [_buttons()],
        ),
        WidgetbookCategory(
          name: 'Input',
          children: [_textFields(), _otpFields(), _slotChips()],
        ),
        WidgetbookCategory(
          name: 'Navigation',
          children: [_navBar()],
        ),
        WidgetbookCategory(
          name: 'Cards',
          children: [_serviceCards(), _vehicleCards()],
        ),
        WidgetbookCategory(
          name: 'Money',
          children: [_priceBreakdown()],
        ),
        WidgetbookCategory(
          name: 'States',
          children: [_states()],
        ),
        WidgetbookCategory(
          name: 'Job',
          children: [_countdown()],
        ),
        WidgetbookCategory(
          name: 'Chrome',
          children: [_splash()],
        ),
      ],
    );
  }

  WidgetbookComponent _buttons() => WidgetbookComponent(
    name: 'DcwButton',
    useCases: [
      for (final variant in DcwButtonVariant.values)
        WidgetbookUseCase(
          name: variant.name,
          builder: (context) => _Stack(
            children: [
              for (final size in DcwButtonSize.values)
                DcwButton(
                  label: 'Confirm booking',
                  onPressed: () {},
                  variant: variant,
                  size: size,
                ),
              DcwButton(
                label: 'Loading',
                onPressed: () {},
                variant: variant,
                isLoading: true,
              ),
              DcwButton(
                label: 'Disabled',
                onPressed: null,
                variant: variant,
              ),
              DcwButton(
                label: 'With icon',
                onPressed: () {},
                variant: variant,
                icon: Icons.local_car_wash_rounded,
              ),
            ],
          ),
        ),
    ],
  );

  WidgetbookComponent _textFields() => WidgetbookComponent(
    name: 'DcwTextField',
    useCases: [
      WidgetbookUseCase(
        name: 'All states',
        builder: (context) => const _Stack(
          children: [
            DcwTextField(label: 'Full name', hint: 'Asha Menon'),
            DcwTextField(
              label: 'Phone number',
              hint: '98765 43210',
              prefix: Padding(
                padding: EdgeInsets.all(DcwSpacing.md),
                child: Text('+91'),
              ),
            ),
            DcwTextField(
              label: 'Registration',
              hint: 'MH12AB1234',
              errorText: 'That does not look like a valid plate',
            ),
            DcwTextField(
              label: 'Landmark',
              helperText: 'Helps the washer find you faster',
            ),
            DcwTextField(label: 'Disabled', enabled: false),
          ],
        ),
      ),
    ],
  );

  WidgetbookComponent _slotChips() => WidgetbookComponent(
    name: 'DcwSlotChip',
    useCases: [
      WidgetbookUseCase(
        name: 'Availability',
        builder: (context) => _Stack(
          children: [
            DcwSlotChip(label: '10:00 AM', isSelected: true, onTap: () {}),
            DcwSlotChip(label: '11:00 AM', isSelected: false, onTap: () {}),
            DcwSlotChip(
              label: '12:00 PM',
              isSelected: false,
              onTap: () {},
              remainingCapacity: 1,
            ),
            DcwSlotChip(
              label: '08:00 AM',
              isSelected: false,
              onTap: () {},
              unavailable: DcwSlotUnavailableReason.past,
            ),
            DcwSlotChip(
              label: '02:00 PM',
              isSelected: false,
              onTap: () {},
              unavailable: DcwSlotUnavailableReason.full,
            ),
          ],
        ),
      ),
    ],
  );

  WidgetbookComponent _otpFields() => WidgetbookComponent(
    name: 'DcwOtpField',
    useCases: [
      WidgetbookUseCase(
        name: 'Empty',
        builder: (context) => _Stack(
          children: [DcwOtpField(onCompleted: (_) {})],
        ),
      ),
      WidgetbookUseCase(
        name: 'Wrong code',
        builder: (context) => _Stack(
          children: [
            DcwOtpField(
              onCompleted: (_) {},
              errorText: 'That code is not right. 2 tries left.',
            ),
          ],
        ),
      ),
      WidgetbookUseCase(
        name: 'Verifying',
        builder: (context) => _Stack(
          children: [DcwOtpField(onCompleted: (_) {}, enabled: false)],
        ),
      ),
    ],
  );

  WidgetbookComponent _navBar() => WidgetbookComponent(
    name: 'DcwNavBar',
    useCases: [
      for (var selected = 0; selected < 3; selected++)
        WidgetbookUseCase(
          name: ['Home', 'Bookings', 'Account'][selected],
          builder: (context) => Align(
            alignment: Alignment.bottomCenter,
            child: DcwNavBar(
              currentIndex: selected,
              onSelect: (_) {},
              destinations: const [
                DcwNavDestination(
                  label: 'Home',
                  icon: Icons.home_outlined,
                  selectedIcon: Icons.home_rounded,
                ),
                DcwNavDestination(
                  label: 'Bookings',
                  icon: Icons.receipt_long_outlined,
                  selectedIcon: Icons.receipt_long_rounded,
                  badgeCount: 2,
                ),
                DcwNavDestination(
                  label: 'Account',
                  icon: Icons.person_outline_rounded,
                  selectedIcon: Icons.person_rounded,
                ),
              ],
            ),
          ),
        ),
    ],
  );

  WidgetbookComponent _serviceCards() => WidgetbookComponent(
    name: 'DcwServiceCard',
    useCases: [
      WidgetbookUseCase(
        name: 'Choosing',
        builder: (context) => _Stack(
          children: [
            DcwServiceCard(
              name: 'Express Wash',
              price: Paise.fromRupees(499),
              durationLabel: '45 min',
              description: 'Exterior foam, wheels, glass.',
              isSelected: true,
              onTap: () {},
            ),
            DcwServiceCard(
              name: 'Premium Wash',
              price: Paise.fromRupees(899),
              durationLabel: '1 hr 30 min',
              description: 'Everything above, plus interior vacuum and dash.',
              isSelected: false,
              onTap: () {},
            ),
          ],
        ),
      ),
    ],
  );

  WidgetbookComponent _vehicleCards() => WidgetbookComponent(
    name: 'DcwVehicleCard',
    useCases: [
      WidgetbookUseCase(
        name: 'A garage',
        builder: (context) => _Stack(
          children: [
            DcwVehicleCard(
              title: 'Honda City (2021)',
              registration: 'MH 03 EF 0178',
              vehicleClass: VehicleClass.sedan,
              subtitle: 'Silver',
              isDefault: true,
              onTap: () {},
            ),
            DcwVehicleCard(
              title: 'Toyota Innova (2021)',
              registration: 'MH 04 GH 0219',
              vehicleClass: VehicleClass.suv,
              subtitle: 'Black',
              onTap: () {},
              trailing: const Icon(Icons.delete_outline_rounded),
            ),
          ],
        ),
      ),
    ],
  );

  WidgetbookComponent _splash() => WidgetbookComponent(
    name: 'DcwSplash',
    useCases: [
      WidgetbookUseCase(
        name: 'Resolving a session',
        builder: (context) => const DcwSplash(),
      ),
    ],
  );

  WidgetbookComponent _priceBreakdown() => WidgetbookComponent(
    name: 'DcwPriceRow',
    useCases: [
      WidgetbookUseCase(
        name: 'Full breakdown',
        builder: (context) => _Stack(
          // The spec's §4.2 worked example, to the paisa.
          children: [
            DcwPriceRow(
              label: 'Foam Wash (Sedan)',
              amount: Paise.fromRupees(499),
            ),
            DcwPriceRow(
              label: 'Interior Vacuum',
              amount: Paise.fromRupees(149),
            ),
            DcwPriceRow(
              label: 'Travel fee',
              amount: Paise.fromRupees(49),
              caption: 'Zone 3',
            ),
            const DcwPriceRow(
              label: 'Surge',
              amount: Paise(13940),
              caption: '1.2x peak',
              style: DcwPriceRowStyle.subtle,
            ),
            DcwPriceRow(
              label: 'Coupon FIRST50',
              amount: Paise.fromRupees(150),
              style: DcwPriceRowStyle.discount,
            ),
            const DcwPriceRow(
              label: 'GST @18%',
              amount: Paise(12355),
              style: DcwPriceRowStyle.subtle,
              showExactPaise: true,
            ),
            const DcwPriceRow(
              label: 'Total',
              amount: Paise(81000),
              style: DcwPriceRowStyle.total,
            ),
          ],
        ),
      ),
    ],
  );

  WidgetbookComponent _states() => WidgetbookComponent(
    name: 'Async states',
    useCases: [
      WidgetbookUseCase(
        name: 'Loading skeleton',
        builder: (context) => const _Stack(
          children: [
            Row(
              children: [
                DcwShimmer.circle(),
                SizedBox(width: DcwSpacing.md),
                Expanded(child: DcwShimmer(height: 20)),
              ],
            ),
            DcwShimmer(height: 64),
            DcwShimmer(height: 64),
          ],
        ),
      ),
      WidgetbookUseCase(
        name: 'Empty',
        builder: (context) => const DcwEmptyState(
          title: 'No bookings yet',
          message: 'Your washes will appear here once you book one.',
          icon: Icons.local_car_wash_outlined,
          actionLabel: 'Book a wash',
        ),
      ),
      WidgetbookUseCase(
        name: 'Error',
        builder: (context) => DcwErrorState(
          title: 'Could not load your bookings',
          message: 'Check your connection and try again.',
          onRetry: () {},
        ),
      ),
    ],
  );

  WidgetbookComponent _countdown() => WidgetbookComponent(
    name: 'DcwCountdownRing',
    useCases: [
      WidgetbookUseCase(
        name: 'Offer window',
        builder: (context) => DcwCountdownRing(
          deadline: DateTime.now().add(const Duration(seconds: 45)),
          total: const Duration(seconds: 45),
          size: 88,
        ),
      ),
    ],
  );
}

/// Lays out use-case children with consistent breathing room.
class _Stack extends StatelessWidget {
  const _Stack({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.all(DcwSpacing.xxl),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final child in children) ...[
          child,
          const SizedBox(height: DcwSpacing.lg),
        ],
      ],
    ),
  );
}
