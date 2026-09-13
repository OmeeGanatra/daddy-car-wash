import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:washer/features/earnings/earnings_screen.dart';

import '../harness.dart';

JobEarning partnerJob({
  String id = 'e1',
  String? payoutId,
}) => JobEarning(
  id: id,
  bookingId: 'b1',
  supplyModel: SupplyModel.partner,
  grossPaise: const Paise(100000),
  commissionPaise: const Paise(25000),
  incentivePaise: Paise.zero,
  tcsPaise: const Paise(500),
  tds194oPaise: const Paise(100),
  gstOnCommissionPaise: const Paise(4500),
  netPaise: const Paise(69900),
  createdAt: DateTime.utc(2026, 9, 13),
  payoutId: payoutId,
  bookingCode: 'DCW-2609-0001',
);

JobEarning employeeJob() => JobEarning(
  id: 'e2',
  bookingId: 'b2',
  supplyModel: SupplyModel.employee,
  grossPaise: const Paise(40000),
  commissionPaise: Paise.zero,
  incentivePaise: Paise.zero,
  tcsPaise: Paise.zero,
  tds194oPaise: Paise.zero,
  gstOnCommissionPaise: Paise.zero,
  netPaise: const Paise(40000),
  createdAt: DateTime.utc(2026, 9, 13),
  bookingCode: 'DCW-2609-0002',
);

LedgerEntry entry({
  required String reason,
  required Paise amount,
  required Paise balance,
  String direction = 'credit',
}) => LedgerEntry(
  id: 'l-$reason',
  direction: direction,
  amountPaise: amount,
  balanceAfterPaise: balance,
  reason: reason,
  createdAt: DateTime.utc(2026, 9, 13),
);

void main() {
  late TestDeps deps;

  tearDown(() async {
    await deps.location.dispose();
    await deps.tracking.dispose();
    await deps.push.dispose();
    deps.dispose();
  });

  Future<void> pump(
    WidgetTester tester, {
    List<JobEarning> earnings = const [],
    List<LedgerEntry> ledger = const [],
    List<Payout> payouts = const [],
    double textScale = 1.0,
  }) async {
    deps = TestDeps(profile: completeProfile(), washer: activeWasher());
    earnings.forEach(deps.earnings.seedEarning);
    ledger.forEach(deps.earnings.seedLedger);
    payouts.forEach(deps.earnings.seedPayout);
    await tester.pumpWidget(
      harness(const EarningsScreen(), deps: deps, textScale: textScale),
    );
    await deps.signIn(tester);
    await tester.pumpAndSettle();
  }

  group('the balance', () {
    testWidgets('is the latest ledger line, not a sum of the page', (
      tester,
    ) async {
      // Summing the rows on screen would be silently wrong the moment there
      // are more of them than the page fetches.
      await pump(
        tester,
        ledger: [
          entry(
            reason: 'job_earning',
            amount: const Paise(69900),
            balance: const Paise(250000),
          ),
          entry(
            reason: 'job_earning',
            amount: const Paise(69900),
            balance: const Paise(180100),
          ),
        ],
      );

      expect(find.text('₹2,500'), findsOneWidget);
    });

    testWidgets('reads zero with no history rather than showing nothing', (
      tester,
    ) async {
      await pump(tester);
      // Twice: the balance and the unpaid total are both zero, and both are
      // more useful shown than hidden.
      expect(find.text('₹0'), findsNWidgets(2));
    });
  });

  group('deductions', () {
    testWidgets('are named one by one for a partner', (tester) async {
      // A washer who sees only a net figure smaller than the job was worth
      // concludes the company is taking more than it said.
      await pump(tester, earnings: [partnerJob()]);

      expect(find.text('Job value'), findsOneWidget);
      expect(find.text('Platform commission'), findsOneWidget);
      expect(find.text('GST on commission'), findsOneWidget);
      expect(find.text('TCS (GST §52)'), findsOneWidget);
      expect(find.text('TDS (income tax §194-O)'), findsOneWidget);
      expect(find.text('− ₹250'), findsOneWidget);
      expect(find.text('− ₹5'), findsOneWidget);
      expect(find.text('− ₹1'), findsOneWidget);
      // Twice: the job's net, and the "not yet paid out" total, which is the
      // same figure while this is the only unpaid job.
      expect(find.text('₹699'), findsNWidgets(2));
    });

    testWidgets('are absent for an employee, who has none', (tester) async {
      // An empty deductions section reads as something hidden.
      await pump(tester, earnings: [employeeJob()]);

      expect(find.text('₹400'), findsNWidgets(2));
      expect(find.text('Platform commission'), findsNothing);
      expect(find.textContaining('TCS'), findsNothing);
    });
  });

  group('cash held', () {
    testWidgets('is shown as counting against what is owed', (tester) async {
      await pump(
        tester,
        ledger: [
          entry(
            reason: 'cash_collected',
            amount: const Paise(118000),
            balance: const Paise(50000),
            direction: 'debit',
          ),
        ],
      );

      expect(find.text('Cash you are holding'), findsOneWidget);
      expect(find.text('− ₹1,180'), findsOneWidget);
      expect(
        find.textContaining('Hand it in and your next payout goes up'),
        findsOneWidget,
      );
    });

    testWidgets('is not mentioned when there is none', (tester) async {
      await pump(
        tester,
        ledger: [
          entry(
            reason: 'job_earning',
            amount: const Paise(69900),
            balance: const Paise(69900),
          ),
        ],
      );
      expect(find.text('Cash you are holding'), findsNothing);
    });
  });

  group('payouts', () {
    testWidgets('show the bank reference, because that is the question', (
      tester,
    ) async {
      await pump(
        tester,
        payouts: [
          Payout(
            id: 'p1',
            periodStart: DateTime.utc(2026, 9, 7),
            periodEnd: DateTime.utc(2026, 9, 13),
            amountPaise: const Paise(500000),
            status: 'processed',
            createdAt: DateTime.utc(2026, 9, 14),
            utr: 'UTR123456789',
          ),
        ],
      );

      expect(find.text('Paid'), findsOneWidget);
      expect(find.text('Ref UTR123456789'), findsOneWidget);
      expect(find.text('₹5,000'), findsOneWidget);
    });

    testWidgets('a failed one says why', (tester) async {
      await pump(
        tester,
        payouts: [
          Payout(
            id: 'p2',
            periodStart: DateTime.utc(2026, 9, 7),
            periodEnd: DateTime.utc(2026, 9, 13),
            amountPaise: const Paise(500000),
            status: 'failed',
            createdAt: DateTime.utc(2026, 9, 14),
            failureReason: 'Bank account name does not match',
          ),
        ],
      );

      expect(find.text('Failed'), findsOneWidget);
      expect(find.text('Bank account name does not match'), findsOneWidget);
    });
  });

  testWidgets('a paid job is marked as such', (tester) async {
    await pump(tester, earnings: [partnerJob(payoutId: 'p1')]);
    expect(find.text('Paid out'), findsOneWidget);
  });

  testWidgets('survives 200% text scale', (tester) async {
    await pump(tester, earnings: [partnerJob()], textScale: 2);
    expect(tester.takeException(), isNull);
  });
}
