import 'package:dcw_data/src/converters/json_converters.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'address.freezed.dart';
part 'address.g.dart';

/// Where a wash happens.
@freezed
abstract class Address with _$Address {
  const factory Address({
    required String id,
    required String userId,
    required String line1,
    required String city,
    required String state,
    required String pincode,
    @LatLngConverter() required LatLng location,
    String? label,
    String? line2,
    String? landmark,

    /// Free text from the customer, e.g. "basement level 2, pillar 14".
    /// Shown to a washer only once they are assigned.
    String? parkingNotes,
    String? gateAccessNotes,
    @Default(false) bool isDefault,
  }) = _Address;

  const Address._();

  factory Address.fromJson(Map<String, dynamic> json) =>
      _$AddressFromJson(json);

  /// One line, for a summary row.
  ///
  /// [near] renders the landmark in the reader's language rather than a word
  /// being passed in: English puts "near" before the landmark and Hindi puts
  /// "के पास" after it, so a prefix would be wrong in one of them.
  String singleLine(String Function(String landmark) near) => [
    line1,
    if (line2 != null && line2!.isNotEmpty) line2,
    if (landmark != null && landmark!.isNotEmpty) near(landmark!),
    city,
    pincode,
  ].join(', ');

  /// What a washer may see before they accept a job. Deliberately not the
  /// street address — the server enforces this too, via washer_job_v (D013).
  String get approximateArea => [
    if (landmark != null && landmark!.isNotEmpty) landmark,
    city,
    pincode,
  ].whereType<String>().join(', ');
}
