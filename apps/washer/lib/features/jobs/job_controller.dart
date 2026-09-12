import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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

  Future<bool> depart(String bookingId, {LatLng? at}) =>
      _step(bookingId, () => _repo.depart(bookingId, at: at));

  Future<bool> arrive(String bookingId, {LatLng? at}) =>
      _step(bookingId, () => _repo.arrive(bookingId, at: at));

  Future<bool> start(String bookingId, String code) =>
      _step(bookingId, () => _repo.startJob(bookingId, code));

  Future<bool> complete(String bookingId, String code) =>
      _step(bookingId, () => _repo.completeJob(bookingId, code));

  Future<bool> setChecklistItem(
    String bookingId,
    String itemId, {
    required bool isDone,
  }) async {
    final result = await _repo.setChecklistItem(itemId, isDone: isDone);
    return result.fold(
      (_) {
        ref.invalidate(jobChecklistProvider(bookingId));
        return true;
      },
      (failure) {
        state = state.copyWith(failure: failure);
        ref.invalidate(jobChecklistProvider(bookingId));
        return false;
      },
    );
  }

  Future<bool> addPhoto({
    required String bookingId,
    required PhotoPhase phase,
    required PhotoAngle angle,
    required List<int> bytes,
    LatLng? at,
  }) async {
    state = state.copyWith(isSubmitting: true, clearFailure: true);
    final result = await _repo.uploadPhoto(
      bookingId: bookingId,
      phase: phase,
      angle: angle,
      bytes: bytes,
      at: at,
    );
    return result.fold(
      (_) {
        state = state.copyWith(isSubmitting: false);
        ref.invalidate(jobPhotosProvider(bookingId));
        return true;
      },
      (failure) {
        state = state.copyWith(isSubmitting: false, failure: failure);
        return false;
      },
    );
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
