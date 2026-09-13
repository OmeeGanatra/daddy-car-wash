import 'package:customer/features/settings/remove_sheet.dart';
import 'package:customer/router/routes.dart';
import 'package:customer/src/l10n/app_strings.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Where the customer's cars live.
class AddressesScreen extends ConsumerWidget {
  const AddressesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final addresses = ref.watch(myAddressesProvider);

    return Scaffold(
      appBar: AppBar(title: Text(s.addressesTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(Routes.addAddress),
        icon: const Icon(Icons.add_rounded),
        label: Text(s.addressesAdd),
      ),
      body: DcwAsyncView(
        isLoading: addresses.isLoading,
        hasError: addresses.hasError,
        isEmpty:
            (addresses.value ?? const []).isEmpty &&
            !addresses.isLoading &&
            !addresses.hasError,
        loading: (context) => ListView.separated(
          padding: const EdgeInsets.all(DcwSpacing.lg),
          itemCount: 3,
          separatorBuilder: (_, _) => const SizedBox(height: DcwSpacing.md),
          itemBuilder: (context, index) => const DcwShimmer(height: 104),
        ),
        error: (context) => DcwErrorState(
          title: s.addressesLoadFailed,
          message: s.commonTryAgain,
          onRetry: () => ref.invalidate(myAddressesProvider),
        ),
        empty: (context) => DcwEmptyState(
          title: s.addressesEmptyTitle,
          message: s.addressesEmptyBody,
          icon: Icons.location_on_outlined,
          actionLabel: s.addressesAdd,
          onAction: () => context.push(Routes.addAddress),
        ),
        loaded: (context) {
          final list = addresses.value!;
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(
              DcwSpacing.lg,
              DcwSpacing.lg,
              DcwSpacing.lg,
              DcwSpacing.giant + DcwSpacing.xxl,
            ),
            itemCount: list.length,
            separatorBuilder: (_, _) => const SizedBox(height: DcwSpacing.md),
            itemBuilder: (context, index) {
              final address = list[index];
              return _AddressCard(
                address: address,
                onMakeDefault: () async {
                  await ref
                      .read(addressRepositoryProvider)
                      .makeDefault(address.id);
                  ref.invalidate(myAddressesProvider);
                },
                onRemove: () async {
                  final removed = await RemoveSheet.show(
                    context,
                    title: s.addressesRemoveTitle,
                    body: s.addressesRemoveBody,
                    remove: () => ref
                        .read(addressRepositoryProvider)
                        .softDelete(address.id),
                  );
                  if (removed) ref.invalidate(myAddressesProvider);
                },
              );
            },
          );
        },
      ),
    );
  }
}

class _AddressCard extends StatelessWidget {
  const _AddressCard({
    required this.address,
    required this.onMakeDefault,
    required this.onRemove,
  });

  final Address address;
  final VoidCallback onMakeDefault;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = context.colors;

    return Semantics(
      button: true,
      selected: address.isDefault,
      label:
          '${address.label ?? s.commonAddress}, '
          '${address.singleLine(s.addressNearLandmark)}'
          '${address.isDefault ? s.addressesDefaultSuffix : ''}',
      excludeSemantics: true,
      child: Material(
        color: colors.surfaceRaised,
        borderRadius: DcwRadius.allLg,
        child: InkWell(
          onTap: onMakeDefault,
          borderRadius: DcwRadius.allLg,
          child: Container(
            padding: const EdgeInsets.all(DcwSpacing.lg),
            decoration: BoxDecoration(
              borderRadius: DcwRadius.allLg,
              border: Border.all(
                color: address.isDefault ? colors.brand : colors.border,
                width: address.isDefault ? 2 : 1,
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
                      if (address.parkingNotes != null &&
                          address.parkingNotes!.isNotEmpty) ...[
                        const SizedBox(height: DcwSpacing.xs),
                        Row(
                          children: [
                            Icon(
                              Icons.local_parking_rounded,
                              size: DcwSize.iconSm,
                              color: colors.textSecondary,
                            ),
                            const SizedBox(width: DcwSpacing.xs),
                            Expanded(
                              child: Text(
                                address.parkingNotes!,
                                style: context.text.labelSmall.copyWith(
                                  color: colors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                if (address.isDefault)
                  Icon(Icons.check_circle_rounded, color: colors.brand),
                // Deliberately not a swipe: a swipe that deletes is a swipe
                // somebody makes by accident while scrolling.
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded),
                  color: colors.textSecondary,
                  tooltip: s.commonRemove,
                  onPressed: onRemove,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
