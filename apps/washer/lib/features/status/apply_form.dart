import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:washer/src/l10n/app_strings.dart';

/// The areas a washer can choose from.
final serviceAreasProvider = FutureProvider<List<ServiceArea>>((ref) async {
  final result = await ref.watch(washerRepositoryProvider).serviceAreas();
  return result.fold((areas) => areas, (failure) => throw failure);
});

/// A signed-in washer who has not applied yet, applying.
///
/// Until this existed the app told them to speak to an area manager, and every
/// washer was set up by hand in the database. Applying records the vehicle and
/// the areas; ops verify the person and approve them from the console, and the
/// status screen this sits on takes over from there (D157).
class ApplyForm extends ConsumerStatefulWidget {
  const ApplyForm({super.key});

  @override
  ConsumerState<ApplyForm> createState() => _ApplyFormState();
}

class _ApplyFormState extends ConsumerState<ApplyForm> {
  WasherVehicle _vehicle = WasherVehicle.bike;
  Set<String>? _areaIds;
  bool _busy = false;

  Future<void> _apply(List<ServiceArea> areas) async {
    final s = AppStrings.of(context);
    setState(() => _busy = true);
    final result = await ref
        .read(washerRepositoryProvider)
        .apply(
          vehicle: _vehicle,
          areaIds: (_areaIds ?? {for (final a in areas) a.id}).toList(),
        );
    if (!mounted) return;
    if (result.isOk) {
      ref.invalidate(myWasherProfileProvider);
      return;
    }
    setState(() => _busy = false);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(s.applyFailed)));
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = context.colors;
    final areas = ref.watch(serviceAreasProvider).value ?? const [];
    final chosen = _areaIds ?? {for (final a in areas) a.id};
    final vehicleLabels = {
      WasherVehicle.bike: s.applyVehicleBike,
      WasherVehicle.scooter: s.applyVehicleScooter,
      WasherVehicle.van: s.applyVehicleVan,
    };

    return ListView(
      padding: const EdgeInsets.all(DcwSpacing.xxl),
      children: [
        Text(s.applyTitle, style: context.text.headingMedium),
        const SizedBox(height: DcwSpacing.sm),
        Text(
          s.applyBody,
          style: context.text.bodyMedium.copyWith(color: colors.textSecondary),
        ),
        const SizedBox(height: DcwSpacing.xl),
        Text(s.applyVehicleLabel, style: context.text.headingSmall),
        const SizedBox(height: DcwSpacing.sm),
        Wrap(
          spacing: DcwSpacing.sm,
          children: [
            for (final vehicle in WasherVehicle.values)
              ChoiceChip(
                label: Text(vehicleLabels[vehicle]!),
                selected: _vehicle == vehicle,
                onSelected: (_) => setState(() => _vehicle = vehicle),
              ),
          ],
        ),
        const SizedBox(height: DcwSpacing.xl),
        Text(s.applyAreasLabel, style: context.text.headingSmall),
        const SizedBox(height: DcwSpacing.sm),
        Wrap(
          spacing: DcwSpacing.sm,
          runSpacing: DcwSpacing.sm,
          children: [
            for (final area in areas)
              FilterChip(
                label: Text(area.name),
                selected: chosen.contains(area.id),
                onSelected: (on) => setState(() {
                  final next = {...chosen};
                  on ? next.add(area.id) : next.remove(area.id);
                  _areaIds = next;
                }),
              ),
          ],
        ),
        const SizedBox(height: DcwSpacing.xxl),
        DcwButton(
          label: s.applySubmit,
          onPressed: _busy || chosen.isEmpty ? null : () => _apply(areas),
          isLoading: _busy,
          isFullWidth: true,
          size: DcwButtonSize.lg,
        ),
      ],
    );
  }
}
