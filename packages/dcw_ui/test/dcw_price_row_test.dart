import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_harness.dart';

void main() {
  group('DcwPriceRow', () {
    testWidgets('formats rupees with Indian digit grouping', (tester) async {
      await tester.pumpWidget(
        harness(
          DcwPriceRow(label: 'Full Detail', amount: Paise.fromRupees(123456)),
        ),
      );
      // Indian grouping, not 123,456.
      expect(find.text('₹1,23,456'), findsOneWidget);
    });

    testWidgets('a discount line renders with a minus', (tester) async {
      await tester.pumpWidget(
        harness(
          DcwPriceRow(
            label: 'Coupon FIRST50',
            amount: Paise.fromRupees(150),
            style: DcwPriceRowStyle.discount,
          ),
        ),
      );
      expect(find.text('− ₹150'), findsOneWidget);
    });

    testWidgets('shows paise when asked, for invoices', (tester) async {
      await tester.pumpWidget(
        harness(
          const DcwPriceRow(
            label: 'Total',
            amount: Paise(80995),
            showExactPaise: true,
          ),
        ),
      );
      expect(find.text('₹809.95'), findsOneWidget);
    });

    testWidgets('renders a caption for surge and travel context', (
      tester,
    ) async {
      await tester.pumpWidget(
        harness(
          DcwPriceRow(
            label: 'Surge',
            amount: Paise.fromRupees(139),
            caption: '1.2x peak',
          ),
        ),
      );
      expect(find.text('1.2x peak'), findsOneWidget);
    });

    testWidgets('announces label and amount as one statement', (tester) async {
      await tester.pumpWidget(
        harness(
          DcwPriceRow(label: 'Travel fee', amount: Paise.fromRupees(49)),
        ),
      );
      final node = tester.getSemantics(find.byType(DcwPriceRow));
      expect(node.label, 'Travel fee, ₹49');
    });

    testWidgets('survives 200% text scale', (tester) async {
      await tester.pumpWidget(
        harness(
          DcwPriceRow(
            label: 'Foam Wash (Sedan)',
            amount: Paise.fromRupees(499),
          ),
          textScale: 2,
        ),
      );
      expect(tester.takeException(), isNull);
    });
  });
}
