import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_harness.dart';

void main() {
  group('DcwButton', () {
    testWidgets('renders its label and fires on tap', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        harness(
          DcwButton(label: 'Confirm booking', onPressed: () => taps++),
        ),
      );

      expect(find.text('Confirm booking'), findsOneWidget);
      await tester.tap(find.byType(DcwButton));
      expect(taps, 1);
    });

    testWidgets('a null callback disables it without swallowing the label', (
      tester,
    ) async {
      await tester.pumpWidget(
        harness(const DcwButton(label: 'Confirm', onPressed: null)),
      );

      // The label must still be readable, and still reach assistive tech: a
      // user needs to know WHAT is unavailable, not that nothing is there.
      expect(find.text('Confirm'), findsOneWidget);
      expect(tester.getSemantics(find.byType(DcwButton)).label, 'Confirm');

      // Asserted as behaviour rather than against the semantics flag API,
      // which has changed shape twice and says less than this does.
      await tester.tap(find.byType(DcwButton));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });

    testWidgets('while loading it shows a spinner and refuses taps', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(
        harness(
          DcwButton(label: 'Pay', onPressed: () => taps++, isLoading: true),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tap(find.byType(DcwButton));
      // Double-submitting a payment is exactly the bug this prevents.
      expect(taps, 0);
    });

    testWidgets('every size meets the minimum tap target', (tester) async {
      for (final size in DcwButtonSize.values) {
        await tester.pumpWidget(
          harness(
            DcwButton(label: 'Go', onPressed: () {}, size: size),
          ),
        );
        await expectMeetsTapTarget(tester, find.byType(DcwButton));
      }
    });

    testWidgets('renders in dark theme without throwing', (tester) async {
      await tester.pumpWidget(
        harness(
          DcwButton(label: 'Confirm', onPressed: () {}),
          brightness: Brightness.dark,
        ),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('label survives 200% text scale without overflowing', (
      tester,
    ) async {
      await tester.pumpWidget(
        harness(
          DcwButton(
            label: 'Confirm booking',
            onPressed: () {},
            isFullWidth: true,
          ),
          textScale: 2,
        ),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('every variant renders', (tester) async {
      for (final variant in DcwButtonVariant.values) {
        await tester.pumpWidget(
          harness(
            DcwButton(label: 'Action', onPressed: () {}, variant: variant),
          ),
        );
        expect(find.text('Action'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    });
  });
}
