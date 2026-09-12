/// The lifecycle states a booking can occupy.
///
/// These values mirror the `booking_status` Postgres enum exactly. Changing
/// one here without a migration — or the reverse — is a bug.
///
/// Note that reschedule is deliberately **not** a status. Rescheduling keeps
/// the booking's code and price snapshot, moves the slot, releases any
/// assigned washer and returns the booking to [confirmed]. See DECISIONS.md
/// D008.
enum BookingStatus {
  /// Being composed in the funnel. Not yet submitted.
  draft('draft'),

  /// Submitted, awaiting an online payment to be captured.
  pendingPayment('pending_payment'),

  /// Paid, or cash-on-delivery accepted. Awaiting a washer.
  confirmed('confirmed'),

  /// A washer has accepted the job.
  assigned('assigned'),

  /// The washer is travelling to the address.
  washerEnRoute('washer_en_route'),

  /// The washer is at the address, awaiting the start code.
  washerArrived('washer_arrived'),

  /// The wash is underway.
  inProgress('in_progress'),

  /// The wash is finished and verified.
  completed('completed'),

  /// Settled and archived. Nothing further is expected.
  closed('closed'),

  /// The customer cancelled. Refund follows the policy tier.
  cancelledByCustomer('cancelled_by_customer'),

  /// Support or automation cancelled. Always a full refund plus wallet credit.
  cancelledByOps('cancelled_by_ops'),

  /// Nobody was at the address.
  noShowCustomer('no_show_customer'),

  /// The washer never arrived.
  noShowWasher('no_show_washer'),

  /// Payment was attempted and failed. Retryable.
  failedPayment('failed_payment'),

  /// Under dispute. Blocks settlement until resolved.
  disputed('disputed');

  const BookingStatus(this.wireName);

  /// The exact string stored in Postgres.
  final String wireName;

  /// Parses a value coming from the database.
  ///
  /// Throws [ArgumentError] on an unknown value rather than falling back to a
  /// default — a status we do not recognise means the client is older than the
  /// schema, and guessing would silently mis-render a booking.
  static BookingStatus fromWire(String wireName) {
    for (final status in BookingStatus.values) {
      if (status.wireName == wireName) return status;
    }
    throw ArgumentError.value(
      wireName,
      'wireName',
      'Unknown booking status. This client is older than the database schema.',
    );
  }

  /// Whether the booking is finished and can never transition again.
  bool get isTerminal => BookingStateMachine.isTerminal(this);

  /// Whether a washer is currently committed to this booking.
  bool get holdsWasher => const {
    BookingStatus.assigned,
    BookingStatus.washerEnRoute,
    BookingStatus.washerArrived,
    BookingStatus.inProgress,
  }.contains(this);
}

/// Raised when a caller attempts a transition the lifecycle does not permit.
class IllegalBookingTransition implements Exception {
  const IllegalBookingTransition(this.from, this.to);

  final BookingStatus from;
  final BookingStatus to;

  @override
  String toString() =>
      'IllegalBookingTransition: '
      '${from.wireName} -> ${to.wireName} is not a legal transition';
}

/// The single source of truth for how a booking may move between states.
///
/// This mirrors the Postgres transition table enforced by trigger. The client
/// copy exists to fail fast and to keep the UI honest; the database remains
/// the authority, and the two are checked against each other in tests.
abstract final class BookingStateMachine {
  /// Every legal `from -> to` edge. Anything absent is illegal by definition.
  static const Map<BookingStatus, Set<BookingStatus>> legalTransitions = {
    BookingStatus.draft: {
      // Online payment selected.
      BookingStatus.pendingPayment,
      // Cash on completion skips straight past payment.
      BookingStatus.confirmed,
      BookingStatus.cancelledByCustomer,
    },
    BookingStatus.pendingPayment: {
      BookingStatus.confirmed,
      BookingStatus.failedPayment,
      BookingStatus.cancelledByCustomer,
    },
    BookingStatus.failedPayment: {
      // Retry is allowed; the booking is not dead.
      BookingStatus.pendingPayment,
      BookingStatus.cancelledByCustomer,
      BookingStatus.cancelledByOps,
    },
    BookingStatus.confirmed: {
      BookingStatus.assigned,
      BookingStatus.cancelledByCustomer,
      BookingStatus.cancelledByOps,
    },
    BookingStatus.assigned: {
      BookingStatus.washerEnRoute,
      // Reschedule, ops unassign, or a washer releasing the job all return the
      // booking to the pool. See D008.
      BookingStatus.confirmed,
      BookingStatus.cancelledByCustomer,
      BookingStatus.cancelledByOps,
      BookingStatus.noShowWasher,
    },
    BookingStatus.washerEnRoute: {
      BookingStatus.washerArrived,
      // Washer aborts en route; the job goes back out for reassignment.
      BookingStatus.confirmed,
      BookingStatus.cancelledByCustomer,
      BookingStatus.cancelledByOps,
      BookingStatus.noShowWasher,
    },
    BookingStatus.washerArrived: {
      BookingStatus.inProgress,
      BookingStatus.noShowCustomer,
      BookingStatus.cancelledByCustomer,
      BookingStatus.cancelledByOps,
    },
    BookingStatus.inProgress: {
      BookingStatus.completed,
      // A wash cannot be cancelled by the customer once it has started; only
      // ops can halt it, and only a dispute can reopen the outcome.
      BookingStatus.cancelledByOps,
      BookingStatus.disputed,
    },
    BookingStatus.completed: {
      BookingStatus.closed,
      BookingStatus.disputed,
    },
    BookingStatus.disputed: {
      // A dispute resolves into closure; it never reopens the wash itself.
      BookingStatus.closed,
    },
    // Terminal.
    BookingStatus.closed: {},
    BookingStatus.cancelledByCustomer: {},
    BookingStatus.cancelledByOps: {},
    BookingStatus.noShowCustomer: {},
    BookingStatus.noShowWasher: {},
  };

  /// Whether [from] may legally become [to].
  static bool canTransition(BookingStatus from, BookingStatus to) =>
      legalTransitions[from]?.contains(to) ?? false;

  /// Throws [IllegalBookingTransition] unless the move is legal.
  static void assertTransition(BookingStatus from, BookingStatus to) {
    if (!canTransition(from, to)) {
      throw IllegalBookingTransition(from, to);
    }
  }

  /// Whether [status] can never transition again.
  static bool isTerminal(BookingStatus status) =>
      legalTransitions[status]?.isEmpty ?? true;

  /// Every state reachable from [status] in one step.
  static Set<BookingStatus> nextFrom(BookingStatus status) =>
      legalTransitions[status] ?? const {};
}
