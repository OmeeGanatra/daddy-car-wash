import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:washer/features/outbox/outbox_controller.dart';

/// What the job screens are currently doing.
class JobControllerState {
  const JobControllerState({
    this.busyOfferId,
    this.isSubmitting = false,
    this.failure,
  });

  /// The offer whose accept or decline is in flight, so only that card shows
  /// a spinner rather than every card on the board.
  final String? busyOfferId;

  /// A step change or photo upload is in flight.
  final bool isSubmitting;

  final DcwFailure? failure;

  JobControllerState copyWith({
    String? busyOfferId,
    bool? isSubmitting,
    DcwFailure? failure,
    bool clearBusy = false,
    bool clearFailure = false,
  }) => JobControllerState(
    busyOfferId: clearBusy ? null : (busyOfferId ?? this.busyOfferId),
    isSubmitting: isSubmitting ?? this.isSubmitting,
    failure: clearFailure ? null : (failure ?? this.failure),
  );
}

/// Every mutation the washer can make to a job.
///
/// Lives in one place because each one has the same shape: mark busy, call the
/// server, invalidate what the server just changed, surface the failure. Doing
/// that per screen is how a refresh gets forgotten and a washer stares at a
/// button that already worked.
class JobController extends Notifier<JobControllerState> {
  @override
  JobControllerState build() => const JobControllerState();

  WasherJobRepository get _repo => ref.read(washerJobRepositoryProvider);

  Future<bool> accept(String offerId) async {
    state = state.copyWith(busyOfferId: offerId, clearFailure: true);
    final result = await _repo.acceptOffer(offerId);
    return _finishOffer(result);
  }

  Future<bool> decline(String offerId) async {
    state = state.copyWith(busyOfferId: offerId, clearFailure: true);
    final result = await _repo.declineOffer(offerId);
    return _finishOffer(result);
  }

  bool _finishOffer(Result<void> result) => result.fold(
    (_) {
      state = state.copyWith(clearBusy: true);
      ref
        ..invalidate(openOffersProvider)
        ..invalidate(myJobsProvider);
      return true;
    },
    (failure) {
      state = state.copyWith(clearBusy: true, failure: failure);
      // Refreshed even on failure: the usual reason an accept fails is that
      // the offer is gone, and leaving it on screen invites a second tap.
      ref.invalidate(openOffersProvider);
      return false;
    },
  );

  /// Movement, checklist ticks and photographs go through the outbox.
  ///
  /// A washer in a basement car park should be able to do the job; these are
  /// the actions whose failure they do not need to be standing there for.
  /// Starting and finishing a wash deliberately do not queue: both hinge on a
  /// code the customer reads aloud, and a queued code that turns out to be
  /// wrong fails when the washer has already driven away.
  Future<void> depart(String bookingId, {LatLng? at}) => _queue(
    kind: OutboxKind.depart,
    bookingId: bookingId,
    payload: const {},
  );

  Future<void> arrive(String bookingId, {LatLng? at}) => _queue(
    kind: OutboxKind.arrive,
    bookingId: bookingId,
    payload: const {},
  );

  /// Asks the platform to ring both parties.
  ///
  /// Returns whether a call is coming, never a number — the app has no
  /// customer phone number to show, which is the point.
  Future<bool> callCustomer(String bookingId) async {
    state = state.copyWith(isSubmitting: true, clearFailure: true);
    final result = await _repo.callCustomer(bookingId);
    return result.fold(
      (_) {
        state = state.copyWith(isSubmitting: false);
        return true;
      },
      (failure) {
        state = state.copyWith(isSubmitting: false, failure: failure);
        return false;
      },
    );
  }

  Future<bool> start(String bookingId, String code) =>
      _step(bookingId, () => _repo.startJob(bookingId, code));

  Future<bool> complete(String bookingId, String code) =>
      _step(bookingId, () => _repo.completeJob(bookingId, code));

  Future<void> setChecklistItem(
    String bookingId,
    String itemId, {
    required bool isDone,
  }) => _queue(
    kind: OutboxKind.checklistTick,
    bookingId: bookingId,
    payload: {'item_id': itemId, 'is_done': isDone},
  );

  Future<void> addPhoto({
    required String bookingId,
    required PhotoPhase phase,
    required PhotoAngle angle,
    required List<int> bytes,
    LatLng? at,
  }) => _queue(
    kind: OutboxKind.photo,
    bookingId: bookingId,
    payload: {'phase': phase.wireName, 'angle': angle.wireName},
    bytes: bytes,
  );

  Future<void> _queue({
    required OutboxKind kind,
    required String bookingId,
    required Map<String, dynamic> payload,
    List<int>? bytes,
  }) async {
    state = state.copyWith(isSubmitting: true, clearFailure: true);
    await ref
        .read(outboxProvider.notifier)
        .enqueue(
          kind: kind,
          bookingId: bookingId,
          payload: payload,
          bytes: bytes,
        );
    state = state.copyWith(isSubmitting: false);
  }

  Future<bool> _step(
    String bookingId,
    Future<Result<void>> Function() call,
  ) async {
    state = state.copyWith(isSubmitting: true, clearFailure: true);
    final result = await call();
    return result.fold(
      (_) {
        state = state.copyWith(isSubmitting: false);
        ref
          ..invalidate(washerJobProvider(bookingId))
          ..invalidate(myJobsProvider);
        return true;
      },
      (failure) {
        state = state.copyWith(isSubmitting: false, failure: failure);
        // The server is the authority on which step the job is on, so a
        // refused step refetches rather than assuming the local view was
        // right. A washer whose colleague finished the job on another phone
        // needs to see that, not an error.
        ref.invalidate(washerJobProvider(bookingId));
        return false;
      },
    );
  }
}

final NotifierProvider<JobController, JobControllerState>
jobControllerProvider = NotifierProvider<JobController, JobControllerState>(
  JobController.new,
);
