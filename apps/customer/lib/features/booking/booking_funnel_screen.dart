import 'package:customer/features/booking/booking_controller.dart';
import 'package:customer/features/booking/booking_step_title.dart';
import 'package:customer/features/booking/steps/address_step.dart';
import 'package:customer/features/booking/steps/review_step.dart';
import 'package:customer/features/booking/steps/service_step.dart';
import 'package:customer/features/booking/steps/slot_step.dart';
import 'package:customer/features/booking/steps/vehicle_step.dart';
import 'package:customer/src/l10n/app_strings.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// The five-step booking funnel.
///
/// One screen per step, with the draft held in a controller rather than passed
/// between routes — so going back never loses a choice, which is the single
/// most common way a booking funnel loses people.
class BookingFunnelScreen extends ConsumerStatefulWidget {
  const BookingFunnelScreen({super.key});

  @override
  ConsumerState<BookingFunnelScreen> createState() =>
      _BookingFunnelScreenState();
}

class _BookingFunnelScreenState extends ConsumerState<BookingFunnelScreen> {
  BookingStep _step = BookingStep.vehicle;

  void _next() {
    final index = _step.index;
    if (index < BookingStep.values.length - 1) {
      setState(() => _step = BookingStep.values[index + 1]);
    }
  }

  void _back() {
    if (_step.index == 0) {
      context.pop();
      return;
    }
    setState(() => _step = BookingStep.values[_step.index - 1]);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = context.colors;
    final draft = ref.watch(bookingControllerProvider);
    final canContinue = draft.canLeave(_step);

    return PopScope(
      // Back inside the funnel steps backwards rather than abandoning it.
      canPop: _step.index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: BackButton(onPressed: _back),
          title: Text(bookingStepTitle(s, _step)),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(DcwSpacing.lg),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                DcwSpacing.lg,
                0,
                DcwSpacing.lg,
                DcwSpacing.md,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DcwStepProgress(
                    current: _step.number,
                    total: BookingStepX.total,
                  ),
                  const SizedBox(height: DcwSpacing.xs),
                  Text(
                    DcwStrings.of(
                      context,
                    ).stepOf(_step.number, BookingStepX.total),
                    style: context.text.labelSmall.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        body: SafeArea(
          top: false,
          child: switch (_step) {
            BookingStep.vehicle => const VehicleStep(),
            BookingStep.service => const ServiceStep(),
            BookingStep.address => const AddressStep(),
            BookingStep.slot => const SlotStep(),
            BookingStep.review => const ReviewStep(),
          },
        ),
        bottomNavigationBar: _step == BookingStep.review
            // The review step owns its own confirm button, which carries the
            // total and cannot be a generic "Continue".
            ? null
            : SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(DcwSpacing.lg),
                  child: DcwButton(
                    label: s.commonContinue,
                    onPressed: canContinue ? _next : null,
                    size: DcwButtonSize.lg,
                    isFullWidth: true,
                  ),
                ),
              ),
      ),
    );
  }
}
