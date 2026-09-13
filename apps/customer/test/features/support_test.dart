import 'package:customer/features/support/support_screen.dart';
import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../harness.dart';

SupportTicket ticket({
  String id = 't1',
  String status = 'open',
  List<String> bodies = const ['My card shows two charges.'],
}) => SupportTicket(
  id: id,
  subject: 'Charged twice',
  status: status,
  priority: 'normal',
  category: 'billing',
  createdAt: DateTime.utc(2026, 9, 13),
  updatedAt: DateTime.utc(2026, 9, 13),
  bookingCode: 'DCW-2609-0001',
  messages: [
    for (var i = 0; i < bodies.length; i++)
      TicketMessage(
        id: 'm$i',
        senderId: 'me',
        body: bodies[i],
        createdAt: DateTime.utc(2026, 9, 13, i),
      ),
  ],
);

void main() {
  late TestDeps deps;

  tearDown(() async {
    await deps.tracking.dispose();
    deps.dispose();
  });

  Future<void> pump(
    WidgetTester tester, {
    List<SupportTicket> tickets = const [],
  }) async {
    deps = TestDeps(profile: completeProfile());
    tickets.forEach(deps.support.seed);
    await tester.pumpWidget(harness(const SupportScreen(), deps: deps));
    await deps.signIn(tester);
    await tester.pumpAndSettle();
  }

  group('the list', () {
    testWidgets('explains itself when empty', (tester) async {
      await pump(tester);
      expect(find.text('Nothing to see here'), findsOneWidget);
      expect(find.text('Ask for help'), findsOneWidget);
    });

    testWidgets('shows a conversation, not a receipt', (tester) async {
      // A contact form tells you nothing after you send it, which is why the
      // next thing someone does is send another one.
      await pump(
        tester,
        tickets: [
          ticket(bodies: ['My card shows two charges.', 'Looking into it.']),
        ],
      );

      expect(find.text('Charged twice'), findsOneWidget);
      expect(find.text('My card shows two charges.'), findsOneWidget);
      expect(find.text('Looking into it.'), findsOneWidget);
      expect(find.text('DCW-2609-0001'), findsOneWidget);
    });

    testWidgets('a closed conversation takes no more messages', (tester) async {
      await pump(tester, tickets: [ticket(status: 'closed')]);

      expect(find.text('This conversation is closed.'), findsOneWidget);
      expect(find.text('Send'), findsNothing);
    });
  });

  group('replying', () {
    testWidgets('sends the message', (tester) async {
      await pump(tester, tickets: [ticket()]);

      await tester.enterText(find.byType(EditableText).first, 'Any update?');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Send'));
      await tester.pumpAndSettle();

      expect(deps.support.replies, [('t1', 'Any update?')]);
    });

    testWidgets('will not send nothing', (tester) async {
      await pump(tester, tickets: [ticket()]);
      expect(
        tester
            .widget<DcwButton>(find.widgetWithText(DcwButton, 'Send'))
            .onPressed,
        isNull,
      );
    });
  });

  group('opening one', () {
    Future<void> openSheet(WidgetTester tester) async {
      await tester.tap(find.text('Ask for help'));
      await tester.pumpAndSettle();
    }

    testWidgets('asks what happened, in categories people recognise', (
      tester,
    ) async {
      await pump(tester);
      await openSheet(tester);

      expect(find.text('What has happened?'), findsOneWidget);
      expect(find.text('Something about a wash'), findsOneWidget);
      expect(find.text('A charge or a refund'), findsOneWidget);
    });

    testWidgets('needs both a subject and a message', (tester) async {
      await pump(tester);
      await openSheet(tester);

      final send = find.widgetWithText(DcwButton, 'Send');
      expect(tester.widget<DcwButton>(send).onPressed, isNull);

      await tester.enterText(find.byType(EditableText).first, 'Charged twice');
      await tester.pumpAndSettle();
      expect(tester.widget<DcwButton>(send).onPressed, isNull);

      await tester.enterText(find.byType(EditableText).last, 'Two charges.');
      await tester.pumpAndSettle();
      expect(tester.widget<DcwButton>(send).onPressed, isNotNull);
    });

    testWidgets('sends what was typed, with the chosen category', (
      tester,
    ) async {
      await pump(tester);
      await openSheet(tester);

      await tester.tap(find.text('A charge or a refund'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(EditableText).first, 'Charged twice');
      await tester.enterText(find.byType(EditableText).last, 'Two charges.');
      await tester.pumpAndSettle();
      // The sheet is taller than a test screen once the chips and both fields
      // are laid out, and a tap on an off-screen button hits the page behind.
      await tester.ensureVisible(find.widgetWithText(DcwButton, 'Send'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(DcwButton, 'Send'));
      await tester.pumpAndSettle();

      expect(deps.support.opened, [
        ('billing', 'Charged twice', 'Two charges.', null),
      ]);
      expect(find.text('What has happened?'), findsNothing);
    });

    testWidgets('too many open conversations points at the existing ones', (
      tester,
    ) async {
      await pump(tester);
      await openSheet(tester);
      deps.support.nextFailure = const ConflictFailure.illegalTransition();

      await tester.enterText(find.byType(EditableText).first, 'Another');
      await tester.enterText(find.byType(EditableText).last, 'Body');
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.widgetWithText(DcwButton, 'Send'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(DcwButton, 'Send'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Reply on one of those instead'),
        findsOneWidget,
      );
    });
  });
}
