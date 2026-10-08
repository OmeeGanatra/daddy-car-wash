import 'dart:async';

import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/src/converters/json_converters.dart';
import 'package:dcw_data/src/location/location_source.dart';
import 'package:dcw_data/src/models/address.dart';
import 'package:dcw_data/src/models/booking.dart';
import 'package:dcw_data/src/models/catalog.dart';
import 'package:dcw_data/src/models/earnings.dart';
import 'package:dcw_data/src/models/profile.dart';
import 'package:dcw_data/src/models/quote.dart';
import 'package:dcw_data/src/models/vehicle.dart';
import 'package:dcw_data/src/models/washer_job.dart';
import 'package:dcw_data/src/repositories/address_repository.dart';
import 'package:dcw_data/src/repositories/booking_repository.dart';
import 'package:dcw_data/src/repositories/payment_repository.dart';
import 'package:dcw_data/src/repositories/profile_repository.dart';
import 'package:dcw_data/src/repositories/vehicle_repository.dart';
import 'package:dcw_data/src/repositories/washer_job_repository.dart';

/// In-memory repositories for widget tests and for running the apps without a
/// backend.
///
/// Shipped in `lib/` rather than hidden in `test/` on purpose: both apps'
/// tests need them, and a package cannot import another package's test folder.
class FakeProfileRepository implements ProfileRepository {
  FakeProfileRepository({
    Profile? initial,
    this.subject = 'fake_uid',
    this.phone = '+919876543210',
  }) : _profile = initial;

  Profile? _profile;

  /// What the server would read from the caller's token on [create]. The
  /// real one never takes these from the app.
  final String subject;
  final String phone;

  /// Fails the next call to any method. Per-method hooks below are more
  /// precise: a single shared hook gets consumed by whichever call happens
  /// first, which in practice is the provider's own fetch rather than the one
  /// the test meant to fail.
  DcwFailure? nextFailure;
  DcwFailure? nextFetchFailure;
  DcwFailure? nextCreateFailure;
  DcwFailure? nextUpdateFailure;

  DcwFailure? _take(DcwFailure? specific, void Function() clearSpecific) {
    if (specific != null) {
      clearSpecific();
      return specific;
    }
    final failure = nextFailure;
    nextFailure = null;
    return failure;
  }

  @override
  Future<Result<Profile?>> fetchMine() async {
    final failure = _take(nextFetchFailure, () => nextFetchFailure = null);
    if (failure != null) return Result.err(failure);
    return Result.ok(_profile);
  }

  @override
  Future<Result<Profile>> create({
    required String fullName,
    required UserRole role,
    String? email,
  }) async {
    final failure = _take(nextCreateFailure, () => nextCreateFailure = null);
    if (failure != null) return Result.err(failure);
    // Like the server: an existing profile is handed back unchanged.
    return Result.ok(
      _profile ??= Profile(
        id: 'fake-profile-id',
        firebaseUid: subject,
        phone: phone,
        role: role,
        fullName: fullName,
        email: email,
      ),
    );
  }

  @override
  Future<Result<Profile>> updateMine({
    String? fullName,
    String? email,
    String? avatarUrl,
    String? locale,
  }) async {
    final failure = _take(nextUpdateFailure, () => nextUpdateFailure = null);
    if (failure != null) return Result.err(failure);
    if (_profile == null) {
      return const Result.err(NotFoundFailure('profile'));
    }
    _profile = _profile!.copyWith(
      fullName: fullName ?? _profile!.fullName,
      email: email ?? _profile!.email,
      avatarUrl: avatarUrl ?? _profile!.avatarUrl,
      locale: locale ?? _profile!.locale,
    );
    return Result.ok(_profile!);
  }

  /// Set to make the next [deleteMine] fail, as the server does while a wash
  /// is under way.
  DcwFailure? nextDeleteFailure;

  @override
  Future<Result<void>> deleteMine() async {
    final failure = _take(nextDeleteFailure, () => nextDeleteFailure = null);
    if (failure != null) return Result.err(failure);
    _profile = null;
    return const Result.ok(null);
  }
}

class FakeAddressRepository implements AddressRepository {
  FakeAddressRepository({List<Address>? initial}) : _addresses = [...?initial];

  final List<Address> _addresses;

  /// Fails exactly one call.
  DcwFailure? nextFailure;

  /// Fails every call until cleared. See [FakeVehicleRepository].
  DcwFailure? persistentFailure;

  /// The zone returned by [zoneFor]. Null means "we do not operate there",
  /// which is the case the funnel must handle.
  ServiceableZone? zone = const ServiceableZone(
    id: 'fake-zone',
    name: 'Bandra',
    travelFee: Paise(4900),
    surgeMultiplierBps: 10000,
  );

  DcwFailure? _takeFailure() {
    if (persistentFailure != null) return persistentFailure;
    final failure = nextFailure;
    nextFailure = null;
    return failure;
  }

  @override
  Future<Result<List<Address>>> list() async {
    final failure = _takeFailure();
    if (failure != null) return Result.err(failure);
    return Result.ok(List.unmodifiable(_addresses));
  }

  @override
  Future<Result<Address>> create(Address address) async {
    final failure = _takeFailure();
    if (failure != null) return Result.err(failure);
    _addresses.add(address);
    return Result.ok(address);
  }

  @override
  Future<Result<Address>> update(Address address) async {
    final failure = _takeFailure();
    if (failure != null) return Result.err(failure);
    final index = _addresses.indexWhere((a) => a.id == address.id);
    if (index == -1) return const Result.err(NotFoundFailure('address'));
    _addresses[index] = address;
    return Result.ok(address);
  }

  @override
  Future<Result<void>> softDelete(String id) async {
    final failure = _takeFailure();
    if (failure != null) return Result.err(failure);
    _addresses.removeWhere((a) => a.id == id);
    return const Result.ok(null);
  }

  @override
  Future<Result<void>> makeDefault(String id) async {
    for (var i = 0; i < _addresses.length; i++) {
      _addresses[i] = _addresses[i].copyWith(isDefault: _addresses[i].id == id);
    }
    return const Result.ok(null);
  }

  @override
  Future<Result<ServiceableZone?>> zoneFor(LatLng point) async {
    final failure = _takeFailure();
    if (failure != null) return Result.err(failure);
    return Result.ok(zone);
  }
}

class FakeVehicleRepository implements VehicleRepository {
  FakeVehicleRepository({List<Vehicle>? initial}) : _vehicles = [...?initial];

  final List<Vehicle> _vehicles;

  /// Fails exactly one call. For testing a single failed action.
  DcwFailure? nextFailure;

  /// Fails every call until cleared. For testing an error *state*, which a
  /// one-shot failure cannot hold: any refetch — a session arriving, a
  /// provider invalidating — would consume it and the screen would recover
  /// before the assertion runs.
  DcwFailure? persistentFailure;

  DcwFailure? _takeFailure() {
    if (persistentFailure != null) return persistentFailure;
    final failure = nextFailure;
    nextFailure = null;
    return failure;
  }

  @override
  Future<Result<List<Vehicle>>> list() async {
    final failure = _takeFailure();
    if (failure != null) return Result.err(failure);
    return Result.ok(List.unmodifiable(_vehicles));
  }

  @override
  Future<Result<Vehicle>> create(Vehicle vehicle) async {
    final failure = _takeFailure();
    if (failure != null) return Result.err(failure);
    _vehicles.add(vehicle);
    return Result.ok(vehicle);
  }

  @override
  Future<Result<Vehicle>> update(Vehicle vehicle) async {
    final failure = _takeFailure();
    if (failure != null) return Result.err(failure);
    final index = _vehicles.indexWhere((v) => v.id == vehicle.id);
    if (index == -1) return const Result.err(NotFoundFailure('vehicle'));
    _vehicles[index] = vehicle;
    return Result.ok(vehicle);
  }

  @override
  Future<Result<void>> softDelete(String id) async {
    final failure = _takeFailure();
    if (failure != null) return Result.err(failure);
    _vehicles.removeWhere((v) => v.id == id);
    return const Result.ok(null);
  }

  @override
  Future<Result<void>> makeDefault(String id) async {
    for (var i = 0; i < _vehicles.length; i++) {
      _vehicles[i] = _vehicles[i].copyWith(isDefault: _vehicles[i].id == id);
    }
    return const Result.ok(null);
  }
}

/// In-memory booking repository for tests and for running without a backend.
class FakeBookingRepository implements BookingRepository {
  FakeBookingRepository({
    List<ServiceOffering>? services,
    List<AddonOffering>? addons,
    List<BookingSlot>? slots,
    List<Booking>? bookings,
  }) : _services = [...?services],
       _addons = [...?addons],
       _slots = [...?slots],
       _bookings = [...?bookings];

  final List<ServiceOffering> _services;
  final List<AddonOffering> _addons;
  final List<BookingSlot> _slots;
  final List<Booking> _bookings;

  DcwFailure? nextFailure;
  DcwFailure? persistentFailure;

  /// Delays every response. Set it to observe a loading state, which an
  /// instantly-resolving fake makes unobservable.
  Duration responseDelay = Duration.zero;

  /// The quote this fake returns. Set per test to exercise a breakdown.
  Quote? quoteResult;

  /// What cancelling returns.
  CancellationQuote cancellationResult = const CancellationQuote(
    refund: Paise(123600),
    fee: Paise.zero,
    walletCredit: Paise.zero,
    reason: CancellationReason.freeWindow,
    refundBps: 10000,
  );

  /// Bookings created through this fake.
  final List<CreatedBooking> created = [];

  /// How many times a single booking has been fetched.
  ///
  /// The only way to observe an invalidation from outside: a provider that has
  /// been invalidated looks exactly like one that has not until something
  /// re-reads it.
  int reads = 0;

  DcwFailure? _take() {
    if (persistentFailure != null) return persistentFailure;
    final failure = nextFailure;
    nextFailure = null;
    return failure;
  }

  Future<void> _settleBooking() async {
    if (responseDelay > Duration.zero) {
      await Future<void>.delayed(responseDelay);
    }
  }

  @override
  Future<Result<List<ServiceOffering>>> servicesFor(VehicleClass c) async {
    final failure = _take();
    return failure != null ? Result.err(failure) : Result.ok(_services);
  }

  @override
  Future<Result<List<AddonOffering>>> addonsFor(
    String serviceId,
    VehicleClass vehicleClass,
  ) async {
    final failure = _take();
    return failure != null ? Result.err(failure) : Result.ok(_addons);
  }

  @override
  Future<Result<List<BookingSlot>>> slotsFor(
    String zoneId, {
    int days = 7,
  }) async {
    final failure = _take();
    return failure != null ? Result.err(failure) : Result.ok(_slots);
  }

  /// Adds a booking this fake will return. Tests seed rather than construct
  /// the fake with a list so they can add one after an initial failure.
  void seed(Booking booking) => _bookings.add(booking);

  /// Adds a bookable slot this fake will offer.
  void seedSlot(BookingSlot slot) => _slots.add(slot);

  @override
  Future<Result<List<Booking>>> listMine() async {
    final failure = _take();
    return failure != null ? Result.err(failure) : Result.ok(_bookings);
  }

  @override
  Future<Result<Booking>> byId(String id) async {
    reads += 1;
    final failure = _take();
    if (failure != null) return Result.err(failure);
    final match = _bookings.where((b) => b.id == id);
    return match.isEmpty
        ? const Result.err(NotFoundFailure('booking'))
        : Result.ok(match.first);
  }

  @override
  Future<Result<Quote>> quote({
    required String serviceId,
    required String vehicleId,
    required String addressId,
    required List<String> addonIds,
    required DateTime scheduledStart,
    String? couponCode,
  }) async {
    final failure = _take();
    if (failure != null) return Result.err(failure);
    final quote = quoteResult;
    return quote == null
        ? const Result.err(NotFoundFailure('quote'))
        : Result.ok(quote);
  }

  @override
  Future<Result<CancellationQuote>> quoteCancellation(String bookingId) async {
    if (responseDelay > Duration.zero) {
      await Future<void>.delayed(responseDelay);
    }
    final failure = _take();
    return failure != null
        ? Result.err(failure)
        : Result.ok(cancellationResult);
  }

  @override
  Future<Result<CancellationQuote>> cancel(
    String bookingId, {
    String? reason,
  }) async {
    final failure = _take();
    return failure != null
        ? Result.err(failure)
        : Result.ok(cancellationResult);
  }

  final List<Invoice> _invoices = [];

  /// Adds an invoice this fake will return.
  void seedInvoice(Invoice invoice) => _invoices.add(invoice);

  @override
  Future<Result<List<Invoice>>> invoices(String bookingId) async {
    await _settleBooking();
    final failure = _take();
    if (failure != null) return Result.err(failure);
    return Result.ok(
      _invoices.where((i) => i.bookingId == bookingId).toList(),
    );
  }

  /// Reschedules requested through this fake, as (bookingId, slotId).
  final List<(String, String)> rescheduled = [];

  /// Ratings left, as (bookingId, stars, comment).
  final List<(String, int, String?)> ratings = [];

  @override
  Future<Result<void>> reschedule(String bookingId, String slotId) async {
    await _settleBooking();
    final failure = _take();
    if (failure != null) return Result.err(failure);
    rescheduled.add((bookingId, slotId));
    final index = _bookings.indexWhere((b) => b.id == bookingId);
    if (index >= 0) {
      final slot = _slots.where((s) => s.id == slotId).firstOrNull;
      if (slot != null) {
        // The instant the slot represents, not the naive time — the same
        // reconstruction the funnel does.
        final start = Ist.instantOf(slot.startsAtIst);
        _bookings[index] = _bookings[index].copyWith(
          scheduledStart: start,
          scheduledEnd: start.add(const Duration(hours: 1)),
          status: BookingStatus.confirmed,
        );
      }
    }
    return const Result.ok(null);
  }

  @override
  Future<Result<String>> verificationCode(
    String bookingId,
    BookingCodePhase phase,
  ) async {
    await _settleBooking();
    final failure = _take();
    if (failure != null) return Result.err(failure);
    // A different code each call, as the server does. A fake that returned a
    // constant would let a screen refetch on every rebuild and still look
    // right in a test, which is the bug the caching exists to prevent.
    codesIssued.add((bookingId, phase));
    final n = codesIssued.length;
    return Result.ok((100000 + n * 7919 % 900000).toString());
  }

  /// Every code this fake has handed out, oldest first.
  final List<(String, BookingCodePhase)> codesIssued = [];

  @override
  Future<Result<void>> rate(
    String bookingId,
    int stars, {
    String? comment,
  }) async {
    await _settleBooking();
    final failure = _take();
    if (failure != null) return Result.err(failure);
    // Refused a second time, exactly as the server does — a test that could
    // rate twice here would pass against a fake and fail against Postgres.
    if (ratings.any((r) => r.$1 == bookingId)) {
      return const Result.err(ConflictFailure.illegalTransition());
    }
    ratings.add((bookingId, stars, comment));
    final index = _bookings.indexWhere((b) => b.id == bookingId);
    if (index >= 0) _bookings[index] = _bookings[index].copyWith(rating: stars);
    return const Result.ok(null);
  }

  @override
  Future<Result<CreatedBooking>> create({
    required String serviceId,
    required String vehicleId,
    required String addressId,
    required List<String> addonIds,
    required String slotId,
    required PaymentMode paymentMode,
    String? couponCode,
    String? customerNotes,
  }) async {
    final failure = _take();
    if (failure != null) return Result.err(failure);
    final booking = CreatedBooking(
      bookingId: 'fake-booking-${created.length}',
      bookingCode: 'DCW-FAKE${created.length}',
      status: paymentMode == PaymentMode.online
          ? BookingStatus.pendingPayment
          : BookingStatus.confirmed,
      quote: quoteResult!,
    );
    created.add(booking);
    return Result.ok(booking);
  }
}

/// An in-memory washer job board.
///
/// Models the server's preconditions rather than accepting every call, so a
/// widget test that skips a step fails the same way the real app would.
class FakeWasherJobRepository implements WasherJobRepository {
  FakeWasherJobRepository({
    List<JobOffer>? offers,
    List<WasherJob>? jobs,
    List<ChecklistEntry>? checklist,
  }) : _offers = [...?offers],
       _jobs = [...?jobs],
       _checklist = [...?checklist];

  final List<JobOffer> _offers;
  final List<WasherJob> _jobs;
  final List<ChecklistEntry> _checklist;
  final List<JobPhoto> _photos = [];

  DcwFailure? nextFailure;
  DcwFailure? persistentFailure;
  Duration responseDelay = Duration.zero;

  /// Offers the washer accepted, in order.
  final List<String> accepted = [];

  /// Offers the washer declined, in order.
  final List<String> declined = [];

  /// Codes submitted to start and complete, for asserting what was sent.
  final List<String> submittedCodes = [];

  /// The code the fake treats as correct.
  String correctCode = '123456';

  int minPhotosPerPhase = 4;

  void seedOffer(JobOffer offer) => _offers.add(offer);
  void seedJob(WasherJob job) => _jobs.add(job);
  void seedChecklist(ChecklistEntry entry) => _checklist.add(entry);

  DcwFailure? _take() {
    if (persistentFailure != null) return persistentFailure;
    final failure = nextFailure;
    nextFailure = null;
    return failure;
  }

  Future<void> _settle() async {
    if (responseDelay > Duration.zero) {
      await Future<void>.delayed(responseDelay);
    }
  }

  void _replace(String bookingId, BookingStatus status) {
    final index = _jobs.indexWhere((j) => j.bookingId == bookingId);
    if (index >= 0) _jobs[index] = _jobs[index].copyWith(status: status);
  }

  WasherJob? _job(String bookingId) =>
      _jobs.where((j) => j.bookingId == bookingId).firstOrNull;

  @override
  Future<Result<List<JobOffer>>> openOffers() async {
    await _settle();
    final failure = _take();
    if (failure != null) return Result.err(failure);
    final now = DateTime.now().toUtc();
    return Result.ok(_offers.where((o) => !o.hasExpired(now: now)).toList());
  }

  @override
  Future<Result<void>> acceptOffer(String offerId) async {
    await _settle();
    final failure = _take();
    if (failure != null) return Result.err(failure);
    final offer = _offers.where((o) => o.id == offerId).firstOrNull;
    if (offer == null || offer.hasExpired()) {
      return const Result.err(NotFoundFailure('offer'));
    }
    accepted.add(offerId);
    _offers.removeWhere((o) => o.id == offerId);
    _jobs.add(offer.job.copyWith(status: BookingStatus.assigned));
    return const Result.ok(null);
  }

  @override
  Future<Result<void>> declineOffer(String offerId) async {
    await _settle();
    final failure = _take();
    if (failure != null) return Result.err(failure);
    declined.add(offerId);
    _offers.removeWhere((o) => o.id == offerId);
    return const Result.ok(null);
  }

  @override
  Future<Result<List<WasherJob>>> myJobs() async {
    await _settle();
    final failure = _take();
    return failure != null ? Result.err(failure) : Result.ok([..._jobs]);
  }

  @override
  Future<Result<WasherJob>> jobById(String bookingId) async {
    await _settle();
    final failure = _take();
    if (failure != null) return Result.err(failure);
    final job = _job(bookingId);
    return job == null
        ? const Result.err(NotFoundFailure('job'))
        : Result.ok(job);
  }

  @override
  Future<Result<void>> depart(String bookingId, {LatLng? at}) async {
    await _settle();
    final failure = _take();
    if (failure != null) return Result.err(failure);
    if (_job(bookingId)?.status != BookingStatus.assigned) {
      return const Result.err(
        ConflictFailure.illegalTransition(),
      );
    }
    _replace(bookingId, BookingStatus.washerEnRoute);
    return const Result.ok(null);
  }

  @override
  Future<Result<void>> arrive(String bookingId, {LatLng? at}) async {
    await _settle();
    final failure = _take();
    if (failure != null) return Result.err(failure);
    if (_job(bookingId)?.status != BookingStatus.washerEnRoute) {
      return const Result.err(
        ConflictFailure.illegalTransition(),
      );
    }
    _replace(bookingId, BookingStatus.washerArrived);
    return const Result.ok(null);
  }

  @override
  Future<Result<void>> startJob(String bookingId, String code) async {
    await _settle();
    submittedCodes.add(code);
    final failure = _take();
    if (failure != null) return Result.err(failure);
    if (_job(bookingId)?.status != BookingStatus.washerArrived) {
      return const Result.err(
        ConflictFailure.illegalTransition(),
      );
    }
    final before = _photos
        .where((p) => p.bookingId == bookingId && p.phase == PhotoPhase.before)
        .length;
    // The server raises a CHECK here, which maps to illegalTransition — the
    // same answer the real repository gives. The UI is expected to keep the
    // button disabled until the photos exist; reaching this means the client
    // was stale.
    if (before < minPhotosPerPhase) {
      return const Result.err(ConflictFailure.illegalTransition());
    }
    if (code != correctCode) {
      return const Result.err(
        ValidationFailure(field: 'code', messageKey: 'errorWrongJobCode'),
      );
    }
    _replace(bookingId, BookingStatus.inProgress);
    return const Result.ok(null);
  }

  @override
  Future<Result<void>> completeJob(String bookingId, String code) async {
    await _settle();
    submittedCodes.add(code);
    final failure = _take();
    if (failure != null) return Result.err(failure);
    if (_job(bookingId)?.status != BookingStatus.inProgress) {
      return const Result.err(
        ConflictFailure.illegalTransition(),
      );
    }
    final pending = _checklist
        .where((c) => c.bookingId == bookingId && c.isMandatory && !c.isDone)
        .length;
    if (pending > 0) {
      return const Result.err(ConflictFailure.illegalTransition());
    }
    final after = _photos
        .where((p) => p.bookingId == bookingId && p.phase == PhotoPhase.after)
        .length;
    if (after < minPhotosPerPhase) {
      return const Result.err(ConflictFailure.illegalTransition());
    }
    if (code != correctCode) {
      return const Result.err(
        ValidationFailure(field: 'code', messageKey: 'errorWrongJobCode'),
      );
    }
    _replace(bookingId, BookingStatus.completed);
    return const Result.ok(null);
  }

  @override
  Future<Result<List<ChecklistEntry>>> checklist(String bookingId) async {
    await _settle();
    final failure = _take();
    if (failure != null) return Result.err(failure);
    return Result.ok(
      _checklist.where((c) => c.bookingId == bookingId).toList(),
    );
  }

  @override
  Future<Result<void>> setChecklistItem(
    String itemId, {
    required bool isDone,
  }) async {
    await _settle();
    final failure = _take();
    if (failure != null) return Result.err(failure);
    final index = _checklist.indexWhere((c) => c.id == itemId);
    if (index < 0) return const Result.err(NotFoundFailure('checklist item'));
    _checklist[index] = _checklist[index].copyWith(isDone: isDone);
    return const Result.ok(null);
  }

  /// Bookings a call was requested for.
  final List<String> calls = [];

  @override
  Future<Result<void>> callCustomer(String bookingId) async {
    await _settle();
    final failure = _take();
    if (failure != null) return Result.err(failure);
    calls.add(bookingId);
    return const Result.ok(null);
  }

  @override
  Future<Result<List<JobPhoto>>> photos(String bookingId) async {
    await _settle();
    final failure = _take();
    if (failure != null) return Result.err(failure);
    return Result.ok(_photos.where((p) => p.bookingId == bookingId).toList());
  }

  @override
  Future<Result<JobPhoto>> uploadPhoto({
    required String bookingId,
    required PhotoPhase phase,
    required PhotoAngle angle,
    required List<int> bytes,
    LatLng? at,
  }) async {
    await _settle();
    final failure = _take();
    if (failure != null) return Result.err(failure);
    final photo = JobPhoto(
      id: 'photo_${_photos.length + 1}',
      bookingId: bookingId,
      phase: phase,
      angle: angle,
      storagePath:
          'bookings/$bookingId/${phase.wireName}/${angle.wireName}.jpg',
    );
    _photos.add(photo);
    return Result.ok(photo);
  }
}

/// An in-memory payment provider.
///
/// Models the one thing that makes this flow awkward: confirming a payment
/// does not necessarily confirm the booking. The webhook may not have landed
/// yet, and a screen that assumes otherwise shows a customer a confirmed wash
/// that the server still calls unpaid.
class FakePaymentRepository implements PaymentRepository {
  /// Orders handed out, newest last.
  final List<PaymentOrder> orders = [];

  /// Checkouts reported back, newest last.
  final List<CheckoutOutcome> confirmed = [];

  DcwFailure? startFailure;
  DcwFailure? confirmFailure;

  /// What the server says the booking is after confirming.
  ///
  /// Defaults to confirmed, which is the common case; set it to
  /// [BookingStatus.pendingPayment] to exercise a webhook that has not
  /// arrived.
  BookingStatus statusAfterConfirm = BookingStatus.confirmed;

  @override
  Future<Result<PaymentOrder>> startPayment(String bookingId) async {
    if (startFailure != null) return Result.err(startFailure!);
    final order = PaymentOrder(
      orderId: 'order_${orders.length + 1}',
      amount: const Paise(123600),
      currency: 'INR',
      keyId: 'rzp_test_fake',
      bookingCode: 'DCW-FAKE-0001',
    );
    orders.add(order);
    return Result.ok(order);
  }

  @override
  Future<Result<BookingStatus>> confirmPayment({
    required String bookingId,
    required PaymentOrder order,
    required CheckoutOutcome outcome,
  }) async {
    if (confirmFailure != null) return Result.err(confirmFailure!);
    confirmed.add(outcome);
    return Result.ok(statusAfterConfirm);
  }
}

/// A GPS that emits exactly what a test tells it to.
class FakeLocationSource implements LocationSource {
  /// What [current] answers. Null stands for a refusal or a timeout.
  LatLng? here;

  final _fixes = StreamController<LocationFix>.broadcast();

  bool granted = true;
  bool wasAsked = false;
  int watchCount = 0;

  @override
  Future<bool> hasPermission() async => granted;

  @override
  Future<bool> requestPermission() async {
    wasAsked = true;
    return granted;
  }

  @override
  Future<LatLng?> current() async => granted ? here : null;

  /// Whether a subscriber is currently listening.
  ///
  /// The GPS stopping is not observable from watchCount — that only says it
  /// started. This is what proves it was let go of.
  bool get isStreaming => _listeners > 0;
  int _listeners = 0;

  @override
  Stream<LocationFix> watch({int minimumDistanceMetres = 30}) {
    watchCount++;
    return _fixes.stream
        .transform(
          StreamTransformer<LocationFix, LocationFix>.fromHandlers(
            handleData: (fix, sink) => sink.add(fix),
          ),
        )
        .asBroadcastStream(
          onListen: (_) => _listeners++,
          onCancel: (_) => _listeners--,
        );
  }

  void emit(double latitude, double longitude) => _fixes.add(
    LocationFix(
      at: LatLng(latitude: latitude, longitude: longitude),
    ),
  );

  Future<void> dispose() => _fixes.close();
}
