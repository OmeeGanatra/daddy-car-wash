import 'package:dcw_data/dcw_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:washer/features/jobs/jobs_screen.dart';

import '../harness.dart';

void main() {
  late TestDeps deps;

  tearDown(() async {
    await deps.location.dispose();
    await deps.tracking.dispose();
    await deps.push.dispose();
    deps.dispose();
  });

  Future<void> pump(WidgetTester tester) async {
    deps = TestDeps(profile: completeProfile(), washer: activeWasher());
    await tester.pumpWidget(harness(const JobsScreen(), deps: deps));
    await deps.signIn(tester);
    await tester.pumpAndSettle();
  }

  testWidgets('the reason comes before the system dialog', (tester) async {
    // The platform grants exactly one prompt and a no is permanent, so it is
    // worth a sentence before spending it.
    await pump(tester);

    expect(find.text('Do not miss a job'), findsOneWidget);
    expect(find.textContaining('Offers last 45 seconds'), findsOneWidget);
    expect(find.text('Turn on notifications'), findsOneWidget);
  });

  testWidgets('asking is what triggers the system prompt', (tester) async {
    await pump(tester);

    await tester.tap(find.text('Turn on notifications'));
    await tester.pumpAndSettle();

    expect(
      deps.container.read(pushRegistrarProvider).permission,
      PushPermission.granted,
    );
  });

  testWidgets('the card goes once the question has been answered', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.text('Turn on notifications'));
    await tester.pumpAndSettle();

    expect(find.text('Do not miss a job'), findsNothing);
  });

  testWidgets('a refusal also retires the card', (tester) async {
    // Asking again would show nothing on iOS, so a card that stays is a
    // button that silently does nothing.
    await pump(tester);
    deps.push.grantOnRequest = PushPermission.denied;

    await tester.tap(find.text('Turn on notifications'));
    await tester.pumpAndSettle();

    expect(find.text('Do not miss a job'), findsNothing);
  });
}
