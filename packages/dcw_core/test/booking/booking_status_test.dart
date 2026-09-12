import 'package:dcw_core/dcw_core.dart';
import 'package:test/test.dart';

void main() {
  group('wire names', () {
    test('round-trip through the database representation', () {
      for (final status in BookingStatus.values) {
        expect(BookingStatus.fromWire(status.wireName), status);
      }
    });

    test('are unique', () {
      final names = BookingStatus.values.map((s) => s.wireName).toSet();
      expect(names, hasLength(BookingStatus.values.length));
    });

    test('reject an unknown value rather than guessing', () {
      // A status we do not recognise means this client is older than the
      // schema. Falling back to a default would silently mis-render a booking.
      expect(
        () => BookingStatus.fromWire('teleported'),
        throwsA(isA<ArgumentError>()),
      );
    });
  });

  group('transition table exhaustiveness', () {
    test('every status has an entry', () {
      for (final status in BookingStatus.values) {
        expect(
          BookingStateMachine.legalTransitions.containsKey(status),
          isTrue,
          reason: '${status.wireName} is missing from the transition table',
        );
      }
    });

    test('every legal transition is permitted', () {
      var checked = 0;
      BookingStateMachine.legalTransitions.forEach((from, tos) {
        for (final to in tos) {
          expect(
            BookingStateMachine.canTransition(from, to),
            isTrue,
            reason: '${from.wireName} -> ${to.wireName} should be legal',
          );
          expect(
            () => BookingStateMachine.assertTransition(from, to),
            returnsNormally,
          );
          checked++;
        }
      });
      expect(checked, greaterThan(0));
    });

    test('every transition NOT in the table throws', () {
      var illegalChecked = 0;
      for (final from in BookingStatus.values) {
        for (final to in BookingStatus.values) {
          final legal = BookingStateMachine.legalTransitions[from]!.contains(
            to,
          );
          if (legal) continue;
          expect(
            () => BookingStateMachine.assertTransition(from, to),
            throwsA(isA<IllegalBookingTransition>()),
            reason: '${from.wireName} -> ${to.wireName} must be rejected',
          );
          illegalChecked++;
        }
      }
      // 15 statuses -> 225 ordered pairs, minus the legal edges.
      final legalCount = BookingStateMachine.legalTransitions.values.fold<int>(
        0,
        (acc, tos) => acc + tos.length,
      );
      expect(
        illegalChecked,
        BookingStatus.values.length * BookingStatus.values.length - legalCount,
      );
    });

    test('no status may transition to itself', () {
      for (final status in BookingStatus.values) {
        expect(
          BookingStateMachine.canTransition(status, status),
          isFalse,
          reason: '${status.wireName} must not self-transition',
        );
      }
    });
  });

  group('terminal states', () {
    test('are exactly the settled and abandoned outcomes', () {
      final terminal = BookingStatus.values.where((s) => s.isTerminal).toSet();
      expect(terminal, {
        BookingStatus.closed,
        BookingStatus.cancelledByCustomer,
        BookingStatus.cancelledByOps,
        BookingStatus.noShowCustomer,
        BookingStatus.noShowWasher,
      });
    });

    test('have no outgoing transitions', () {
      for (final status in BookingStatus.values.where((s) => s.isTerminal)) {
        expect(BookingStateMachine.nextFrom(status), isEmpty);
      }
    });
  });

  group('reachability', () {
    /// Breadth-first walk of the lifecycle graph from [start].
    Set<BookingStatus> reachableFrom(BookingStatus start) {
      final seen = <BookingStatus>{start};
      final queue = <BookingStatus>[start];
      while (queue.isNotEmpty) {
        for (final next in BookingStateMachine.nextFrom(queue.removeAt(0))) {
          if (seen.add(next)) queue.add(next);
        }
      }
      return seen;
    }

    test('every status is reachable from draft', () {
      // Guards against adding a status that no flow can ever produce.
      expect(
        reachableFrom(BookingStatus.draft),
        containsAll(BookingStatus.values),
      );
    });

    test('no booking can get stuck: every state reaches a terminal one', () {
      // The property that matters operationally — a booking must never be
      // strandable in a state with no way out.
      for (final status in BookingStatus.values) {
        final reachable = reachableFrom(status);
        expect(
          reachable.any((s) => s.isTerminal),
          isTrue,
          reason: '${status.wireName} cannot reach any terminal state',
        );
      }
    });
  });

  group('holdsWasher', () {
    test('is true exactly while a washer is committed', () {
      final holding = BookingStatus.values.where((s) => s.holdsWasher).toSet();
      expect(holding, {
        BookingStatus.assigned,
        BookingStatus.washerEnRoute,
        BookingStatus.washerArrived,
        BookingStatus.inProgress,
      });
    });

    test('every washer-holding state can release back to confirmed or end', () {
      // A washer must never be able to strand a job. Either the booking can
      // return to the pool, or it reaches a definite outcome.
      for (final status in BookingStatus.values.where((s) => s.holdsWasher)) {
        final next = BookingStateMachine.nextFrom(status);
        expect(
          next.contains(BookingStatus.confirmed) ||
              next.any((s) => s.isTerminal) ||
              next.contains(BookingStatus.completed),
          isTrue,
          reason: '${status.wireName} gives no way to release the washer',
        );
      }
    });
  });

  group('specific rules the business depends on', () {
    test('a customer cannot cancel once the wash has started', () {
      expect(
        BookingStateMachine.canTransition(
          BookingStatus.inProgress,
          BookingStatus.cancelledByCustomer,
        ),
        isFalse,
      );
      // Only ops can halt an in-progress wash.
      expect(
        BookingStateMachine.canTransition(
          BookingStatus.inProgress,
          BookingStatus.cancelledByOps,
        ),
        isTrue,
      );
    });

    test('a failed payment is retryable, not fatal', () {
      expect(
        BookingStateMachine.canTransition(
          BookingStatus.failedPayment,
          BookingStatus.pendingPayment,
        ),
        isTrue,
      );
    });

    test('cash on completion skips the payment state entirely', () {
      expect(
        BookingStateMachine.canTransition(
          BookingStatus.draft,
          BookingStatus.confirmed,
        ),
        isTrue,
      );
    });

    test('reschedule returns an assigned booking to the pool (D008)', () {
      expect(
        BookingStateMachine.canTransition(
          BookingStatus.assigned,
          BookingStatus.confirmed,
        ),
        isTrue,
      );
    });

    test('a dispute resolves to closed and never reopens the wash', () {
      expect(BookingStateMachine.nextFrom(BookingStatus.disputed), {
        BookingStatus.closed,
      });
    });

    test('a completed booking can still be disputed', () {
      expect(
        BookingStateMachine.canTransition(
          BookingStatus.completed,
          BookingStatus.disputed,
        ),
        isTrue,
      );
    });
  });
}
