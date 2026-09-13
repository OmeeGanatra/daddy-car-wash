import 'package:customer/src/l10n/app_strings.dart';
import 'package:dcw_core/dcw_core.dart';

/// Why a cancellation costs what it costs, in the reader's language.
///
/// Here rather than in `dcw_core` or in Postgres, both of which computed this
/// sentence in English and neither of which can reach a catalogue. See
/// DECISIONS.md D116.
///
/// A null reason is a code this build has not heard of — a tier the server
/// grew after it shipped. The sheet still shows the server's own refund and
/// fee underneath, so the honest fallback points at those rather than
/// guessing at a reason or showing nothing at all.
String cancelReasonLabel(AppStrings s, CancellationReason? reason) =>
    switch (reason) {
      CancellationReason.opsCancelled => s.cancelReasonOpsCancelled,
      CancellationReason.arrived => s.cancelReasonArrived,
      CancellationReason.enRoute => s.cancelReasonEnRoute,
      CancellationReason.freeWindow => s.cancelReasonFreeWindow,
      CancellationReason.insideWindow => s.cancelReasonInsideWindow,
      null => s.cancelReasonUnknown,
    };
