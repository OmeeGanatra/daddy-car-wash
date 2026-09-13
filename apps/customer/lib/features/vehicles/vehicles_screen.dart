import 'package:customer/features/settings/remove_sheet.dart';
import 'package:customer/router/routes.dart';
import 'package:customer/src/l10n/app_strings.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// The customer's garage.
class VehiclesScreen extends ConsumerWidget {
  const VehiclesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final vehicles = ref.watch(myVehiclesProvider);

    return Scaffold(
      appBar: AppBar(title: Text(s.vehiclesTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(Routes.addVehicle),
        icon: const Icon(Icons.add_rounded),
        label: Text(s.vehiclesAdd),
      ),
      body: DcwAsyncView(
        isLoading: vehicles.isLoading,
        hasError: vehicles.hasError,
        isEmpty:
            (vehicles.value ?? const []).isEmpty &&
            !vehicles.isLoading &&
            !vehicles.hasError,
        loading: (context) => const _LoadingList(),
        error: (context) => DcwErrorState(
          title: s.vehiclesLoadFailed,
          message: s.commonTryAgain,
          onRetry: () => ref.invalidate(myVehiclesProvider),
        ),
        empty: (context) => DcwEmptyState(
          title: s.vehiclesEmptyListTitle,
          message: s.vehiclesEmptyListBody,
          icon: Icons.directions_car_outlined,
          actionLabel: s.vehiclesAdd,
          onAction: () => context.push(Routes.addVehicle),
        ),
        loaded: (context) {
          final list = vehicles.value!;
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(
              DcwSpacing.lg,
              DcwSpacing.lg,
              DcwSpacing.lg,
              // Clears the floating action button, which would otherwise sit
              // on top of the last card.
              DcwSpacing.giant + DcwSpacing.xxl,
            ),
            itemCount: list.length,
            separatorBuilder: (_, _) => const SizedBox(height: DcwSpacing.md),
            itemBuilder: (context, index) {
              final vehicle = list[index];
              return DcwVehicleCard(
                title: vehicle.displayName,
                registration: vehicle.formattedRegistration,
                vehicleClass: vehicle.vehicleClass,
                subtitle: vehicle.color,
                isDefault: vehicle.isDefault,
                onTap: () async {
                  await ref
                      .read(vehicleRepositoryProvider)
                      .makeDefault(vehicle.id);
                  ref.invalidate(myVehiclesProvider);
                },
                // Deliberately not a swipe: a swipe that deletes is a swipe
                // somebody makes by accident while scrolling.
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline_rounded),
                  color: context.colors.textSecondary,
                  tooltip: s.commonRemove,
                  onPressed: () async {
                    final removed = await RemoveSheet.show(
                      context,
                      title: s.vehiclesRemoveTitle,
                      body: s.vehiclesRemoveBody,
                      remove: () => ref
                          .read(vehicleRepositoryProvider)
                          .softDelete(vehicle.id),
                    );
                    if (removed) ref.invalidate(myVehiclesProvider);
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _LoadingList extends StatelessWidget {
  const _LoadingList();

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(DcwSpacing.lg),
      itemCount: 3,
      separatorBuilder: (_, _) => const SizedBox(height: DcwSpacing.md),
      // A skeleton shaped like the list that is coming, so the screen
      // resolves into something the user was already expecting.
      itemBuilder: (context, index) => const DcwShimmer(height: 96),
    );
  }
}
