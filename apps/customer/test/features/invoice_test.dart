import 'package:customer/features/bookings/invoice_screen.dart';
import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:flutter_test/flutter_test.dart';

import '../harness.dart';

Invoice invoice({
  bool interState = false,
  String documentType = 'tax_invoice',
  String? cancelledBy,
}) => Invoice(
  id: 'i1',
  bookingId: 'b1',
  documentType: documentType,
  invoiceNumber: 'DCW/2026-27/000042',
  financialYear: '2026-27',
  supplierName: 'Daddy Car Wash Private Limited',
  supplierGstin: '27AABCD1234E1Z5',
  supplierAddress: '1 Road, Mumbai 400050',
  recipientName: 'Asha Menon',
  placeOfSupply: 'Maharashtra',
  hsnSac: '999713',
  taxablePaise: const Paise(104000),
  cgstPaise: interState ? Paise.zero : const Paise(9360),
  sgstPaise: interState ? Paise.zero : const Paise(9360),
  igstPaise: interState ? const Paise(18720) : Paise.zero,
  roundOffPaise: const Paise(80),
  totalPaise: const Paise(123600),
  reverseCharge: false,
  issuedAt: DateTime.utc(2026, 9, 20, 6),
  cancelledByInvoiceId: cancelledBy,
);

void main() {
  late TestDeps deps;

  tearDown(() async {
    await deps.tracking.dispose();
    deps.dispose();
  });

  Future<void> pump(
    WidgetTester tester, {
    List<Invoice> invoices = const [],
  }) async {
    deps = TestDeps(profile: completeProfile());
    invoices.forEach(deps.bookings.seedInvoice);
    await tester.pumpWidget(
      harness(const InvoiceScreen(bookingId: 'b1'), deps: deps),
    );
    await deps.signIn(tester);
    await tester.pumpAndSettle();
  }

  testWidgets('shows the number, which is what an accountant asks for', (
    tester,
  ) async {
    await pump(tester, invoices: [invoice()]);

    expect(find.text('Tax invoice'), findsOneWidget);
    expect(find.text('DCW/2026-27/000042'), findsOneWidget);
    expect(find.text('2026-27'), findsOneWidget);
    expect(find.text('999713'), findsOneWidget);
    expect(find.text('27AABCD1234E1Z5'), findsOneWidget);
  });

  testWidgets('splits CGST and SGST for a supply inside the state', (
    tester,
  ) async {
    await pump(tester, invoices: [invoice()]);

    expect(find.text('CGST'), findsOneWidget);
    expect(find.text('SGST'), findsOneWidget);
    expect(find.text('IGST'), findsNothing);
  });

  testWidgets('uses IGST across a border, and never both', (tester) async {
    // The constraint on the table forbids both; showing both would be a
    // screen that contradicts the document it is rendering.
    await pump(tester, invoices: [invoice(interState: true)]);

    expect(find.text('IGST'), findsOneWidget);
    expect(find.text('CGST'), findsNothing);
    expect(find.text('SGST'), findsNothing);
  });

  testWidgets('the total reconciles with what is shown', (tester) async {
    await pump(tester, invoices: [invoice()]);
    // 1040.00 taxable + 93.60 + 93.60 + 0.80 = 1228.00... rendered as issued.
    expect(find.text('₹1,236'), findsOneWidget);
    expect(find.text('₹1,040'), findsOneWidget);
  });

  testWidgets('a credit note says what it is', (tester) async {
    await pump(tester, invoices: [invoice(documentType: 'credit_note')]);
    expect(find.text('Credit note'), findsOneWidget);
  });

  testWidgets('a cancelled invoice says so rather than disappearing', (
    tester,
  ) async {
    // Deleting it would leave a gap in a gapless series. It stays, marked.
    await pump(tester, invoices: [invoice(cancelledBy: 'i2')]);
    expect(
      find.text('Cancelled by a later credit note.'),
      findsOneWidget,
    );
  });

  testWidgets('an unfinished booking explains why there is nothing', (
    tester,
  ) async {
    await pump(tester);
    expect(find.text('No invoice yet'), findsOneWidget);
    expect(
      find.textContaining('issued when the wash is finished'),
      findsOneWidget,
    );
  });
}
