import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:washer/features/status/status_screen.dart';
import 'package:washer/src/l10n/app_strings_en.dart';

import '../harness.dart';

void main() {
  group('washerStageProvider — who may work', () {
    testWidgets('an unauthenticated washer is signed out', (tester) async {
      final deps = TestDeps();
      addTearDown(deps.dispose);
      await tester.pumpWidget(harness(const SizedBox.shrink(), deps: deps));
      await deps.warm(tester);

      expect(deps.container.read(washerStageProvider), WasherStage.signedOut);
    });

    testWidgets('an authenticated washer without a profile needs one', (
      tester,
    ) async {
      final deps = TestDeps();
      addTearDown(deps.dispose);
      await tester.pumpWidget(harness(const SizedBox.shrink(), deps: deps));
      await deps.signIn(tester);

      expect(
        deps.container.read(washerStageProvider),
        WasherStage.needsProfile,
      );
    });

    testWidgets('a washer with no washer_profiles row cannot work', (
      tester,
    ) async {
      // Authenticated and registered, but never onboarded as a washer.
      final deps = TestDeps(profile: completeProfile());
      addTearDown(deps.dispose);
      await tester.pumpWidget(harness(const SizedBox.shrink(), deps: deps));
      await deps.signIn(tester);

      expect(deps.container.read(washerStageProvider), WasherStage.notActive);
    });

    testWidgets('only an active washer reaches the job list', (tester) async {
      for (final status in WasherStatus.values) {
        final deps = TestDeps(
          profile: completeProfile(),
          washer: washerWith(status),
        );
        await tester.pumpWidget(harness(const SizedBox.shrink(), deps: deps));
        await deps.signIn(tester);

        expect(
          deps.container.read(washerStageProvider),
          status == WasherStatus.active
              ? WasherStage.ready
              : WasherStage.notActive,
          reason:
              '${status.wireName} must '
              '${status == WasherStatus.active ? '' : 'not '}reach jobs',
        );
        deps.dispose();
      }
    });
  });

  group('StatusScreen', () {
    testWidgets('tells an applicant what happens next', (tester) async {
      final deps = TestDeps(
        profile: completeProfile(),
        washer: washerWith(WasherStatus.applied),
      );
      addTearDown(deps.dispose);
      await tester.pumpWidget(harness(const StatusScreen(), deps: deps));
      await deps.signIn(tester);

      expect(find.text('Application received'), findsOneWidget);
      expect(find.textContaining('We will call you'), findsOneWidget);
      expect(find.text('Applied'), findsOneWidget);
    });

    testWidgets('a paused washer is told to contact support', (tester) async {
      final deps = TestDeps(
        profile: completeProfile(),
        washer: washerWith(WasherStatus.paused),
      );
      addTearDown(deps.dispose);
      await tester.pumpWidget(harness(const StatusScreen(), deps: deps));
      await deps.signIn(tester);

      expect(find.text('Your account is paused'), findsOneWidget);
      expect(find.textContaining('Contact support'), findsOneWidget);
    });

    testWidgets('each blocked state says something different', (tester) async {
      // "You cannot work" is useless: a washer needs to know whether to wait,
      // act, or call someone.
      final strings = AppStringsEn();
      final seen = <String>{};
      for (final status in WasherStatus.values) {
        if (status == WasherStatus.active) continue;
        final profile = washerWith(status);
        final (headline, detail) = blockedCopy(strings, profile.status);
        seen.add('$headline|$detail');
      }
      expect(seen, hasLength(4));
    });

    testWidgets('shows the verification checklist', (tester) async {
      final deps = TestDeps(
        profile: completeProfile(),
        washer: washerWith(WasherStatus.underReview),
      );
      addTearDown(deps.dispose);
      await tester.pumpWidget(harness(const StatusScreen(), deps: deps));
      await deps.signIn(tester);

      expect(find.text('Identity verified'), findsOneWidget);
      expect(find.text('Approved to work'), findsOneWidget);
    });

    testWidgets('a washer who never applied is asked to, not shown an error', (
      tester,
    ) async {
      final deps = TestDeps(profile: completeProfile());
      addTearDown(deps.dispose);
      await tester.pumpWidget(harness(const StatusScreen(), deps: deps));
      await deps.signIn(tester);

      expect(find.text('Apply to wash with WASHIT'), findsOneWidget);
    });

    testWidgets('a customer number is told it cannot apply here', (
      tester,
    ) async {
      final deps = TestDeps(
        profile: completeProfile().copyWith(role: UserRole.customer),
      );
      addTearDown(deps.dispose);
      await tester.pumpWidget(harness(const StatusScreen(), deps: deps));
      await deps.signIn(tester);

      expect(find.text('This number is a customer account'), findsOneWidget);
      expect(find.text('Apply'), findsNothing);
    });

    testWidgets('applying turns into an application received', (tester) async {
      final deps = TestDeps(profile: completeProfile());
      addTearDown(deps.dispose);
      deps.washers
        ..areas = const [ServiceArea(id: 'z1', name: 'Malad & nearby')]
        ..applied = washerWith(WasherStatus.applied);
      await tester.pumpWidget(harness(const StatusScreen(), deps: deps));
      await deps.signIn(tester);

      expect(find.text('Malad & nearby'), findsOneWidget);
      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();

      expect(find.text('Application received'), findsOneWidget);
    });

    testWidgets('a fetch failure offers a retry', (tester) async {
      final deps = TestDeps(profile: completeProfile());
      addTearDown(deps.dispose);
      deps.washers.persistentFailure = const NetworkFailure.offline();
      await tester.pumpWidget(harness(const StatusScreen(), deps: deps));
      await tester.pumpAndSettle();

      expect(find.text('Could not load your account'), findsOneWidget);
      expect(find.byType(DcwButton), findsWidgets);
    });
  });
}
