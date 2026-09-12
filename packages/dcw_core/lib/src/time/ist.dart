/// India Standard Time helpers.
///
/// India observes UTC+05:30 year-round and has never operated daylight saving
/// since independence. That makes a fixed offset correct here, and lets the
/// whole app avoid a timezone-database dependency — but it is an assumption
/// worth stating out loud, because it is *not* safe for any other market.
abstract final class Ist {
  /// India Standard Time's fixed offset from UTC.
  static const Duration offset = Duration(hours: 5, minutes: 30);

  /// IANA identifier, for anything that needs to name the zone (Postgres,
  /// analytics payloads, ICS files).
  static const String zoneId = 'Asia/Kolkata';

  /// The current moment expressed in IST wall-clock terms.
  ///
  /// The returned [DateTime] is flagged UTC so that no platform ever re-applies
  /// a local offset to it. Treat it as "wall clock in Mumbai", not as an
  /// instant — use [instantOf] to go back to a real instant.
  static DateTime now() => toIst(DateTime.now());

  /// Converts any instant to IST wall-clock.
  static DateTime toIst(DateTime instant) =>
      instant.toUtc().add(offset).copyWith(isUtc: true);

  /// Converts IST wall-clock back to a true UTC instant.
  static DateTime instantOf(DateTime istWallClock) => DateTime.utc(
    istWallClock.year,
    istWallClock.month,
    istWallClock.day,
    istWallClock.hour,
    istWallClock.minute,
    istWallClock.second,
    istWallClock.millisecond,
  ).subtract(offset);

  /// Midnight at the start of [istWallClock]'s day, in IST terms.
  static DateTime startOfDay(DateTime istWallClock) => DateTime.utc(
    istWallClock.year,
    istWallClock.month,
    istWallClock.day,
  );

  /// Whether two IST wall-clock values fall on the same calendar day.
  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Today's date in IST, as `YYYY-MM-DD` — the form the `slots` table uses.
  static String dateKey(DateTime istWallClock) =>
      '${istWallClock.year.toString().padLeft(4, '0')}-'
      '${istWallClock.month.toString().padLeft(2, '0')}-'
      '${istWallClock.day.toString().padLeft(2, '0')}';

  /// Whether an IST slot start has already passed, relative to [reference]
  /// (defaults to now). Used to grey out slots in the funnel.
  static bool isPast(DateTime istSlotStart, {DateTime? reference}) =>
      istSlotStart.isBefore(reference ?? now());

  /// Whether [istSlotStart] falls inside the booking lead-time window and so
  /// cannot be booked. [leadTime] comes from `app_config`, never a constant.
  static bool isInsideLeadTime(
    DateTime istSlotStart,
    Duration leadTime, {
    DateTime? reference,
  }) => istSlotStart.isBefore((reference ?? now()).add(leadTime));
}
