import 'package:customer/features/bookings/verification_code_phase.dart';
import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:flutter_test/flutter_test.dart';

/// The customer shows a code exactly when the washer's screen asks for one.
///
/// The two mappings live in places that cannot see each other — one in the
/// customer app, one on `WasherJob` in `dcw_data` — and nothing but this stops
/// them drifting. Drift means one app asks for a code the other is not
/// showing, and the job stops with two people standing beside a car.
/// See DECISIONS.md D139.
void main() {
  test('a code is offered for exactly the steps that demand one', () {
    for (final status in BookingStatus.values) {
      final washerAsks = switch (jobStepFor(status)) {
        JobStep.start || JobStep.work => true,
        _ => false,
      };

      expect(
        verificationCodePhaseFor(status) != null,
        washerAsks,
        reason: status.wireName,
      );
    }
  });

  test('and on which of the two it is', () {
    expect(
      verificationCodePhaseFor(BookingStatus.washerArrived),
      BookingCodePhase.start,
      reason: 'the washer has arrived and is asking to start',
    );
    expect(
      verificationCodePhaseFor(BookingStatus.inProgress),
      BookingCodePhase.complete,
      reason: 'the wash is done and the washer is asking to close it',
    );
  });
}
