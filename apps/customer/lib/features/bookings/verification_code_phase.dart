import 'package:dcw_core/dcw_core.dart';

/// Which code the washer is about to ask for, if any.
///
/// Only the two states where somebody is standing there waiting for it.
/// Fetching earlier would not be harmful, but every fetch rotates the code,
/// and a code on screen while the washer is still driving is one the customer
/// can read to whoever knocks first.
///
/// This has to agree with `WasherJob.step`, which is what decides whether the
/// washer's screen asks: a mismatch means one app asks for a code the other is
/// not showing, and the job stops. A test pins the two together, because the
/// mapping lives in two packages that cannot see each other.
/// See DECISIONS.md D139.
BookingCodePhase? verificationCodePhaseFor(BookingStatus status) =>
    switch (status) {
      BookingStatus.washerArrived => BookingCodePhase.start,
      BookingStatus.inProgress => BookingCodePhase.complete,
      _ => null,
    };
