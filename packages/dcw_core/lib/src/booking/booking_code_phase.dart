/// Which of a booking's two verification codes is wanted.
///
/// The washer asks for [start] once they have arrived and for [complete] when
/// the wash is finished, and cannot move the job on without hearing it. The
/// codes live only as bcrypt hashes in `private.booking_secrets`, so the only
/// way to know one is to ask for a fresh one.
enum BookingCodePhase {
  start('start'),
  complete('complete');

  const BookingCodePhase(this.wireName);

  final String wireName;
}
