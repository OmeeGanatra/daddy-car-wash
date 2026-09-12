import 'package:dcw_core/dcw_core.dart';
import 'package:test/test.dart';

void main() {
  group('Ist', () {
    test('offset is a fixed five and a half hours', () {
      // India has never observed daylight saving. If this ever changes, every
      // slot calculation in the app changes with it.
      expect(Ist.offset, const Duration(hours: 5, minutes: 30));
      expect(Ist.zoneId, 'Asia/Kolkata');
    });

    test('converts an instant to IST wall clock', () {
      final utc = DateTime.utc(2026, 9, 12, 10);
      final ist = Ist.toIst(utc);
      expect(ist.hour, 15);
      expect(ist.minute, 30);
      expect(ist.day, 12);
    });

    test('rolls the date forward across the IST midnight boundary', () {
      // 19:00 UTC is 00:30 the next day in Mumbai — the case that silently
      // books someone onto the wrong day if the offset is ignored.
      final ist = Ist.toIst(DateTime.utc(2026, 9, 12, 19));
      expect(ist.day, 13);
      expect(ist.hour, 0);
      expect(ist.minute, 30);
    });

    test('round-trips instant -> IST -> instant', () {
      final original = DateTime.utc(2026, 9, 12, 10, 15, 30);
      expect(Ist.instantOf(Ist.toIst(original)), original);
    });

    test('startOfDay gives IST midnight', () {
      final ist = Ist.toIst(DateTime.utc(2026, 9, 12, 19));
      final start = Ist.startOfDay(ist);
      expect(start.day, 13);
      expect(start.hour, 0);
      expect(start.minute, 0);
    });

    test('dateKey formats as the slots table expects', () {
      expect(Ist.dateKey(DateTime.utc(2026, 9, 12)), '2026-09-12');
      expect(Ist.dateKey(DateTime.utc(2026, 12, 25)), '2026-12-25');
      expect(Ist.dateKey(DateTime.utc(2026, 1, 5)), '2026-01-05');
    });

    test('isSameDay compares calendar days, not instants', () {
      final morning = DateTime.utc(2026, 9, 12, 8);
      final evening = DateTime.utc(2026, 9, 12, 23);
      final nextDay = DateTime.utc(2026, 9, 13);
      expect(Ist.isSameDay(morning, evening), isTrue);
      expect(Ist.isSameDay(evening, nextDay), isFalse);
    });

    test('isPast greys out slots that have gone', () {
      final reference = DateTime.utc(2026, 9, 12, 14);
      expect(
        Ist.isPast(DateTime.utc(2026, 9, 12, 13), reference: reference),
        isTrue,
      );
      expect(
        Ist.isPast(DateTime.utc(2026, 9, 12, 15), reference: reference),
        isFalse,
      );
    });

    test('isInsideLeadTime blocks slots too soon to staff', () {
      final reference = DateTime.utc(2026, 9, 12, 14);
      const leadTime = Duration(hours: 2);

      // 15:00 is only an hour out — inside the window.
      expect(
        Ist.isInsideLeadTime(
          DateTime.utc(2026, 9, 12, 15),
          leadTime,
          reference: reference,
        ),
        isTrue,
      );
      // 17:00 is three hours out — bookable.
      expect(
        Ist.isInsideLeadTime(
          DateTime.utc(2026, 9, 12, 17),
          leadTime,
          reference: reference,
        ),
        isFalse,
      );
    });
  });
}
