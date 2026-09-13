import 'package:customer/features/bookings/bookings_screen.dart';
import 'package:customer/src/l10n/app_strings_en.dart';
import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

import '../harness.dart';

Booking booking({
  required String id,
  required BookingStatus status,
  String code = 'DCW-2609-0001',
  String? service = 'Premium Wash',
  String? vehicle = 'KA 01 AB 1234',
  Paise total = const Paise(123600),
  DateTime? start,
}) {
  final scheduled = start ?? DateTime.utc(2026, 9, 20, 4, 30);
  return Booking(
    id: id,
    bookingCode: code,
    status: status,
    scheduledStart: scheduled,
    scheduledEnd: scheduled.add(const Duration(minutes: 60)),
    paymentMode: PaymentMode.online,
    paymentStatus: PaymentStatus.paid,
    basePricePaise: const Paise(99000),
    addonsPricePaise: Paise.zero,
    travelFeePaise: const Paise(5000),
    surgeUpliftPaise: Paise.zero,
    discountPaise: Paise.zero,
    subtotalPaise: const Paise(104000),
    gstPaise: const Paise(18720),
    roundOffPaise: const Paise(80),
    totalPaise: total,
    surgeMultiplierBps: 10000,
    gstRateBps: 1800,
    serviceName: service,
    vehicleLabel: vehicle,
  );
}

void main() {
  late TestDeps deps;

  tearDown(() => deps.dispose());

  Future<void> pumpList(WidgetTester tester, List<Booking> bookings) async {
    deps = TestDeps(profile: completeProfile());
    bookings.forEach(deps.bookings.seed);
    await tester.pumpWidget(
      harness(const BookingsScreen(), deps: deps),
    );
    await deps.signIn(tester);
    await tester.pumpAndSettle();
  }

  testWidgets('renders one card per booking, with status and total', (
    tester,
  ) async {
    await pumpList(tester, [
      booking(id: 'b1', status: BookingStatus.confirmed),
      booking(
        id: 'b2',
        status: BookingStatus.completed,
        code: 'DCW-2609-0002',
        total: const Paise(85000),
      ),
    ]);

    expect(find.text('Confirmed'), findsOneWidget);
    expect(find.text('Completed'), findsOneWidget);
    expect(find.text('₹1,236'), findsOneWidget);
    expect(find.text('₹850'), findsOneWidget);
    expect(find.text('DCW-2609-0001'), findsOneWidget);
    expect(find.text('DCW-2609-0002'), findsOneWidget);
  });

  testWidgets('empty state offers a way to book rather than a dead end', (
    tester,
  ) async {
    await pumpList(tester, []);

    expect(find.text('No bookings yet'), findsOneWidget);
    expect(find.text('Book a wash'), findsOneWidget);
  });

  testWidgets('failure is recoverable, not terminal', (tester) async {
    deps = TestDeps(profile: completeProfile());
    deps.bookings.persistentFailure = const NetworkFailure.offline();
    await tester.pumpWidget(harness(const BookingsScreen(), deps: deps));
    await deps.signIn(tester);
    await tester.pumpAndSettle();

    expect(find.text('Could not load your bookings'), findsOneWidget);

    // Retry has to actually re-fetch: clearing the failure and tapping should
    // produce the list, not a permanently stuck error.
    deps.bookings
      ..persistentFailure = null
      ..seed(booking(id: 'b1', status: BookingStatus.confirmed));
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text('Confirmed'), findsOneWidget);
  });

  testWidgets('status is never colour alone', (tester) async {
    // A cancelled booking and a confirmed one differ in colour; they must also
    // differ in words, or the distinction is invisible to a screen reader.
    await pumpList(tester, [
      booking(id: 'b1', status: BookingStatus.cancelledByCustomer),
      booking(
        id: 'b2',
        status: BookingStatus.confirmed,
        code: 'DCW-2609-0002',
      ),
    ]);

    expect(find.text('Cancelled'), findsOneWidget);
    expect(find.text('Confirmed'), findsOneWidget);
  });

  testWidgets('relative day labels beat raw dates for the near future', (
    tester,
  ) async {
    final nowIst = Ist.now();
    final todayAtTen = Ist.instantOf(
      DateTime(nowIst.year, nowIst.month, nowIst.day, 10),
    );
    final tomorrow = todayAtTen.add(const Duration(days: 1));

    await pumpList(tester, [
      booking(id: 'b1', status: BookingStatus.confirmed, start: todayAtTen),
      booking(
        id: 'b2',
        status: BookingStatus.assigned,
        code: 'DCW-2609-0002',
        start: tomorrow,
      ),
    ]);

    // The words come from the catalogue and the clock from intl, so this
    // asserts the choice the screen makes — a relative day rather than a date
    // — instead of restating either one's output. The clock used to be built
    // by hand here and read "10:00 AM" in every language.
    final en = AppStringsEn();
    final tenOClock = DateFormat.jm('en').format(Ist.toIst(todayAtTen));

    expect(
      find.textContaining(en.whenDayTime(en.dayToday, tenOClock)),
      findsOneWidget,
    );
    expect(
      find.textContaining(en.whenDayTime(en.dayTomorrow, tenOClock)),
      findsOneWidget,
    );
    // And not the fallback, which is what a date would mean.
    expect(find.textContaining('/'), findsNothing);
  });

  testWidgets('survives 200% text scale without overflow', (tester) async {
    deps = TestDeps(profile: completeProfile());
    deps.bookings.seed(booking(id: 'b1', status: BookingStatus.confirmed));
    await tester.pumpWidget(
      harness(const BookingsScreen(), deps: deps, textScale: 2),
    );
    await deps.signIn(tester);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
