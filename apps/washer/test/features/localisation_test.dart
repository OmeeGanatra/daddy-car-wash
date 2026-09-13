import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:washer/features/jobs/jobs_screen.dart';
import 'package:washer/features/settings/language_screen.dart';
import 'package:washer/features/settings/locale_controller.dart';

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
