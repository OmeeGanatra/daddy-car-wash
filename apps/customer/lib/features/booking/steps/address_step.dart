import 'package:customer/features/booking/booking_controller.dart';
import 'package:customer/router/routes.dart';
import 'package:customer/src/l10n/app_strings.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Step 3. Where the wash happens, which decides the zone — and therefore the
/// travel fee, the surge and which slots exist at all.
class AddressStep extends ConsumerWidget {
  const AddressStep({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final colors = context.colors;
    final addresses = ref.watch(myAddressesProvider);
    final draft = ref.watch(bookingControllerProvider);

    return DcwAsyncView(
      isLoading: addresses.isLoading,
      hasError: addresses.hasError,
      isEmpty:
          (addresses.value ?? const []).isEmpty &&
          !addresses.isLoading &&
          !addresses.hasError,
      loading: (context) => ListView.separated(
        padding: const EdgeInsets.all(DcwSpacing.lg),
        itemCount: 2,
        separatorBuilder: (_, _) => const SizedBox(height: DcwSpacing.md),
        itemBuilder: (context, index) => const DcwShimmer(height: 96),
      ),
      error: (context) => DcwErrorState(
        title: s.addressesLoadFailed,
        onRetry: () => ref.invalidate(myAddressesProvider),
      ),
      empty: (context) => DcwEmptyState(
        title: s.addressesStepEmptyTitle,
        message: s.addressesStepEmptyBody,
        icon: Icons.location_on_outlined,
        actionLabel: s.addressesAdd,
        onAction: () => context.push(Routes.addAddress),
      ),
      loaded: (context) {
        final list = addresses.value!;
        return ListView.separated(
          padding: const EdgeInsets.all(DcwSpacing.lg),
          itemCount: list.length + 1,
          separatorBuilder: (_, _) => const SizedBox(height: DcwSpacing.md),
          itemBuilder: (context, index) {
            if (index == list.length) {
              return DcwButton(
                label: s.addressesAddAnother,
                onPressed: () => context.push(Routes.addAddress),
                variant: DcwButtonVariant.ghost,
                icon: Icons.add_rounded,
                isFullWidth: true,
              );
            }
            final address = list[index];
            final isSelected = draft.address?.id == address.id;

            return Material(
              color: isSelected ? colors.surfaceSunken : colors.surfaceRaised,
              borderRadius: DcwRadius.allLg,
              child: InkWell(
                onTap: () => ref
                    .read(bookingControllerProvider.notifier)
                    .chooseAddress(address),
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
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.location_on_rounded, color: colors.brand),
                      const SizedBox(width: DcwSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              address.label ?? s.commonAddress,
                              style: context.text.headingSmall,
                            ),
                            const SizedBox(height: DcwSpacing.xxs),
                            Text(
                              address.singleLine(s.addressNearLandmark),
                              style: context.text.bodySmall.copyWith(
                                color: colors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (isSelected)
                        Icon(Icons.check_circle_rounded, color: colors.brand),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
