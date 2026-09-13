import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:washer/features/earnings/earnings_screen.dart';
import 'package:washer/features/jobs/jobs_screen.dart';
import 'package:washer/features/settings/language_screen.dart';
import 'package:washer/features/settings/locale_controller.dart';
import 'package:washer/features/status/status_screen.dart';

import '../harness.dart';

void main() {
  late TestDeps deps;

  tearDown(() async {
    await deps.location.dispose();
    await deps.tracking.dispose();
    await deps.push.dispose();
    deps.dispose();
  });

  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    Locale locale = const Locale('en'),
    bool signIn = true,
  }) async {
    deps = TestDeps(profile: completeProfile(), washer: activeWasher());
    await tester.pumpWidget(harness(child, deps: deps, locale: locale));
    if (signIn) await deps.signIn(tester);
    await tester.pumpAndSettle();
  }

  testWidgets('the jobs board reads in Hindi', (tester) async {
    // The washer app matters more here than the customer one: a field worker
    // handed a phone somebody else set up should still be able to read it.
    await pump(tester, const JobsScreen(), locale: const Locale('hi'));

    expect(find.text('आपके काम'), findsOneWidget);
    expect(find.text('अभी कोई काम नहीं'), findsOneWidget);
    expect(find.text('No jobs right now'), findsNothing);
  });

  testWidgets('and in English', (tester) async {
    await pump(tester, const JobsScreen());

    expect(find.text('Your jobs'), findsOneWidget);
    expect(find.text('No jobs right now'), findsOneWidget);
  });

  testWidgets('a payout status reads in Hindi', (tester) async {
    // Payout.statusLabel was English on a model shared with the customer app
    // and the ops console. A washer asking where their money is reads this.
    deps = TestDeps(profile: completeProfile(), washer: activeWasher());
    deps.earnings.seedPayout(
      Payout(
        id: 'p1',
        periodStart: DateTime.utc(2026, 9, 7),
        periodEnd: DateTime.utc(2026, 9, 13),
        amountPaise: const Paise(500000),
        status: 'processed',
        createdAt: DateTime.utc(2026, 9, 14),
        utr: 'UTR123456789',
      ),
    );
    await tester.pumpWidget(
      harness(const EarningsScreen(), deps: deps, locale: const Locale('hi')),
    );
    await deps.signIn(tester);
    await tester.pumpAndSettle();

    expect(find.text('भुगतान हुआ'), findsOneWidget);
    expect(find.text('Paid'), findsNothing);
  });

  testWidgets('the account screen reads in Hindi', (tester) async {
    // It held the whole catalogue and used none of it: the copy for a blocked
    // washer lived on WasherProfile, in English, where no catalogue reaches.
    // A washer who cannot take jobs is the washer most in need of reading why.
    deps = TestDeps(
      profile: completeProfile(),
      washer: washerWith(WasherStatus.paused),
    );
    await tester.pumpWidget(
      harness(const StatusScreen(), deps: deps, locale: const Locale('hi')),
    );
    await deps.signIn(tester);
    await tester.pumpAndSettle();

    expect(find.text('आपका अकाउंट'), findsOneWidget);
    expect(find.text('आपका अकाउंट रोका गया है'), findsOneWidget);
    expect(find.text('पहचान सत्यापित'), findsOneWidget);
    expect(find.text('Your account is paused'), findsNothing);
  });

  testWidgets('the language picker offers both, each named in itself', (
    tester,
  ) async {
    await pump(tester, const LanguageScreen(), signIn: false);

    expect(find.text('Match my phone'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    expect(find.text('हिन्दी'), findsOneWidget);
  });

  testWidgets('choosing Hindi is remembered in state', (tester) async {
    await pump(tester, const LanguageScreen(), signIn: false);

    await tester.tap(find.text('हिन्दी'));
    await tester.pumpAndSettle();

    expect(deps.container.read(localeProvider)?.languageCode, 'hi');
  });
}
