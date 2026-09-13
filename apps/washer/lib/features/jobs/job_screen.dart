import 'dart:async';

import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:washer/features/jobs/checklist_section.dart';
import 'package:washer/features/jobs/job_controller.dart';
import 'package:washer/features/jobs/location_broadcaster.dart';
import 'package:washer/features/jobs/maps_launcher.dart';
import 'package:washer/features/jobs/photo_section.dart';
import 'package:washer/features/outbox/pending_work.dart';
import 'package:washer/src/l10n/app_strings.dart';

/// One job, from setting out to handing the keys back.
///
/// The screen renders whatever step the *server* says the job is on. It keeps
/// no local notion of progress, so a job continued on a second device, or
/// after the app was killed mid-wash, resumes exactly where it stands rather
/// than where this phone last remembered.
class JobScreen extends ConsumerWidget {
  const JobScreen({required this.bookingId, super.key});

  final String bookingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final job = ref.watch(washerJobProvider(bookingId));
    final controller = ref.watch(jobControllerProvider);

    ref.listen(jobControllerProvider, (previous, next) {
      final failure = next.failure;
      if (failure != null && failure != previous?.failure) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(
              content: Text(_errorText(AppStrings.of(context), failure)),
            ),
          );
      }
    });

    return Scaffold(
      appBar: AppBar(title: Text(job.value?.serviceName ?? 'Job')),
      body: DcwAsyncView(
        isLoading: job.isLoading && job.value == null,
        // Only a job we have never loaded becomes an error screen. A washer
        // who loses signal halfway through a wash must keep the address, the
        // checklist and the photos they can see; replacing all of it with
        // "could not load" throws away the one copy they have. The failure is
        // reported in the snackbar above instead.
        hasError: job.hasError && job.value == null,
        isEmpty: false,
        loading: (context) => const Padding(
          padding: EdgeInsets.all(DcwSpacing.lg),
          child: DcwShimmer(height: 200),
        ),
        error: (context) => DcwErrorState(
          title: s.jobLoadFailed,
          message: s.commonTryAgain,
          onRetry: () => ref.invalidate(washerJobProvider(bookingId)),
        ),
        empty: (context) => const SizedBox.shrink(),
        loaded: (context) => _JobBody(
          job: job.value!,
          isSubmitting: controller.isSubmitting,
        ),
      ),
    );
  }

  String _errorText(AppStrings s, DcwFailure failure) => switch (failure) {
    final ValidationFailure v when v.field == 'code' => s.jobWrongCode,
    final NotFoundFailure _ => s.jobNotYours,
    final DcwFailure f when f.code == 'unexpected' => s.jobCallFailed,
    final ConflictFailure _ => s.jobMovedOn,
    final DcwFailure f when f.code.startsWith('network') => s.jobOfflineAction,
    _ => s.jobGenericError,
  };
}

class _JobBody extends ConsumerWidget {
  const _JobBody({required this.job, required this.isSubmitting});

  final WasherJob job;
  final bool isSubmitting;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final colors = context.colors;

    return ListView(
      padding: const EdgeInsets.all(DcwSpacing.lg),
      children: [
        _StepBar(current: job.step),
        const SizedBox(height: DcwSpacing.xl),

        _SharingBanner(bookingId: job.bookingId),

        _Card(
          children: [
            Text(job.vehicleLabel, style: context.text.headingSmall),
            const SizedBox(height: DcwSpacing.xxs),
            Text(
              [
                job.vehicleClass.label,
                if (job.color != null) job.color,
                // The plate appears only once the view releases it, which is
                // the same moment the address appears.
                if (job.registrationNo != null) job.registrationNo,
              ].whereType<String>().join(' · '),
              style: context.text.bodySmall.copyWith(
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: DcwSpacing.md),
            const Divider(height: 1),
            const SizedBox(height: DcwSpacing.md),
            Text(job.addressLabel, style: context.text.bodyMedium),
            if (!job.hasFullAddress) ...[
              const SizedBox(height: DcwSpacing.xs),
              Text(
                s.jobAddressLater,
                style: context.text.bodySmall.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
            if (job.parkingNotes != null) ...[
              const SizedBox(height: DcwSpacing.sm),
              _Note(icon: Icons.local_parking_rounded, text: job.parkingNotes!),
            ],
            if (job.gateAccessNotes != null) ...[
              const SizedBox(height: DcwSpacing.sm),
              _Note(
                icon: Icons.meeting_room_outlined,
                text: job.gateAccessNotes!,
              ),
            ],

            // Handed to the phone's own maps app rather than drawn here. A
            // washer crossing Mumbai needs turn-by-turn, and a static map in
            // this card would be a picture of the thing they actually need.
            // Only while there is still travelling to do.
            if (job.location case final at? when job.step == JobStep.travel)
              _Directions(at: at, label: job.addressLabel),
            if (job.step == JobStep.arrive ||
                job.step == JobStep.start ||
                job.step == JobStep.work) ...[
              const SizedBox(height: DcwSpacing.md),
              // No number shown, because the app never receives one. The
              // platform rings both of you.
              DcwButton(
                label: s.jobCallCustomer,
                icon: Icons.phone_outlined,
                variant: DcwButtonVariant.secondary,
                isFullWidth: true,
                onPressed: () => unawaited(
                  ref
                      .read(jobControllerProvider.notifier)
                      .callCustomer(job.bookingId),
                ),
              ),
            ],
            if (job.customerNotes != null) ...[
              const SizedBox(height: DcwSpacing.sm),
              _Note(
                icon: Icons.sticky_note_2_outlined,
                text: job.customerNotes!,
              ),
            ],
            if (job.cashToCollect.value > 0) ...[
              const SizedBox(height: DcwSpacing.md),
              Container(
                padding: const EdgeInsets.all(DcwSpacing.md),
                decoration: BoxDecoration(
                  color: colors.onWarning,
                  borderRadius: DcwRadius.allMd,
                ),
                child: Row(
                  children: [
                    Icon(Icons.payments_outlined, color: colors.warning),
                    const SizedBox(width: DcwSpacing.sm),
                    Expanded(
                      child: Text(
                        s.jobCollectCashBefore(
                          DcwMoney.format(job.cashToCollect),
                        ),
                        style: context.text.bodyMedium.copyWith(
                          color: colors.warning,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: DcwSpacing.lg),

        // Photos and checklist appear when they become actionable rather than
        // always, so the screen only ever shows what the washer can do now.
        if (job.step == JobStep.start || job.step == JobStep.arrive)
          PhotoSection(bookingId: job.bookingId, phase: PhotoPhase.before),
        if (job.step == JobStep.work) ...[
          ChecklistSection(bookingId: job.bookingId),
          const SizedBox(height: DcwSpacing.lg),
          PhotoSection(bookingId: job.bookingId, phase: PhotoPhase.after),
        ],
        const SizedBox(height: DcwSpacing.xl),

        _Action(job: job, isSubmitting: isSubmitting),
        const SizedBox(height: DcwSpacing.xxl),
      ],
    );
  }
}

/// The button for whatever the job needs next.
/// Opens the phone's maps app at the customer's door.
class _Directions extends ConsumerStatefulWidget {
  const _Directions({required this.at, required this.label});

  final LatLng at;
  final String label;

  @override
  ConsumerState<_Directions> createState() => _DirectionsState();
}

class _DirectionsState extends ConsumerState<_Directions> {
  bool _failed = false;

  Future<void> _open() async {
    final opened = await ref.read(mapsLauncherProvider)(
      widget.at,
      widget.label,
    );
    if (!mounted) return;
    // A phone with nothing registered for the URL is rare and silent — the
    // launcher simply returns false — so it has to be said out loud.
    setState(() => _failed = !opened);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: DcwSpacing.md),
        DcwButton(
          label: s.jobNavigate,
          icon: Icons.directions_rounded,
          variant: DcwButtonVariant.secondary,
          onPressed: () => unawaited(_open()),
          isFullWidth: true,
        ),
        if (_failed) ...[
          const SizedBox(height: DcwSpacing.xs),
          Text(
            s.jobNavigateFailed,
            style: context.text.bodySmall.copyWith(color: colors.danger),
          ),
        ],
      ],
    );
  }
}

class _Action extends ConsumerWidget {
  const _Action({required this.job, required this.isSubmitting});

  final WasherJob job;
  final bool isSubmitting;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final controller = ref.read(jobControllerProvider.notifier);

    switch (job.step) {
      case JobStep.travel:
        return DcwButton(
          label: s.jobDepart,
          icon: Icons.navigation_rounded,
          isFullWidth: true,
          isLoading: isSubmitting,
          onPressed: isSubmitting
              ? null
              : () => unawaited(controller.depart(job.bookingId)),
        );

      case JobStep.arrive:
        return DcwButton(
          label: s.jobArrive,
          icon: Icons.place_rounded,
          isFullWidth: true,
          isLoading: isSubmitting,
          onPressed: isSubmitting
              ? null
              : () => unawaited(controller.arrive(job.bookingId)),
        );

      case JobStep.start:
        return _CodeAction(
          title: s.jobAskStartCode,
          hint: s.jobAskStartCodeHint,
          label: s.jobStart,
          job: job,
          onSubmit: (code) => controller.start(job.bookingId, code),
          isSubmitting: isSubmitting,
        );

      case JobStep.work:
        return _CodeAction(
          title: s.jobAskEndCode,
          hint: s.jobAskEndCodeHint,
          label: s.jobFinish,
          job: job,
          onSubmit: (code) => controller.complete(job.bookingId, code),
          isSubmitting: isSubmitting,
        );

      case JobStep.done:
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_circle_rounded, color: context.colors.success),
            const SizedBox(width: DcwSpacing.sm),
            Text(s.jobComplete, style: context.text.bodyLarge),
          ],
        );
    }
  }
}

/// Why the next step cannot be taken yet, or null when it can.
///
/// One function rather than a widget and a provider that each work it out,
/// because a button that is disabled for a reason the text does not give is
/// the most infuriating screen in any app.
String? _blockReason(WidgetRef ref, WasherJob job) {
  final phase = job.step == JobStep.work ? PhotoPhase.after : PhotoPhase.before;
  final queued = ref.watch(pendingWorkProvider(job.bookingId));

  if (job.step == JobStep.work) {
    final items =
        ref.watch(jobChecklistProvider(job.bookingId)).value ?? const [];
    final pending = items
        .where(
          (i) => i.isMandatory && !(queued.checklistTicks[i.id] ?? i.isDone),
        )
        .length;
    if (pending > 0) {
      return '$pending checklist item${pending == 1 ? '' : 's'} left';
    }
  }

  final photos = ref.watch(jobPhotosProvider(job.bookingId)).value ?? const [];
  final taken = photos.where((p) => p.phase == phase).length;
  final missing =
      PhotoAngle.mandatory.length - taken - queued.anglesFor(phase).length;
  if (missing > 0) {
    return '$missing more photo${missing == 1 ? '' : 's'} needed first';
  }

  // Everything is done, but not everything has arrived. Deliberately a
  // separate message from "take more photos": the washer has nothing left to
  // do, and telling them to photograph a car they already photographed is how
  // you get eight photos and a confused washer. The gate stays shut because
  // the server counts rows, not intentions.
  if (!queued.isEmpty) {
    return queued.count == 1
        ? '1 change still to upload — waiting for signal'
        : '${queued.count} changes still to upload — waiting for signal';
  }

  return null;
}

class _Blocked extends StatelessWidget {
  const _Blocked({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: DcwSpacing.sm),
    child: Row(
      children: [
        Icon(
          Icons.info_outline_rounded,
          size: 18,
          color: context.colors.textSecondary,
        ),
        const SizedBox(width: DcwSpacing.sm),
        Expanded(
          child: Text(
            text,
            style: context.text.bodySmall.copyWith(
              color: context.colors.textSecondary,
            ),
          ),
        ),
      ],
    ),
  );
}

/// A gate, a code field and the button the code unlocks.
class _CodeAction extends ConsumerStatefulWidget {
  const _CodeAction({
    required this.job,
    required this.title,
    required this.hint,
    required this.label,
    required this.onSubmit,
    required this.isSubmitting,
  });

  final WasherJob job;
  final String title;
  final String hint;
  final String label;
  final Future<bool> Function(String code) onSubmit;
  final bool isSubmitting;

  @override
  ConsumerState<_CodeAction> createState() => _CodeActionState();
}

class _CodeActionState extends ConsumerState<_CodeAction> {
  final _controller = TextEditingController();
  String _code = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final ok = await widget.onSubmit(_code);
    if (!ok && mounted) {
      // A refused code is cleared: leaving six wrong digits in place invites
      // the washer to tap again with the same wrong code, which costs one of
      // their five attempts.
      _controller.clear();
      setState(() => _code = '');
    }
  }

  @override
  Widget build(BuildContext context) {
    // Disabled rather than left tappable-and-refused: the server counts the
    // photos too, but being told "not yet" after tapping is worse than seeing
    // why the button is not ready.
    final reason = _blockReason(ref, widget.job);
    final blocked = reason != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.title, style: context.text.headingSmall),
        const SizedBox(height: DcwSpacing.xxs),
        Text(
          widget.hint,
          style: context.text.bodySmall.copyWith(
            color: context.colors.textSecondary,
          ),
        ),
        const SizedBox(height: DcwSpacing.lg),
        DcwOtpField(
          controller: _controller,
          autofocus: false,
          enabled: !widget.isSubmitting,
          onChanged: (value) => setState(() => _code = value),
          onCompleted: (value) {
            _code = value;
            if (!blocked) unawaited(_submit());
          },
        ),
        const SizedBox(height: DcwSpacing.lg),
        if (reason != null) _Blocked(text: reason),
        DcwButton(
          label: widget.label,
          isFullWidth: true,
          isLoading: widget.isSubmitting,
          onPressed: _code.length == 6 && !blocked && !widget.isSubmitting
              ? () => unawaited(_submit())
              : null,
        ),
      ],
    );
  }
}

/// What a step is called, in the reader's language.
///
/// Here rather than on JobStep: the enum is shared with the customer app and
/// the ops console, neither of which can reach this catalogue.
String stepLabel(AppStrings s, JobStep step) => switch (step) {
  JobStep.travel => s.stepTravel,
  JobStep.arrive => s.stepArrive,
  JobStep.start => s.stepStart,
  JobStep.work => s.stepWork,
  JobStep.done => s.stepDone,
};

class _StepBar extends StatelessWidget {
  const _StepBar({required this.current});

  final JobStep current;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = context.colors;
    const steps = [
      JobStep.travel,
      JobStep.arrive,
      JobStep.start,
      JobStep.work,
    ];
    final index = steps.indexOf(current);

    return Semantics(
      label: s.jobStepOf(index + 1, steps.length, stepLabel(s, current)),
      excludeSemantics: true,
      child: Row(
        children: [
          for (var i = 0; i < steps.length; i++) ...[
            Expanded(
              child: Container(
                height: 4,
                decoration: BoxDecoration(
                  // Past and present are both filled; a bar that only marks
                  // the current step reads as progress lost.
                  color: index < 0 || i <= index
                      ? colors.brand
                      : colors.surfaceSunken,
                  borderRadius: DcwRadius.allPill,
                ),
              ),
            ),
            if (i < steps.length - 1) const SizedBox(width: DcwSpacing.xxs),
          ],
        ],
      ),
    );
  }
}

/// Whether the customer can see where the washer is.
///
/// Shown only when it matters: silently while sharing works, loudly when the
/// washer has refused location, because the customer on the other end is
/// staring at a screen that will never update and has no way of knowing why.
class _SharingBanner extends ConsumerWidget {
  const _SharingBanner({required this.bookingId});

  final String bookingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final broadcast = ref.watch(locationBroadcastProvider(bookingId)).value;
    final colors = context.colors;

    if (broadcast == null || (!broadcast.isDenied && !broadcast.isStreaming)) {
      return const SizedBox.shrink();
    }

    final denied = broadcast.isDenied;
    return Padding(
      padding: const EdgeInsets.only(bottom: DcwSpacing.lg),
      child: Container(
        padding: const EdgeInsets.all(DcwSpacing.md),
        decoration: BoxDecoration(
          color: denied ? colors.onWarning : colors.surfaceSunken,
          borderRadius: DcwRadius.allMd,
        ),
        child: Row(
          children: [
            Icon(
              denied ? Icons.location_off_rounded : Icons.my_location_rounded,
              size: 18,
              color: denied ? colors.warning : colors.textSecondary,
            ),
            const SizedBox(width: DcwSpacing.sm),
            Expanded(
              child: Text(
                denied ? s.jobSharingOff : s.jobSharingOn,
                style: context.text.bodySmall.copyWith(
                  color: denied ? colors.warning : colors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(DcwSpacing.lg),
    decoration: BoxDecoration(
      color: context.colors.surfaceRaised,
      borderRadius: DcwRadius.allLg,
      border: Border.all(color: context.colors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    ),
  );
}

class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 18, color: context.colors.textSecondary),
      const SizedBox(width: DcwSpacing.sm),
      Expanded(
        child: Text(
          text,
          style: context.text.bodySmall.copyWith(
            color: context.colors.textSecondary,
          ),
        ),
      ),
    ],
  );
}
