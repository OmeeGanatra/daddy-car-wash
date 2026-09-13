import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meta/meta.dart';

/// The five steps, in order.
enum BookingStep { vehicle, service, address, slot, review }

extension BookingStepX on BookingStep {
  int get number => index + 1;
  static int get total => BookingStep.values.length;

  String get title => switch (this) {
    BookingStep.vehicle => 'Which car?',
    BookingStep.service => 'What kind of wash?',
    BookingStep.address => 'Where are you?',
    BookingStep.slot => 'When suits you?',
    BookingStep.review => 'Review and pay',
  };
}

/// The booking being composed.
///
/// Holds only the customer's *choices*. Every figure comes from the server,
/// so there is nothing here a client could tamper with to change a price.
@immutable
class BookingDraft {
  const BookingDraft({
    this.vehicle,
    this.service,
    this.addonIds = const {},
    this.address,
    this.slot,
    this.couponCode,
    this.paymentMode = PaymentMode.online,
    this.notes,
  });

  final Vehicle? vehicle;
  final ServiceOffering? service;
  final Set<String> addonIds;
  final Address? address;
  final BookingSlot? slot;
  final String? couponCode;
  final PaymentMode paymentMode;
  final String? notes;

  /// Whether every step has been answered.
  ///
  /// The review step renders the draft and used to reach through `!` on each
  /// of these. That is fine while the funnel is being walked and wrong the
  /// instant the draft is cleared — which happens on confirmation, under a
  /// screen that is still mounted.
  bool get isComplete =>
      vehicle != null && service != null && address != null && slot != null;

  /// Whether a given step has everything it needs to advance.
  ///
  /// Used to enable the Continue button rather than letting someone reach a
  /// later step and be told it cannot be quoted.
  bool canLeave(BookingStep step) => switch (step) {
    BookingStep.vehicle => vehicle != null,
    BookingStep.service => service != null,
    BookingStep.address => address != null,
    BookingStep.slot => slot != null,
    BookingStep.review => true,
  };

  BookingDraft copyWith({
    Vehicle? vehicle,
    ServiceOffering? service,
    Set<String>? addonIds,
    Address? address,
    BookingSlot? slot,
    String? couponCode,
    PaymentMode? paymentMode,
    String? notes,
    bool clearService = false,
    bool clearSlot = false,
    bool clearCoupon = false,
  }) => BookingDraft(
    vehicle: vehicle ?? this.vehicle,
    service: clearService ? null : (service ?? this.service),
    addonIds: addonIds ?? this.addonIds,
    address: address ?? this.address,
    slot: clearSlot ? null : (slot ?? this.slot),
    couponCode: clearCoupon ? null : (couponCode ?? this.couponCode),
    paymentMode: paymentMode ?? this.paymentMode,
    notes: notes ?? this.notes,
  );
}

/// Drives the five-step funnel.
class BookingController extends Notifier<BookingDraft> {
  @override
  BookingDraft build() => const BookingDraft();

  void chooseVehicle(Vehicle vehicle) {
    // Changing the car changes every price, so the service and its add-ons are
    // dropped rather than silently re-priced for a different class.
    final changed = state.vehicle?.id != vehicle.id;
    state = state.copyWith(
      vehicle: vehicle,
      clearService: changed,
      addonIds: changed ? const {} : state.addonIds,
    );
  }

  void chooseService(ServiceOffering service) {
    final changed = state.service?.id != service.id;
    state = state.copyWith(
      service: service,
      // Add-ons belong to a service; carrying them across would offer an
      // interior vacuum on a bike wash.
      addonIds: changed ? const {} : state.addonIds,
    );
  }

  void toggleAddon(String addonId) {
    final next = {...state.addonIds};
    if (!next.remove(addonId)) next.add(addonId);
    state = state.copyWith(addonIds: next);
  }

  void chooseAddress(Address address) {
    // A different address can be a different zone, which changes travel fee
    // and surge — and the slots on offer.
    final changed = state.address?.id != address.id;
    state = state.copyWith(address: address, clearSlot: changed);
  }

  void chooseSlot(BookingSlot slot) => state = state.copyWith(slot: slot);

  void applyCoupon(String? code) => state = (code == null || code.isEmpty)
      ? state.copyWith(clearCoupon: true)
      : state.copyWith(couponCode: code.trim().toUpperCase());

  void choosePaymentMode(PaymentMode mode) =>
      state = state.copyWith(paymentMode: mode);

  void setNotes(String? notes) => state = state.copyWith(notes: notes);

  void reset() => state = const BookingDraft();
}

final NotifierProvider<BookingController, BookingDraft>
bookingControllerProvider = NotifierProvider<BookingController, BookingDraft>(
  BookingController.new,
);

/// The live quote for the current draft.
///
/// Re-fetched whenever a choice changes, so the review screen never shows a
/// price computed against an earlier set of selections.
final FutureProvider<Quote?> currentQuoteProvider = FutureProvider<Quote?>((
  ref,
) async {
  final draft = ref.watch(bookingControllerProvider);
  final vehicle = draft.vehicle;
  final service = draft.service;
  final address = draft.address;
  final slot = draft.slot;

  if (vehicle == null || service == null || address == null || slot == null) {
    return null;
  }

  final result = await ref
      .watch(bookingRepositoryProvider)
      .quote(
        serviceId: service.id,
        vehicleId: vehicle.id,
        addressId: address.id,
        addonIds: draft.addonIds.toList(),
        scheduledStart: slot.startsAtIst,
        couponCode: draft.couponCode,
      );
  return result.fold((quote) => quote, (failure) => throw failure);
});

/// The zone containing the draft's address, or null if we do not operate
/// there.
///
/// Resolved by the server. The client never receives zone polygons, so it
/// cannot decide for itself that an address is in range.
final FutureProvider<String?> zoneForDraftAsyncProvider =
    FutureProvider<String?>((ref) async {
      final address = ref.watch(bookingControllerProvider).address;
      if (address == null) return null;

      final result = await ref
          .watch(addressRepositoryProvider)
          .zoneFor(address.location);
      return result.fold((zone) => zone?.id, (failure) => throw failure);
    });

/// Synchronous view of the above, for a screen that has already waited.
final Provider<String?> zoneForDraftProvider = Provider<String?>(
  (ref) => ref.watch(zoneForDraftAsyncProvider).value,
);
