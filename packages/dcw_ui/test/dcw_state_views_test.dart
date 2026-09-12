import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_harness.dart';

void main() {
  Widget view({
    required bool isLoading,
    required bool hasError,
    required bool isEmpty,
  }) => DcwAsyncView(
    isLoading: isLoading,
    hasError: hasError,
    isEmpty: isEmpty,
    loading: (_) => const DcwShimmer(width: 100),
    error: (_) => const Text('error'),
    empty: (_) => const Text('empty'),
    loaded: (_) => const Text('loaded'),
  );

  group('DcwAsyncView', () {
    testWidgets('loading wins over everything', (tester) async {
      await tester.pumpWidget(
        harness(
          view(isLoading: true, hasError: true, isEmpty: true),
        ),
      );
      expect(find.byType(DcwShimmer), findsOneWidget);
    });

    testWidgets('an error beats an empty result', (tester) async {
      // A failure to load is not the same as "there is nothing here", and
      // showing the empty state would have the user stop trying.
      await tester.pumpWidget(
        harness(
          view(isLoading: false, hasError: true, isEmpty: true),
        ),
      );
      expect(find.text('error'), findsOneWidget);
    });

    testWidgets('empty renders when loading succeeded with no rows', (
      tester,
    ) async {
      await tester.pumpWidget(
        harness(
          view(isLoading: false, hasError: false, isEmpty: true),
        ),
      );
      expect(find.text('empty'), findsOneWidget);
    });

    testWidgets('loaded renders otherwise', (tester) async {
      await tester.pumpWidget(
        harness(
          view(isLoading: false, hasError: false, isEmpty: false),
        ),
      );
      expect(find.text('loaded'), findsOneWidget);
    });
  });

  group('DcwErrorState', () {
    testWidgets('always offers a retry', (tester) async {
      var retries = 0;
      await tester.pumpWidget(
        harness(
          DcwErrorState(
            title: 'Could not load bookings',
            onRetry: () => retries++,
          ),
        ),
      );
      await tester.tap(find.byType(DcwButton));
      expect(retries, 1);
    });
  });

  group('DcwEmptyState', () {
    testWidgets('renders without an action', (tester) async {
      await tester.pumpWidget(
        harness(const DcwEmptyState(title: 'No bookings yet')),
      );
      expect(find.text('No bookings yet'), findsOneWidget);
      expect(find.byType(DcwButton), findsNothing);
    });

    testWidgets('renders a call to action when given one', (tester) async {
      await tester.pumpWidget(
        harness(
          DcwEmptyState(
            title: 'No bookings yet',
            actionLabel: 'Book a wash',
            onAction: () {},
          ),
        ),
      );
      expect(find.text('Book a wash'), findsOneWidget);
    });
  });
}
