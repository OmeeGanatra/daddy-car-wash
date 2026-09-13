import 'package:customer/features/booking/booking_controller.dart';
import 'package:customer/src/l10n/app_strings.dart';
import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Step 4. The time.
///
/// Slots come from the zone containing the chosen address, with real remaining
/// capacity. Past slots and slots inside the lead-time window are shown but
/// disabled, with the reason attached — a missing slot makes a customer think
/// the app is broken; a disabled one with a reason does not.
class SlotStep extends ConsumerStatefulWidget {
  const SlotStep({super.key});

  @override
  ConsumerState<SlotStep> createState() => _SlotStepState();
}

class _SlotStepState extends ConsumerState<SlotStep> {
  int _dayOffset = 0;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = context.colors;
    final draft = ref.watch(bookingControllerProvider);
    final zoneId = ref.watch(zoneForDraftProvider);

    if (draft.address == null) {
      return DcwEmptyState(title: s.slotChooseAddressFirst);
    }
    if (zoneId == null) {
      return DcwEmptyState(
        title: s.slotNotServedTitle,
        message: s.slotNotServedBody,
        icon: Icons.location_off_outlined,
      );
    }

    final slots = ref.watch(slotsForZoneProvider(zoneId));
    final leadTime = ref.watch(bookingLeadTimeProvider);
    final today = Ist.startOfDay(Ist.now());
    final selectedDay = today.add(Duration(days: _dayOffset));

    return DcwAsyncView(
      isLoading: slots.isLoading,
      hasError: slots.hasError,
      isEmpty:
          (slots.value ?? const []).isEmpty &&
          !slots.isLoading &&
          !slots.hasError,
      loading: (context) => const Padding(
        padding: EdgeInsets.all(DcwSpacing.lg),
        child: Column(
          children: [
            DcwShimmer(height: 72),
            SizedBox(height: DcwSpacing.lg),
            DcwShimmer(height: 200),
          ],
        ),
      ),
      error: (context) => DcwErrorState(
        title: s.slotLoadFailed,
        onRetry: () => ref.invalidate(slotsForZoneProvider(zoneId)),
      ),
      empty: (context) => DcwEmptyState(
        title: s.slotNoneTitle,
        message: s.slotNoneBody,
        icon: Icons.event_busy_outlined,
      ),
      loaded: (context) {
        final all = slots.value!;
        final forDay = all
            .where((s) => Ist.isSameDay(s.slotDate, selectedDay))
            .toList();

        return Column(
          children: [
            SizedBox(
              height: 84,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: DcwSpacing.lg,
                  vertical: DcwSpacing.sm,
                ),
                itemCount: 7,
                separatorBuilder: (_, _) =>
                    const SizedBox(width: DcwSpacing.sm),
                itemBuilder: (context, index) {
                  final day = today.add(Duration(days: index));
                  return _DayChip(
                    day: day,
                    isToday: index == 0,
                    isSelected: index == _dayOffset,
                    onTap: () => setState(() => _dayOffset = index),
                  );
                },
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: forDay.isEmpty
                  ? DcwEmptyState(
                      title: s.slotNoneTodayTitle,
                      message: s.slotNoneTodayBody,
                      icon: Icons.event_busy_outlined,
                    )
                  : GridView.count(
                      padding: const EdgeInsets.all(DcwSpacing.lg),
                      crossAxisCount: 3,
                      crossAxisSpacing: DcwSpacing.sm,
                      mainAxisSpacing: DcwSpacing.sm,
                      childAspectRatio: 1.9,
                      children: [
                        for (final slot in forDay)
                          DcwSlotChip(
                            label: context.timeOfIstWallClock(
                              slot.startsAtIst,
                            ),
                            isSelected: draft.slot?.id == slot.id,
                            remainingCapacity: slot.remaining,
                            unavailable: _reasonFor(slot, leadTime),
                            onTap: () => ref
                                .read(bookingControllerProvider.notifier)
                                .chooseSlot(slot),
                          ),
                      ],
                    ),
            ),
            if (draft.slot != null)
              Padding(
                padding: const EdgeInsets.all(DcwSpacing.lg),
                child: Text(
                  s.slotArrivalWindow(
                    context.timeOfIstWallClock(draft.slot!.startsAtIst),
                    context.timeOfIstWallClock(draft.slot!.endsAtIst),
                  ),
                  style: context.text.bodySmall.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  DcwSlotUnavailableReason _reasonFor(BookingSlot slot, Duration leadTime) {
    if (Ist.isPast(slot.startsAtIst)) return DcwSlotUnavailableReason.past;
    if (slot.isFull) return DcwSlotUnavailableReason.full;
    if (Ist.isInsideLeadTime(slot.startsAtIst, leadTime)) {
      return DcwSlotUnavailableReason.insideLeadTime;
    }
    return DcwSlotUnavailableReason.none;
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({
    required this.day,
    required this.isToday,
    required this.isSelected,
    required this.onTap,
  });

  final DateTime day;
  final bool isToday;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = context.colors;
    return Semantics(
      button: true,
      selected: isSelected,
      label: isToday
          ? s.dayToday
          : '${context.weekdayOfIstWallClock(day)} ${day.day}',
      excludeSemantics: true,
      child: Material(
        color: isSelected ? colors.brand : colors.surfaceRaised,
        borderRadius: DcwRadius.allMd,
        child: InkWell(
          onTap: onTap,
          borderRadius: DcwRadius.allMd,
          child: Container(
            width: 64,
            padding: const EdgeInsets.all(DcwSpacing.sm),
            decoration: BoxDecoration(
              borderRadius: DcwRadius.allMd,
              border: Border.all(
                color: isSelected ? colors.brand : colors.border,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  isToday ? s.dayToday : context.weekdayOfIstWallClock(day),
                  style: context.text.labelSmall.copyWith(
                    color: isSelected ? colors.onBrand : colors.textSecondary,
                  ),
                ),
                Text(
                  '${day.day}',
                  style: context.text.headingSmall.copyWith(
                    color: isSelected ? colors.onBrand : colors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
