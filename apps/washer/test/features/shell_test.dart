import 'package:dcw_core/dcw_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:washer/app.dart';

import '../harness.dart';

/// The working app, driven through its real router.
///
/// Sign out used to be an icon in the jobs screen's app bar, one mis-tap from
/// the button a washer presses all day.
void main() {
  late TestDeps deps;

  tearDown(() async {
    await deps.location.dispose();
    await deps.tracking.dispose();
    await deps.push.dispose();
    deps.dispose();
  });

  Future<void> open(
    WidgetTester tester, {
    WasherStatus status = WasherStatus.active,
    double textScale = 1.0,
  }) async {
    deps = TestDeps(profile: completeProfile(), washer: washerWith(status));
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
        child: UncontrolledProviderScope(
          container: deps.container,
          child: const WasherApp(),
        ),
      ),
    );
    await deps.signIn(tester);
    await tester.pumpAndSettle();
  }

  testWidgets('offers jobs, earnings and account', (tester) async {
    await open(tester);

    expect(find.text('Jobs'), findsOneWidget);
    expect(find.text('Earnings'), findsOneWidget);
    expect(find.text('Account'), findsOneWidget);
  });

  testWidgets('earnings is a tab, not a button in the title bar', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.text('Earnings'));
    await tester.pumpAndSettle();

    // The tab and the screen share the word "Earnings", so assert on
    // something only the screen has.
    expect(find.text('Your balance'), findsOneWidget);
  });

  testWidgets('signing out lives in Account, away from the working screen', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('Sign out'), findsNothing);

    await tester.tap(find.text('Account'));
    await tester.pumpAndSettle();

    expect(find.text('Sign out'), findsOneWidget);
  });

  testWidgets('a washer who cannot work sees the gate, not the bar', (
    tester,
  ) async {
    // The redirect holds them on the status screen, and a bottom bar there
    // would offer three tabs they are not allowed into.
    await open(tester, status: WasherStatus.paused);

    expect(find.text('Your account is paused'), findsOneWidget);
    expect(find.text('Jobs'), findsNothing);
    expect(find.text('Earnings'), findsNothing);
  });

  testWidgets('the account screen repeats what is outstanding', (tester) async {
    // A washer whose account lapses mid-shift finds out from the job list
    // going quiet. This is where they look first.
    await open(tester);
    await tester.tap(find.text('Account'));
    await tester.pumpAndSettle();

    expect(find.text('Identity verified'), findsOneWidget);
    expect(find.text('Approved to work'), findsOneWidget);
  });

  testWidgets('survives 200% text scale', (tester) async {
    // A 56-high bar with a one-word label under a glyph is the shape most
    // likely to overflow when somebody turns text up — and a washer working
    // outdoors is somebody likely to have turned it up.
    await open(tester, textScale: 2);
    await tester.tap(find.text('Account'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
