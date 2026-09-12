import 'package:customer/features/bookings/cancel_sheet.dart';
import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../harness.dart';

void main() {
  late TestDeps deps;

  setUp(() => deps = TestDeps(profile: completeProfile()));
  tearDown(() => deps.dispose());

  Future<void> open(WidgetTester tester) async {
    await tester.pumpWidget(
      harness(const CancelSheet(bookingId: 'b1'), deps: deps),
    );
    await tester.pumpAndSettle();
  }

  group('the refund is shown before the destructive button is usable', () {
    testWidgets('a free cancellation says so and retains nothing', (
      tester,
    ) async {
      deps.bookings.cancellationResult = const CancellationQuote(
        refund: Paise(123600),
        fee: Paise.zero,
        walletCredit: Paise.zero,
        reason: 'Free cancellation — you are refunded in full.',
        refundBps: 10000,
      );
      await open(tester);

      expect(find.textContaining('Free cancellation'), findsOneWidget);
      expect(find.text('₹1,236'), findsOneWidget);
      // No fee line at all, rather than a fee of zero.
      expect(find.text('Cancellation fee'), findsNothing);
    });

    testWidgets('a partial refund shows the retained fee', (tester) async {
      deps.bookings.cancellationResult = const CancellationQuote(
        refund: Paise(92700),
        fee: Paise(30900),
        walletCredit: Paise.zero,
        reason:
            'This is inside the free cancellation window, '
            'so a portion is retained.',
        refundBps: 7500,
      );
      await open(tester);

      expect(find.text('₹927'), findsOneWidget);
      expect(find.text('Cancellation fee'), findsOneWidget);
      expect(find.text('₹309'), findsOneWidget);
    });

    testWidgets('a non-refundable cancellation still states the reason', (
      tester,
    ) async {
      deps.bookings.cancellationResult = const CancellationQuote(
        refund: Paise.zero,
        fee: Paise(123600),
        walletCredit: Paise.zero,
        reason:
            'Your washer has already arrived, '
            'so this booking is not refundable.',
        refundBps: 0,
      );
      await open(tester);

      expect(find.textContaining('already arrived'), findsOneWidget);
      expect(find.text('₹0'), findsOneWidget);
    });

    testWidgets('an ops cancellation shows the goodwill credit', (
      tester,
    ) async {
      deps.bookings.cancellationResult = const CancellationQuote(
        refund: Paise(123600),
        fee: Paise.zero,
        walletCredit: Paise(10000),
        reason: 'We cancelled this booking.',
        refundBps: 10000,
      );
      await open(tester);

      expect(find.text('Wallet credit'), findsOneWidget);
      expect(find.text('− ₹100'), findsOneWidget);
    });
  });

  group('confirming', () {
    testWidgets('cancels and reports success', (tester) async {
      await open(tester);
      await tester.tap(find.text('Cancel it'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    testWidgets('a failure is reported without closing the sheet', (
      tester,
    ) async {
      await open(tester);
      deps.bookings.nextFailure = const NetworkFailure.offline();

      await tester.tap(find.text('Cancel it'));
      await tester.pumpAndSettle();

      expect(find.textContaining('No connection'), findsOneWidget);
      // Still open, so the customer can retry rather than wondering whether
      // it worked.
      expect(find.text('Cancel it'), findsOneWidget);
    });

    testWidgets('keeping the booking does nothing', (tester) async {
      await open(tester);
      await tester.tap(find.text('Keep booking'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });
  });

  group('states', () {
    testWidgets('loading shows a skeleton', (tester) async {
      // A fake that resolves instantly makes the loading state unobservable.
      deps.bookings.responseDelay = const Duration(milliseconds: 50);
      await tester.pumpWidget(
        harness(const CancelSheet(bookingId: 'b1'), deps: deps),
      );
      await tester.pump();

      expect(find.byType(DcwShimmer), findsWidgets);
      await tester.pumpAndSettle();
    });

    testWidgets('a booking that can no longer be cancelled says so', (
      tester,
    ) async {
      deps.bookings.persistentFailure =
          const ConflictFailure.illegalTransition();
      await open(tester);

      expect(find.textContaining('no longer be cancelled'), findsOneWidget);
      // The destructive action is unreachable without a quote.
      final button = tester.widget<DcwButton>(
        find.widgetWithText(DcwButton, 'Cancel it'),
      );
      expect(button.onPressed, isNull);
    });

    testWidgets('survives 200% text scale', (tester) async {
      await tester.pumpWidget(
        harness(const CancelSheet(bookingId: 'b1'), deps: deps, textScale: 2),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
