import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/src/converters/json_converters.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'quote.freezed.dart';
part 'quote.g.dart';

/// One add-on on a quote.
@freezed
abstract class QuoteAddonLine with _$QuoteAddonLine {
  const factory QuoteAddonLine({
    required String addonId,
    required String label,
    @PaiseConverter() required Paise amount,
  }) = _QuoteAddonLine;

  factory QuoteAddonLine.fromJson(Map<String, dynamic> json) =>
      _$QuoteAddonLineFromJson(json);
}

/// A server-computed price breakdown.
///
/// Every figure here came from `quote_booking`. The client renders it and
/// never arithmetic of its own — the numbers shown are the numbers charged,
/// because they are literally the same numbers.
@freezed
abstract class Quote with _$Quote {
  const factory Quote({
    required String serviceId,
    required String serviceName,
    required int durationMinutes,
    required String vehicleId,
    required String addressId,
    required String zoneId,
    required String zoneName,
    @PaiseConverter() required Paise basePricePaise,
    @PaiseConverter() required Paise addonsPricePaise,
    @PaiseConverter() required Paise travelFeePaise,
    @PaiseConverter() required Paise surgeUpliftPaise,
    @PaiseConverter() required Paise discountPaise,
    @PaiseConverter() required Paise subtotalPaise,
    @PaiseConverter() required Paise gstPaise,
    @PaiseConverter() required Paise roundOffPaise,
    @PaiseConverter() required Paise totalPaise,
    required int surgeMultiplierBps,
    required int gstRateBps,
    @Default(<QuoteAddonLine>[]) List<QuoteAddonLine> addons,
    String? couponCode,
    String? couponId,

    /// Why a code was refused, if one was supplied and rejected. Present
    /// alongside a zero discount rather than as an exception, so the funnel
    /// can show the reason without losing the rest of the quote.
    String? couponError,
    String? vehicleLabel,
  }) = _Quote;

  const Quote._();

  factory Quote.fromJson(Map<String, dynamic> json) => _$QuoteFromJson(json);

  bool get isSurging => surgeMultiplierBps > 10000;
  bool get hasDiscount => discountPaise.isPositive;
  bool get hasTravelFee => travelFeePaise.isPositive;
  bool get hasRoundOff => roundOffPaise.isPositive;

  /// The GST rate as a bare number, "18".
  ///
  /// The catalogue supplies the "%". A symbol carried in a model is a symbol
  /// the translation cannot move and the next caller duplicates.
  String get gstRatePercent => (gstRateBps / 100).toStringAsFixed(0);

  /// The surge multiplier as a bare number, "1.5". See [gstRatePercent].
  String get surgeMultiplier => (surgeMultiplierBps / 10000).toStringAsFixed(1);

  /// Recomputes the total from the parts, for the assertion that the rendered
  /// breakdown adds up to the figure the customer is asked to pay.
  bool get reconciles {
    final lines = Paise.sum([
      basePricePaise,
      addonsPricePaise,
      travelFeePaise,
      surgeUpliftPaise,
      -discountPaise,
    ]);
    return lines == subtotalPaise &&
        Paise.sum([subtotalPaise, gstPaise, roundOffPaise]) == totalPaise;
  }
}
