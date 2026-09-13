import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_harness.dart';

void main() {
  group('DcwSlotChip', () {
    testWidgets('selects on tap', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        harness(
          DcwSlotChip(
            label: '10:00 AM',
            isSelected: false,
            onTap: () => taps++,
          ),
        ),
      );
      await tester.tap(find.byType(DcwSlotChip));
      expect(taps, 1);
    });

    testWidgets('an unavailable slot refuses taps and says why', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(
        harness(
          DcwSlotChip(
            label: '08:00 AM',
            isSelected: false,
            onTap: () => taps++,
            unavailable: DcwSlotUnavailableReason.past,
          ),
        ),
      );
      await tester.tap(find.byType(DcwSlotChip));
      expect(taps, 0);

      // A disabled control that explains itself beats one that just ignores
      // the user.
      final node = tester.getSemantics(find.byType(DcwSlotChip));
      expect(node.hint, en.slotPast);
    });

    testWidgets('each unavailable reason announces distinctly', (tester) async {
      // Read from the catalogue rather than restated here. The hint used to
      // be three literals in the widget that disagreed with these three keys,
      // and a test spelling the copy out a third time would have agreed with
      // the widget and missed it.
      final expected = {
        DcwSlotUnavailableReason.past: en.slotPast,
        DcwSlotUnavailableReason.full: en.slotFullyBooked,
        DcwSlotUnavailableReason.insideLeadTime: en.slotTooSoon,
      };
      expect(expected.values.toSet(), hasLength(3));
      for (final entry in expected.entries) {
        await tester.pumpWidget(
          harness(
            DcwSlotChip(
              label: '10:00 AM',
              isSelected: false,
              onTap: () {},
              unavailable: entry.key,
            ),
          ),
        );
        expect(
          tester.getSemantics(find.byType(DcwSlotChip)).hint,
          entry.value,
        );
      }
    });

    testWidgets('shows scarcity only when supply is genuinely tight', (
      tester,
    ) async {
      await tester.pumpWidget(
        harness(
          DcwSlotChip(
            label: '10:00 AM',
            isSelected: false,
            onTap: () {},
            remainingCapacity: 2,
          ),
        ),
      );
      expect(find.text(en.slotPlacesLeft(2)), findsOneWidget);

      // "8 left" is not information, it is noise.
      await tester.pumpWidget(
        harness(
          DcwSlotChip(
            label: '11:00 AM',
            isSelected: false,
            onTap: () {},
            remainingCapacity: 8,
          ),
        ),
      );
      expect(find.textContaining('left'), findsNothing);
    });

    testWidgets('meets the minimum tap target', (tester) async {
      await tester.pumpWidget(
        harness(
          DcwSlotChip(label: '10:00 AM', isSelected: false, onTap: () {}),
        ),
      );
      await expectMeetsTapTarget(tester, find.byType(DcwSlotChip));
    });
  });
}
