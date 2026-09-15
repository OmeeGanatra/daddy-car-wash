import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/src/models/booking.dart';
import 'package:dcw_data/src/models/catalog.dart';
import 'package:dcw_data/src/models/earnings.dart';
import 'package:dcw_data/src/models/quote.dart';
import 'package:dcw_data/src/repositories/catalogue_language.dart';
import 'package:dcw_data/src/repositories/error_mapping.dart';
import 'package:meta/meta.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// The booking funnel's data.
abstract interface class BookingRepository {
  /// Services available for [vehicleClass], with the price for that class.
  ///
  /// A class with no price for a service simply does not get the service —
  /// the funnel cannot offer something the server would refuse to quote.
  Future<Result<List<ServiceOffering>>> servicesFor(VehicleClass vehicleClass);

  /// Add-ons offered alongside [serviceId] for [vehicleClass].
  Future<Result<List<AddonOffering>>> addonsFor(
    String serviceId,
    VehicleClass vehicleClass,
  );

  /// Bookable slots in [zoneId] over the next [days].
  Future<Result<List<BookingSlot>>> slotsFor(String zoneId, {int days = 7});

  /// The server's price for a proposed booking.
  Future<Result<Quote>> quote({
    required String serviceId,
    required String vehicleId,
    required String addressId,
    required List<String> addonIds,
    required DateTime scheduledStart,
    String? couponCode,
  });

  /// The caller's bookings, newest first.
  Future<Result<List<Booking>>> listMine();

  /// One booking.
  Future<Result<Booking>> byId(String id);

  /// What cancelling would refund, without doing it.
  ///
  /// Shown before the customer confirms: a cancellation that surprises
  /// someone with a charge is a support ticket and a chargeback.
  Future<Result<CancellationQuote>> quoteCancellation(String bookingId);

  /// Cancels, returning what was actually refunded.
  Future<Result<CancellationQuote>> cancel(String bookingId, {String? reason});

  /// The invoices and credit notes issued for a booking, newest first.
  Future<Result<List<Invoice>>> invoices(String bookingId);

  /// Moves a booking to a different slot.
  ///
  /// Keeps the code, the price snapshot and the coupon — which is why this is
  /// not cancel-and-rebook.
  Future<Result<void>> reschedule(String bookingId, String slotId);

  /// Rates a finished wash. Once.
  Future<Result<void>> rate(String bookingId, int stars, {String? comment});

  /// A freshly issued verification code for the customer to read aloud.
  ///
  /// The plaintext is never stored — `private.booking_secrets` holds bcrypt
  /// hashes — so the server mints a new code and rewrites the hash on every
  /// call. That is deliberate: a code misheard over a doorstep can simply be
  /// asked for again. It also means the answer must be held, not refetched on
  /// every rebuild, or the number changes while somebody is reading it out.
  Future<Result<String>> verificationCode(
    String bookingId,
    BookingCodePhase phase,
  );

  /// Creates the booking. Returns its id, code and the snapshot that was
  /// stored, which the caller can compare against what it displayed.
  Future<Result<CreatedBooking>> create({
    required String serviceId,
    required String vehicleId,
    required String addressId,
    required List<String> addonIds,
    required String slotId,
    required PaymentMode paymentMode,
    String? couponCode,
    String? customerNotes,
  });
}

/// What `create_booking` returns.
class CreatedBooking {
  const CreatedBooking({
    required this.bookingId,
    required this.bookingCode,
    required this.status,
    required this.quote,
  });

  factory CreatedBooking.fromJson(Map<String, dynamic> json) => CreatedBooking(
    bookingId: json['booking_id'] as String,
    bookingCode: json['booking_code'] as String,
    status: BookingStatus.fromWire(json['status'] as String),
    quote: Quote.fromJson(json['quote'] as Map<String, dynamic>),
  );

  final String bookingId;
  final String bookingCode;
  final BookingStatus status;

  /// The snapshot the server actually stored.
  final Quote quote;
}

class SupabaseBookingRepository implements BookingRepository {
  const SupabaseBookingRepository(
    this._client, {
    this.language = CatalogueLanguage.english,
  });

  final SupabaseClient _client;

  /// Which language catalogue names come back in.
  ///
  /// Content negotiation, held here rather than at the screens for the reason
  /// an Accept-Language header is: every caller wants the same answer, and a
  /// screen that picks for itself is a screen that can pick differently.
  final CatalogueLanguage language;

  @override
  Future<Result<List<ServiceOffering>>> servicesFor(
    VehicleClass vehicleClass,
  ) => guard(() async {
    final rows = await _client
        .from('service_prices')
        .select(
          'base_price_paise, '
          'services!inner(id, ${language.columns('name')}, slug, '
          '${language.columns('description')}, duration_minutes, '
          'water_litres_estimate, image_url, sort_order, is_active)',
        )
        .eq('vehicle_class', vehicleClass.wireName)
        .eq('services.is_active', true);

    final offerings = rows.map((row) {
      final service = row['services']! as Map<String, dynamic>;
      return ServiceOffering.fromJson({
        ...service,
        'name': language.pick(service, 'name'),
        'description': language.pick(service, 'description'),
        'base_price': row['base_price_paise'],
      });
    }).toList()..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return offerings;
  });

  @override
  Future<Result<List<AddonOffering>>> addonsFor(
    String serviceId,
    VehicleClass vehicleClass,
  ) => guard(() async {
    final rows = await _client
        .from('service_addons')
        .select(
          'sort_order, addons!inner(id, ${language.columns('name')}, slug, '
          '${language.columns('description')}, price_paise, '
          'duration_minutes, applicable_vehicle_classes, is_active)',
        )
        .eq('service_id', serviceId)
        .eq('addons.is_active', true);

    return rows
        .map((row) => row['addons']! as Map<String, dynamic>)
        // Filtered client-side because PostgREST cannot express "this
        // array column contains this value" through an embedded join.
        // The server refuses to price a mismatched add-on anyway, so this
        // is about not offering it rather than about enforcement.
        .where(
          (addon) => (addon['applicable_vehicle_classes'] as List<dynamic>)
              .cast<String>()
              .contains(vehicleClass.wireName),
        )
        .map(
          (addon) => AddonOffering.fromJson({
            ...addon,
            'name': language.pick(addon, 'name'),
            'description': language.pick(addon, 'description'),
          }),
        )
        .toList();
  });

  @override
  Future<Result<List<BookingSlot>>> slotsFor(String zoneId, {int days = 7}) =>
      guard(() async {
        final today = Ist.startOfDay(Ist.now());
        final until = today.add(Duration(days: days));

        final rows = await _client
            .from('slots')
            .select()
            .eq('zone_id', zoneId)
            .gte('slot_date', Ist.dateKey(today))
            .lt('slot_date', Ist.dateKey(until))
            // ascending is explicit everywhere: supabase_dart's .order()
            // defaults to DESCENDING, which silently listed the day's slots
            // backwards — 3pm first, 8am last.
            .order('slot_date', ascending: true)
            .order('start_time', ascending: true);

        return rows.map(BookingSlot.fromJson).toList();
      });

  /// Joined so a list row can name the service and vehicle without a second
  /// round trip per booking.
  static const _columns = '''
    id, booking_code, zone_id, status, scheduled_start, scheduled_end,
    payment_mode, payment_status, customer_notes, rating,
    base_price_paise, addons_price_paise, travel_fee_paise,
    surge_uplift_paise, discount_paise, subtotal_paise, gst_paise,
    round_off_paise, total_paise, surge_multiplier_bps, gst_rate_bps,
    services(name, name_hi), vehicles(make, model),
    addresses(label, line1, city)
  ''';

  Booking _toBooking(Map<String, dynamic> row) {
    final service = row['services'] as Map<String, dynamic>?;
    final vehicle = row['vehicles'] as Map<String, dynamic>?;
    final address = row['addresses'] as Map<String, dynamic>?;
    return Booking.fromJson({
      ...row,
      'service_name': service == null ? null : language.pick(service, 'name'),
      'vehicle_label': vehicle == null
          ? null
          : '${vehicle['make']} ${vehicle['model']}',
      'address_line': address == null
          ? null
          : [
              address['label'],
              address['line1'],
              address['city'],
            ].whereType<String>().join(', '),
    });
  }

  /// Fills in washer names from `booking_washer_v`.
  ///
  /// A second query rather than an embed: `profiles` is self-only under RLS,
  /// so a customer embedding their washer's row gets null back and every
  /// screen reads "null is on the way". The view is the only path by which a
  /// customer learns anything about their washer, and it gives a first name
  /// and a rating — never a phone number.
  Future<List<Booking>> _withWasherNames(List<Booking> bookings) async {
    final assigned = bookings
        .where(
          (booking) =>
              booking.status.holdsWasher ||
              booking.status == BookingStatus.completed ||
              booking.status == BookingStatus.closed,
        )
        .map((booking) => booking.id)
        .toList();
    if (assigned.isEmpty) return bookings;

    final rows = await _client
        .from('booking_washer_v')
        .select('booking_id, washer_first_name')
        .inFilter('booking_id', assigned);
    final names = {
      for (final row in rows)
        row['booking_id']! as String: row['washer_first_name'] as String?,
    };

    return [
      for (final booking in bookings)
        names.containsKey(booking.id)
            ? booking.copyWith(washerName: names[booking.id])
            : booking,
    ];
  }

  @override
  Future<Result<List<Booking>>> listMine() => guard(() async {
    final rows = await _client
        .from('bookings')
        .select(_columns)
        .order('scheduled_start', ascending: false)
        .limit(20);
    return _withWasherNames(rows.map(_toBooking).toList());
  });

  @override
  Future<Result<Booking>> byId(String id) => guard(() async {
    final row = await _client
        .from('bookings')
        .select(_columns)
        .eq('id', id)
        .single();
    final filled = await _withWasherNames([_toBooking(row)]);
    return filled.single;
  });

  @override
  Future<Result<CancellationQuote>> quoteCancellation(String bookingId) =>
      guard(() async {
        final json = await _client.rpc<Map<String, dynamic>>(
          'quote_cancellation',
          params: {'p_booking_id': bookingId},
        );
        return CancellationQuote.fromJson(json);
      });

  @override
  Future<Result<CancellationQuote>> cancel(
    String bookingId, {
    String? reason,
  }) => guard(() async {
    final json = await _client.rpc<Map<String, dynamic>>(
      'cancel_booking',
      params: {'p_booking_id': bookingId, 'p_reason': reason},
    );
    return CancellationQuote.fromJson(json);
  });

  @override
  Future<Result<Quote>> quote({
    required String serviceId,
    required String vehicleId,
    required String addressId,
    required List<String> addonIds,
    required DateTime scheduledStart,
    String? couponCode,
  }) => guard(() async {
    final json = await _client.rpc<Map<String, dynamic>>(
      'quote_booking',
      params: {
        'p_service_id': serviceId,
        'p_vehicle_id': vehicleId,
        'p_address_id': addressId,
        'p_addon_ids': addonIds,
        'p_scheduled_start': scheduledStart.toUtc().toIso8601String(),
        'p_coupon_code': couponCode,
      },
    );
    return Quote.fromJson(language.quote(json));
  });

  @override
  Future<Result<List<Invoice>>> invoices(String bookingId) => guard(() async {
    final rows = await _client
        .from('invoices')
        .select()
        .eq('booking_id', bookingId)
        .order('issued_at', ascending: false);
    return rows.map(Invoice.fromJson).toList();
  });

  @override
  Future<Result<void>> reschedule(String bookingId, String slotId) =>
      guard(() async {
        await _client.rpc<void>(
          'reschedule_booking',
          params: {
            'p_booking_id': bookingId,
            'p_slot_id': slotId,
          },
        );
      });

  @override
  Future<Result<String>> verificationCode(
    String bookingId,
    BookingCodePhase phase,
  ) => guard(() async {
    final code = await _client.rpc<String>(
      'booking_verification_code',
      params: {'p_booking_id': bookingId, 'p_phase': phase.wireName},
    );
    return code;
  });

  @override
  Future<Result<void>> rate(String bookingId, int stars, {String? comment}) =>
      guard(() async {
        await _client.rpc<void>(
          'rate_booking',
          params: {
            'p_booking_id': bookingId,
            'p_rating': stars,
            'p_comment': comment,
          },
        );
      });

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
  }) => guard(() async {
    final json = await _client.rpc<Map<String, dynamic>>(
      'create_booking',
      params: {
        'p_service_id': serviceId,
        'p_vehicle_id': vehicleId,
        'p_address_id': addressId,
        'p_addon_ids': addonIds,
        'p_slot_id': slotId,
        'p_payment_mode': paymentMode.wireName,
        'p_coupon_code': couponCode,
        'p_customer_notes': customerNotes,
      },
    );
    return CreatedBooking.fromJson(json);
  });
}

/// What a cancellation costs, as the server computed it.
@immutable
class CancellationQuote {
  const CancellationQuote({
    required this.refund,
    required this.fee,
    required this.walletCredit,
    required this.reason,
    required this.refundBps,
  });

  factory CancellationQuote.fromJson(Map<String, dynamic> json) =>
      CancellationQuote(
        refund: Paise(json['refund_paise'] as int? ?? 0),
        fee: Paise(json['fee_paise'] as int? ?? 0),
        walletCredit: Paise(json['wallet_credit_paise'] as int? ?? 0),
        reason: CancellationReason.tryParse(json['reason_code'] as String?),
        refundBps: json['refund_bps'] as int? ?? 0,
      );

  final Paise refund;
  final Paise fee;
  final Paise walletCredit;

  /// Why, as the server graded it.
  ///
  /// Null when the server sent a code this build does not know — a tier added
  /// after it shipped. The amounts beside the sentence are the server's own and
  /// stay right; only the explanation gets vaguer. The JSON also carries an
  /// English `reason` sentence, which the refunds record and the ops console
  /// use and an app must not: it cannot be translated.
  final CancellationReason? reason;

  final int refundBps;

  bool get isFullRefund => fee.isZero;
  bool get isFree => isFullRefund;
  bool get refundsNothing => refund.isZero;
}
