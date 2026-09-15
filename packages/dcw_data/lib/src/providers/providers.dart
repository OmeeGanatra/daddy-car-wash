import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/src/auth/auth_service.dart';
import 'package:dcw_data/src/models/address.dart';
import 'package:dcw_data/src/models/booking.dart';
import 'package:dcw_data/src/models/catalog.dart';
import 'package:dcw_data/src/models/earnings.dart';
import 'package:dcw_data/src/models/profile.dart';
import 'package:dcw_data/src/models/vehicle.dart';
import 'package:dcw_data/src/models/washer_job.dart';
import 'package:dcw_data/src/models/washer_profile.dart';
import 'package:dcw_data/src/push/notification_repository.dart';
import 'package:dcw_data/src/push/push_controller.dart';
import 'package:dcw_data/src/push/push_service.dart';
import 'package:dcw_data/src/repositories/address_repository.dart';
import 'package:dcw_data/src/repositories/booking_repository.dart';
import 'package:dcw_data/src/repositories/catalogue_language.dart';
import 'package:dcw_data/src/repositories/earnings_repository.dart';
import 'package:dcw_data/src/repositories/payment_repository.dart';
import 'package:dcw_data/src/repositories/profile_repository.dart';
import 'package:dcw_data/src/repositories/support_repository.dart';
import 'package:dcw_data/src/repositories/vehicle_repository.dart';
import 'package:dcw_data/src/repositories/washer_job_repository.dart';
import 'package:dcw_data/src/repositories/washer_repository.dart';
import 'package:dcw_data/src/tracking/tracking.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
// Riverpod 3 exports the family types from misc, not the main barrel.
import 'package:riverpod/misc.dart'
    show FutureProviderFamily, StreamProviderFamily;
// natural name, so theirs is hidden here rather than aliasing ours.
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthUser;

/// Build configuration. Overridden at app start; there is no sensible default.
final configProvider = Provider<DcwConfig>(
  (ref) => throw UnimplementedError(
    'configProvider must be overridden in ProviderScope at app start.',
  ),
);

/// The Supabase client.
///
/// Overridden in tests with a client pointed at a local instance, and in the
/// apps with the one initialised during bootstrap.
final supabaseClientProvider = Provider<SupabaseClient>(
  (ref) => throw UnimplementedError(
    'supabaseClientProvider must be overridden in ProviderScope at app start.',
  ),
);

/// The authentication boundary.
///
/// Overridden with [FakeAuthService] in tests and in builds running before the
/// Firebase console has been configured.
final authServiceProvider = Provider<AuthService>(
  (ref) => throw UnimplementedError(
    'authServiceProvider must be overridden in ProviderScope at app start.',
  ),
);

/// Emits on sign-in, sign-out and token refresh.
final authStateProvider = StreamProvider<AuthUser?>(
  (ref) => ref.watch(authServiceProvider).authStateChanges(),
);

/// Whether someone is signed in. Drives the router's redirect.
final isSignedInProvider = Provider<bool>(
  (ref) => ref.watch(authStateProvider).value != null,
);

// ---------------------------------------------------------------------------
// Repositories
// ---------------------------------------------------------------------------

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => SupabaseProfileRepository(ref.watch(supabaseClientProvider)),
);

final addressRepositoryProvider = Provider<AddressRepository>(
  (ref) => SupabaseAddressRepository(ref.watch(supabaseClientProvider)),
);

final vehicleRepositoryProvider = Provider<VehicleRepository>(
  (ref) => SupabaseVehicleRepository(ref.watch(supabaseClientProvider)),
);

// ---------------------------------------------------------------------------
// The signed-in person
// ---------------------------------------------------------------------------

/// The caller's profile, or null if they have authenticated but not yet
/// completed sign-up.
///
/// Depends on [authStateProvider] so that signing out clears it rather than
/// leaving a stale profile behind for the next user of the device.
final myProfileProvider = FutureProvider<Profile?>((ref) async {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return null;

  final result = await ref.watch(profileRepositoryProvider).fetchMine();
  return result.fold(
    (profile) => profile,
    (failure) => throw failure,
  );
});

/// Where a signed-in person should land.
///
/// Four states, not two. `resolving` exists because treating "still loading"
/// as "needs profile" flashes a returning user through a sign-up screen they
/// finished months ago. And authenticated-but-unregistered is a real state of
/// its own: routing it to the home screen shows an empty shell to someone who
/// has not told us their name yet.
enum SessionStage { resolving, signedOut, needsProfile, ready }

final sessionStageProvider = Provider<SessionStage>((ref) {
  final auth = ref.watch(authStateProvider);
  if (auth.isLoading) return SessionStage.resolving;
  if (auth.value == null) return SessionStage.signedOut;

  final profile = ref.watch(myProfileProvider);
  if (profile.isLoading) return SessionStage.resolving;
  if (profile.hasError) return SessionStage.needsProfile;

  final me = profile.value;
  return me != null && me.isComplete
      ? SessionStage.ready
      : SessionStage.needsProfile;
});

// ---------------------------------------------------------------------------
// The customer's own records
// ---------------------------------------------------------------------------

/// The caller's vehicles, default first.
///
/// Keyed off the session so signing out clears the list rather than leaving
/// one user's cars visible to the next person on the device.
final myVehiclesProvider = FutureProvider<List<Vehicle>>((ref) async {
  // Watched so a change of session refetches, but deliberately NOT
  // short-circuited on a null user: returning an empty list synchronously
  // while the session resolves is indistinguishable from "this customer owns
  // no vehicles", and that answer sticks. RLS already returns nothing to an
  // unauthenticated caller, and the router does not permit reaching this
  // screen signed out.
  ref.watch(authStateProvider);
  final result = await ref.watch(vehicleRepositoryProvider).list();
  return result.fold((vehicles) => vehicles, (failure) => throw failure);
});

/// The caller's addresses, default first.
final myAddressesProvider = FutureProvider<List<Address>>((ref) async {
  ref.watch(authStateProvider);
  final result = await ref.watch(addressRepositoryProvider).list();
  return result.fold((addresses) => addresses, (failure) => throw failure);
});

/// The vehicle a booking should default to.
final defaultVehicleProvider = Provider<Vehicle?>((ref) {
  final vehicles = ref.watch(myVehiclesProvider).value ?? const <Vehicle>[];
  if (vehicles.isEmpty) return null;
  return vehicles.firstWhere(
    (v) => v.isDefault,
    orElse: () => vehicles.first,
  );
});

/// The address a booking should default to.
final defaultAddressProvider = Provider<Address?>((ref) {
  final addresses = ref.watch(myAddressesProvider).value ?? const <Address>[];
  if (addresses.isEmpty) return null;
  return addresses.firstWhere(
    (a) => a.isDefault,
    orElse: () => addresses.first,
  );
});

// ---------------------------------------------------------------------------
// Washer
// ---------------------------------------------------------------------------

final washerRepositoryProvider = Provider<WasherRepository>(
  (ref) => SupabaseWasherRepository(ref.watch(supabaseClientProvider)),
);

/// The signed-in washer's working profile.
final myWasherProfileProvider = FutureProvider<WasherProfile?>((ref) async {
  ref.watch(authStateProvider);
  final result = await ref.watch(washerRepositoryProvider).fetchMine();
  return result.fold((profile) => profile, (failure) => throw failure);
});

/// Where a signed-in washer should land.
///
/// Four states rather than two. A washer who has authenticated but is not yet
/// vetted is not "signed out", and showing them a job list they cannot act on
/// would be worse than telling them what is outstanding.
enum WasherStage { resolving, signedOut, needsProfile, notActive, ready }

final washerStageProvider = Provider<WasherStage>((ref) {
  final auth = ref.watch(authStateProvider);
  if (auth.isLoading) return WasherStage.resolving;
  if (auth.value == null) return WasherStage.signedOut;

  final profile = ref.watch(myProfileProvider);
  if (profile.isLoading) return WasherStage.resolving;
  final me = profile.value;
  if (me == null || !me.isComplete) return WasherStage.needsProfile;

  final washer = ref.watch(myWasherProfileProvider);
  if (washer.isLoading) return WasherStage.resolving;

  // Absent and not-yet-active mean the same thing to the app: no jobs. They
  // read differently on the status screen, which is where it matters.
  return (washer.value?.canWork ?? false)
      ? WasherStage.ready
      : WasherStage.notActive;
});

// ---------------------------------------------------------------------------
// Notifications
// ---------------------------------------------------------------------------

/// Overridden per app: the real Firebase implementation in a release build,
/// a no-op in the dev flavour and in tests.
final Provider<PushService> pushServiceProvider = Provider<PushService>(
  (ref) => NoopPushService(),
);

final Provider<NotificationRepository> notificationRepositoryProvider =
    Provider<NotificationRepository>(
      (ref) =>
          SupabaseNotificationRepository(ref.watch(supabaseClientProvider)),
    );

final NotifierProvider<PushRegistrar, PushRegistrationState>
pushRegistrarProvider = NotifierProvider<PushRegistrar, PushRegistrationState>(
  PushRegistrar.new,
);

/// Invoices issued for one booking.
final FutureProviderFamily<List<Invoice>, String> bookingInvoicesProvider =
    FutureProvider.autoDispose.family<List<Invoice>, String>((
      ref,
      bookingId,
    ) async {
      ref.watch(authStateProvider);
      final result = await ref
          .watch(bookingRepositoryProvider)
          .invoices(bookingId);
      return result.fold((invoices) => invoices, (failure) => throw failure);
    });

// ---------------------------------------------------------------------------
// Support
// ---------------------------------------------------------------------------

final Provider<SupportRepository> supportRepositoryProvider =
    Provider<SupportRepository>(
      (ref) => SupabaseSupportRepository(ref.watch(supabaseClientProvider)),
    );

/// This user's support conversations.
final FutureProvider<List<SupportTicket>> myTicketsProvider =
    FutureProvider<List<SupportTicket>>((ref) async {
      ref.watch(authStateProvider);
      final result = await ref.watch(supportRepositoryProvider).myTickets();
      return result.fold((tickets) => tickets, (failure) => throw failure);
    });

// ---------------------------------------------------------------------------
// Earnings
// ---------------------------------------------------------------------------

final Provider<EarningsRepository> earningsRepositoryProvider =
    Provider<EarningsRepository>(
      (ref) => SupabaseEarningsRepository(ref.watch(supabaseClientProvider)),
    );

/// This washer's earnings per job.
final FutureProvider<List<JobEarning>> myEarningsProvider =
    FutureProvider<List<JobEarning>>((ref) async {
      ref.watch(authStateProvider);
      final result = await ref.watch(earningsRepositoryProvider).recent();
      return result.fold((earnings) => earnings, (failure) => throw failure);
    });

/// This washer's running balance.
final FutureProvider<List<LedgerEntry>> myLedgerProvider =
    FutureProvider<List<LedgerEntry>>((ref) async {
      ref.watch(authStateProvider);
      final result = await ref.watch(earningsRepositoryProvider).ledger();
      return result.fold((entries) => entries, (failure) => throw failure);
    });

/// Payments made to this washer's bank.
final FutureProvider<List<Payout>> myPayoutsProvider =
    FutureProvider<List<Payout>>((ref) async {
      ref.watch(authStateProvider);
      final result = await ref.watch(earningsRepositoryProvider).payouts();
      return result.fold((payouts) => payouts, (failure) => throw failure);
    });

// ---------------------------------------------------------------------------
// Payments
// ---------------------------------------------------------------------------

final Provider<PaymentRepository> paymentRepositoryProvider =
    Provider<PaymentRepository>(
      (ref) => SupabasePaymentRepository(ref.watch(supabaseClientProvider)),
    );

// ---------------------------------------------------------------------------
// Live tracking
// ---------------------------------------------------------------------------

final Provider<TrackingRepository> trackingRepositoryProvider =
    Provider<TrackingRepository>(
      (ref) => SupabaseTrackingRepository(ref.watch(supabaseClientProvider)),
    );

/// The washer's position on one booking, as it arrives.
///
/// autoDispose explicitly. Riverpod's manual family API defaults to
/// `isAutoDispose = false`, so a provider that looks like it tears down does
/// not: the Realtime channel stayed open for a job that had finished, and
/// re-opening the screen served the cached first position instead of the
/// current one. Found by watching a live fix fail to appear on a simulator.
final StreamProviderFamily<WasherPosition, String> washerPositionProvider =
    StreamProvider.autoDispose.family<WasherPosition, String>(
      (ref, bookingId) =>
          ref.watch(trackingRepositoryProvider).watch(bookingId),
    );

// ---------------------------------------------------------------------------
// The washer's jobs
// ---------------------------------------------------------------------------

final washerJobRepositoryProvider = Provider<WasherJobRepository>(
  (ref) => SupabaseWasherJobRepository(ref.watch(supabaseClientProvider)),
);

/// Offers currently open to this washer.
///
/// Polled rather than streamed for now: an offer's whole life is under a
/// minute, and a dropped realtime socket that silently stops delivering is a
/// washer who stops being offered work without knowing it.
final openOffersProvider = FutureProvider<List<JobOffer>>((ref) async {
  ref.watch(authStateProvider);
  final result = await ref.watch(washerJobRepositoryProvider).openOffers();
  return result.fold((offers) => offers, (failure) => throw failure);
});

/// This washer's jobs, soonest first.
final myJobsProvider = FutureProvider<List<WasherJob>>((ref) async {
  ref.watch(authStateProvider);
  final result = await ref.watch(washerJobRepositoryProvider).myJobs();
  return result.fold((jobs) => jobs, (failure) => throw failure);
});

/// One job, by booking id.
final FutureProviderFamily<WasherJob, String> washerJobProvider = FutureProvider
    .autoDispose
    .family<WasherJob, String>((
      ref,
      bookingId,
    ) async {
      ref.watch(authStateProvider);
      final result = await ref
          .watch(washerJobRepositoryProvider)
          .jobById(bookingId);
      return result.fold((job) => job, (failure) => throw failure);
    });

/// A job's checklist.
final FutureProviderFamily<List<ChecklistEntry>, String> jobChecklistProvider =
    FutureProvider.autoDispose.family<List<ChecklistEntry>, String>(
      (ref, bookingId) async {
        ref.watch(authStateProvider);
        final result = await ref
            .watch(washerJobRepositoryProvider)
            .checklist(bookingId);
        return result.fold((items) => items, (failure) => throw failure);
      },
    );

/// Photographs recorded against a job.
final FutureProviderFamily<List<JobPhoto>, String> jobPhotosProvider =
    FutureProvider.autoDispose.family<List<JobPhoto>, String>((
      ref,
      bookingId,
    ) async {
      ref.watch(authStateProvider);
      final result = await ref
          .watch(washerJobRepositoryProvider)
          .photos(bookingId);
      return result.fold((photos) => photos, (failure) => throw failure);
    });

// ---------------------------------------------------------------------------
// The booking funnel
// ---------------------------------------------------------------------------

/// The language catalogue content comes back in.
///
/// English unless an app overrides it, because English is what every row is
/// guaranteed to have: a service without a translation reads in English rather
/// than blank. Overridden by each app from the locale the widget tree actually
/// resolved — which is not the same as the stored preference, since "match my
/// phone" is stored as no preference at all. See DECISIONS.md D136.
final contentLanguageProvider = Provider<CatalogueLanguage>(
  (ref) => CatalogueLanguage.english,
);

final bookingRepositoryProvider = Provider<BookingRepository>(
  (ref) => SupabaseBookingRepository(
    ref.watch(supabaseClientProvider),
    language: ref.watch(contentLanguageProvider),
  ),
);

/// Services offered for a vehicle class, with that class's price.
///
/// Keyed by class rather than fetched once and filtered: the price differs per
/// class, so a shared list would have to carry every price and pick one at the
/// UI edge — which is exactly where a pricing bug hides best.
final FutureProviderFamily<List<ServiceOffering>, VehicleClass>
servicesForClassProvider =
    FutureProvider.family<List<ServiceOffering>, VehicleClass>(
      (ref, vehicleClass) async {
        final result = await ref
            .watch(bookingRepositoryProvider)
            .servicesFor(vehicleClass);
        return result.fold((services) => services, (failure) => throw failure);
      },
    );

/// The verification code the customer reads to their washer.
///
/// A family rather than a call at the tap, and deliberately not autoDispose
/// (D109): every call to the server mints a *new* code and rewrites the hash,
/// so a screen that refetched on rebuild would change the number while
/// somebody was reading it out. Held until something invalidates it, which is
/// what "ask for another" does.
final FutureProviderFamily<String, ({String bookingId, BookingCodePhase phase})>
bookingCodeProvider =
    FutureProvider.family<String, ({String bookingId, BookingCodePhase phase})>(
      (ref, key) async {
        final result = await ref
            .watch(bookingRepositoryProvider)
            .verificationCode(key.bookingId, key.phase);
        return result.fold((code) => code, (failure) => throw failure);
      },
    );

/// Add-ons offered for a service and vehicle class.
final FutureProviderFamily<
  List<AddonOffering>,
  ({String serviceId, VehicleClass vehicleClass})
>
addonsForProvider =
    FutureProvider.family<
      List<AddonOffering>,
      ({String serviceId, VehicleClass vehicleClass})
    >(
      (ref, args) async {
        final result = await ref
            .watch(bookingRepositoryProvider)
            .addonsFor(args.serviceId, args.vehicleClass);
        return result.fold((addons) => addons, (failure) => throw failure);
      },
    );

/// Bookable slots for a zone over the next week.
final FutureProviderFamily<List<BookingSlot>, String> slotsForZoneProvider =
    FutureProvider.family<List<BookingSlot>, String>((
      ref,
      zoneId,
    ) async {
      final result = await ref
          .watch(bookingRepositoryProvider)
          .slotsFor(zoneId);
      return result.fold((slots) => slots, (failure) => throw failure);
    });

/// Runtime configuration, read from `app_config`.
///
/// Policy values live in the database rather than in the bundle so ops can
/// change a cancellation window or a lead time without shipping to two app
/// stores. The defaults here are a fallback for a cold start, not a source of
/// truth.
final FutureProvider<Map<String, dynamic>> appConfigProvider =
    FutureProvider<Map<String, dynamic>>((ref) async {
      final rows = await ref
          .watch(supabaseClientProvider)
          .from('app_config')
          .select('key, value');
      return {
        for (final row in rows) row['key'] as String: row['value'],
      };
    });

/// Minimum notice before a slot can be booked.
final Provider<Duration> bookingLeadTimeProvider = Provider<Duration>((ref) {
  final config = ref.watch(appConfigProvider).value;
  final minutes = config?['booking_lead_time_minutes'];
  return Duration(minutes: minutes is int ? minutes : 60);
});

/// The caller's bookings, newest first.
final FutureProvider<List<Booking>> myBookingsProvider =
    FutureProvider<List<Booking>>((ref) async {
      ref.watch(authStateProvider);
      final result = await ref.watch(bookingRepositoryProvider).listMine();
      return result.fold((bookings) => bookings, (failure) => throw failure);
    });

/// One booking.
final FutureProviderFamily<Booking, String> bookingByIdProvider =
    FutureProvider.family<Booking, String>((ref, id) async {
      final result = await ref.watch(bookingRepositoryProvider).byId(id);
      return result.fold((booking) => booking, (failure) => throw failure);
    });
