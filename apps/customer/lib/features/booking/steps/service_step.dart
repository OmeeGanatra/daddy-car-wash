import 'package:customer/features/booking/booking_controller.dart';
import 'package:customer/features/booking/service_duration.dart';
import 'package:customer/src/l10n/app_strings.dart';
import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Step 2. The wash, then its add-ons.
///
/// Prices shown are for the vehicle chosen in step 1, so nothing changes
/// underneath the customer when they reach review.
class ServiceStep extends ConsumerWidget {
  const ServiceStep({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final colors = context.colors;
    final draft = ref.watch(bookingControllerProvider);
    final vehicleClass = draft.vehicle?.vehicleClass;

    if (vehicleClass == null) {
      return DcwEmptyState(title: s.serviceChooseVehicleFirst);
    }

    final services = ref.watch(servicesForClassProvider(vehicleClass));

    return DcwAsyncView(
      isLoading: services.isLoading,
      hasError: services.hasError,
      isEmpty:
          (services.value ?? const []).isEmpty &&
          !services.isLoading &&
          !services.hasError,
      loading: (context) => ListView.separated(
        padding: const EdgeInsets.all(DcwSpacing.lg),
        itemCount: 3,
        separatorBuilder: (_, _) => const SizedBox(height: DcwSpacing.md),
        itemBuilder: (context, index) => const DcwShimmer(height: 104),
      ),
      error: (context) => DcwErrorState(
        title: s.serviceLoadFailed,
        onRetry: () => ref.invalidate(servicesForClassProvider(vehicleClass)),
      ),
      empty: (context) => DcwEmptyState(
        title: s.serviceNoneTitle,
        // `label`, not `wireName`: the wire value is "suv", and that is
        // what this sentence used to show the customer.
        message: s.serviceNoneBody(vehicleClass.label(context)),
        icon: Icons.local_car_wash_outlined,
      ),
      loaded: (context) {
        final list = services.value!;
        return ListView(
          padding: const EdgeInsets.all(DcwSpacing.lg),
          children: [
            for (final service in list) ...[
              DcwServiceCard(
                name: service.name,
                price: service.basePrice,
                durationLabel: serviceDuration(s, service.durationMinutes),
                description: service.description,
                isSelected: draft.service?.id == service.id,
                onTap: () => ref
                    .read(bookingControllerProvider.notifier)
                    .chooseService(service),
              ),
              const SizedBox(height: DcwSpacing.md),
            ],
            if (draft.service != null) ...[
              const SizedBox(height: DcwSpacing.lg),
              Text(s.serviceAddonsTitle, style: context.text.headingSmall),
              const SizedBox(height: DcwSpacing.xs),
              Text(
                s.serviceAddonsBody,
                style: context.text.bodySmall.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: DcwSpacing.md),
              _Addons(
                serviceId: draft.service!.id,
                vehicleClass: vehicleClass,
              ),
            ],
          ],
        );
      },
    );
  }
}

class _Addons extends ConsumerWidget {
  const _Addons({required this.serviceId, required this.vehicleClass});

  final String serviceId;
  final VehicleClass vehicleClass;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final draft = ref.watch(bookingControllerProvider);
    final addons = ref.watch(
      addonsForProvider((serviceId: serviceId, vehicleClass: vehicleClass)),
    );

    return addons.when(
      loading: () => const Column(
        children: [
          DcwShimmer(height: 64),
          SizedBox(height: DcwSpacing.sm),
          DcwShimmer(height: 64),
        ],
      ),
      // Add-ons are optional, so a failure to load them must not block the
      // booking. The step simply offers none.
      error: (error, stack) => const SizedBox.shrink(),
      data: (list) => Column(
        children: [
          for (final addon in list)
            Padding(
              padding: const EdgeInsets.only(bottom: DcwSpacing.sm),
              child: CheckboxListTile(
                value: draft.addonIds.contains(addon.id),
                onChanged: (_) => ref
                    .read(bookingControllerProvider.notifier)
                    .toggleAddon(addon.id),
                title: Text(addon.name, style: context.text.label),
                subtitle: addon.description == null
                    ? null
                    : Text(
                        addon.description!,
                        style: context.text.bodySmall.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                secondary: Text(
                  DcwMoney.format(addon.price),
                  style: context.text.mono,
                ),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
              ),
            ),
        ],
      ),
    );
  }
}
