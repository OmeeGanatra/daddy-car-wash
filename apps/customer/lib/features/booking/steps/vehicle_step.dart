import 'package:customer/features/booking/booking_controller.dart';
import 'package:customer/router/routes.dart';
import 'package:customer/src/l10n/app_strings.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Step 1. The vehicle, because its class drives every price after it.
class VehicleStep extends ConsumerWidget {
  const VehicleStep({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final vehicles = ref.watch(myVehiclesProvider);
    final draft = ref.watch(bookingControllerProvider);

    return DcwAsyncView(
      isLoading: vehicles.isLoading,
      hasError: vehicles.hasError,
      isEmpty:
          (vehicles.value ?? const []).isEmpty &&
          !vehicles.isLoading &&
          !vehicles.hasError,
      loading: (context) => ListView.separated(
        padding: const EdgeInsets.all(DcwSpacing.lg),
        itemCount: 2,
        separatorBuilder: (_, _) => const SizedBox(height: DcwSpacing.md),
        itemBuilder: (context, index) => const DcwShimmer(height: 96),
      ),
      error: (context) => DcwErrorState(
        title: s.vehiclesLoadFailed,
        onRetry: () => ref.invalidate(myVehiclesProvider),
      ),
      empty: (context) => DcwEmptyState(
        title: s.vehiclesEmptyTitle,
        message: s.vehiclesEmptyBody,
        icon: Icons.directions_car_outlined,
        actionLabel: s.vehiclesAdd,
        onAction: () => context.push(Routes.addVehicle),
      ),
      loaded: (context) {
        final list = vehicles.value!;
        return ListView.separated(
          padding: const EdgeInsets.all(DcwSpacing.lg),
          itemCount: list.length + 1,
          separatorBuilder: (_, _) => const SizedBox(height: DcwSpacing.md),
          itemBuilder: (context, index) {
            if (index == list.length) {
              return DcwButton(
                label: s.vehiclesAddAnother,
                onPressed: () => context.push(Routes.addVehicle),
                variant: DcwButtonVariant.ghost,
                icon: Icons.add_rounded,
                isFullWidth: true,
              );
            }
            final vehicle = list[index];
            return DcwVehicleCard(
              title: vehicle.displayName,
              registration: vehicle.formattedRegistration,
              vehicleClass: vehicle.vehicleClass,
              subtitle: vehicle.color,
              isSelected: draft.vehicle?.id == vehicle.id,
              isDefault: vehicle.isDefault,
              onTap: () => ref
                  .read(bookingControllerProvider.notifier)
                  .chooseVehicle(vehicle),
            );
          },
        );
      },
    );
  }
}
