import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/src/converters/json_converters.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'catalog.freezed.dart';
part 'catalog.g.dart';

/// A service, with the price for the vehicle class being booked.
///
/// Price is joined in rather than fetched separately: a service card with no
/// price is useless, and a second round trip to get one invites a screen that
/// renders half its content.
@freezed
abstract class ServiceOffering with _$ServiceOffering {
  const factory ServiceOffering({
    required String id,
    required String name,
    required String slug,
    required int durationMinutes,
    @PaiseConverter() required Paise basePrice,
    String? description,
    String? imageUrl,
    double? waterLitresEstimate,
    @Default(0) int sortOrder,
  }) = _ServiceOffering;

  const ServiceOffering._();

  factory ServiceOffering.fromJson(Map<String, dynamic> json) =>
      _$ServiceOfferingFromJson(json);
}

/// An optional extra.
@freezed
abstract class AddonOffering with _$AddonOffering {
  const factory AddonOffering({
    required String id,
    required String name,
    required String slug,
    @PaiseConverter() required Paise price,
    String? description,
    @Default(0) int durationMinutes,
  }) = _AddonOffering;

  const AddonOffering._();

  factory AddonOffering.fromJson(Map<String, dynamic> json) =>
      _$AddonOfferingFromJson(json);
}

/// A bookable time window.
@freezed
abstract class BookingSlot with _$BookingSlot {
  const factory BookingSlot({
    required String id,
    required DateTime slotDate,
    required String startTime,
    required String endTime,
    required int capacity,
    required int bookedCount,
  }) = _BookingSlot;

  const BookingSlot._();

  factory BookingSlot.fromJson(Map<String, dynamic> json) =>
      _$BookingSlotFromJson(json);

  int get remaining => (capacity - bookedCount).clamp(0, capacity);
  bool get isFull => remaining == 0;

  /// The slot's start as an IST wall-clock instant.
  ///
  /// Slot times are stored as a naive date and time meaning IST. India has no
  /// daylight saving, so this reconstruction is unambiguous — which is the
  /// only reason a naive time is safe to store at all.
  DateTime get startsAtIst => _atIst(startTime);

  /// The end of the arrival window, the same way.
  ///
  /// The screen that quotes the window used to print this one raw, so a
  /// customer read "between 10:00 AM and 14:00".
  DateTime get endsAtIst => _atIst(endTime);

  DateTime _atIst(String time) {
    final parts = time.split(':');
    return DateTime.utc(
      slotDate.year,
      slotDate.month,
      slotDate.day,
      int.parse(parts[0]),
      int.parse(parts.length > 1 ? parts[1] : '0'),
    );
  }
}
