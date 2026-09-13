import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Move a booking to another time.
///
/// Keeps the booking code, the price and any coupon — which is the whole
/// reason this exists rather than telling people to cancel and rebook. The
/// terms are stated before the customer picks, because the refusals are all
/// things they cannot see from the slot list.
class RescheduleSheet extends ConsumerStatefulWidget {
  const RescheduleSheet({
    required this.booking,
    required this.zoneId,
    super.key,
  });

  final Booking booking;
  final String zoneId;

  static Future<bool?> show(
    BuildContext context,
    Booking booking,
    String zoneId,
  ) => showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    builder: (context) => RescheduleSheet(booking: booking, zoneId: zoneId),
  );

  @override
  ConsumerState<RescheduleSheet> createState() => _RescheduleSheetState();
}

class _RescheduleSheetState extends ConsumerState<RescheduleSheet> {
  String? _slotId;
  bool _submitting = false;
  String? _error;

  Future<void> _submit() async {
    setState(() {
      _submitting = true;
      _error = null;
    });

    final result = await ref
        .read(bookingRepositoryProvider)
        .reschedule(widget.booking.id, _slotId!);

    if (!mounted) return;
    result.fold(
      (_) {
        ref
          ..invalidate(myBookingsProvider)
          ..invalidate(bookingByIdProvider(widget.booking.id));
        Navigator.of(context).pop(true);
      },
      // The server's refusals are specific and each one means something
      // different to the customer. Collapsing them into "try again" would
      // leave someone tapping a slot that will never be accepted.
      (failure) => setState(() {
        _submitting = false;
        _error = switch (failure) {
          final ConflictFailure _ =>
            'That time cannot be used for this booking. It may be full, cost '
                'more than you paid, or this booking may already have been '
                'moved once.',
          final NotFoundFailure _ => 'That time has just gone.',
          final DcwFailure f when f.code.startsWith('network') =>
            'No connection. Nothing was changed.',
          _ => 'Could not move it. Nothing was changed.',
        };
      }),
    );
  }

  /// Why a slot cannot be picked, if it cannot.
  ///
  /// Mirrors what the server will say. The alternative is offering a chip that
  /// is refused on tap, which reads as the app being broken rather than the
  /// slot being unavailable.
  DcwSlotUnavailableReason _reasonFor(BookingSlot slot) {
    if (Ist.isPast(slot.startsAtIst)) return DcwSlotUnavailableReason.past;
    if (slot.isFull) return DcwSlotUnavailableReason.full;
    return DcwSlotUnavailableReason.none;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final slots = ref.watch(slotsForZoneProvider(widget.zoneId));

    return Padding(
      padding: const EdgeInsets.all(DcwSpacing.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Move this wash', style: context.text.headingMedium),
          const SizedBox(height: DcwSpacing.xs),
          Text(
            'You keep the same price and the same booking code. One move per '
            'booking, up to two hours before your slot.',
            style: context.text.bodySmall.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: DcwSpacing.lg),

          Flexible(
            child: DcwAsyncView(
              isLoading: slots.isLoading && slots.value == null,
              hasError: slots.hasError && slots.value == null,
              isEmpty: (slots.value ?? const []).isEmpty && !slots.isLoading,
              loading: (context) => const DcwShimmer(height: 120),
              error: (context) => DcwErrorState(
                title: 'Could not load times',
                message: 'Check your connection and try again.',
                onRetry: () =>
                    ref.invalidate(slotsForZoneProvider(widget.zoneId)),
              ),
              empty: (context) => const DcwEmptyState(
                title: 'No other times',
                message: 'Nothing else is open in your area right now.',
                icon: Icons.event_busy_outlined,
              ),
              loaded: (context) {
                // Slots already past, or inside the lead time, are shown
                // disabled rather than hidden: a customer who remembers a 9am
                // slot existing should see why it is not offered.
                final available = slots.value ?? const <BookingSlot>[];
                return SingleChildScrollView(
                  child: Wrap(
                    spacing: DcwSpacing.sm,
                    runSpacing: DcwSpacing.sm,
                    children: [
                      for (final slot in available)
                        DcwSlotChip(
                          label:
                              '${slot.startsAtIst.day}/'
                              '${slot.startsAtIst.month} ${slot.label}',
                          isSelected: _slotId == slot.id,
                          remainingCapacity: slot.remaining,
                          unavailable: _reasonFor(slot),
                          onTap:
                              _submitting ||
                                  _reasonFor(slot) !=
                                      DcwSlotUnavailableReason.none
                              ? () {}
                              : () => setState(() => _slotId = slot.id),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),

          if (_error != null) ...[
            const SizedBox(height: DcwSpacing.md),
            Text(
              _error!,
              style: context.text.bodySmall.copyWith(color: colors.danger),
            ),
          ],

          const SizedBox(height: DcwSpacing.lg),
          DcwButton(
            label: 'Move to this time',
            isFullWidth: true,
            isLoading: _submitting,
            onPressed: _slotId == null || _submitting ? null : _submit,
          ),
        ],
      ),
    );
  }
}
