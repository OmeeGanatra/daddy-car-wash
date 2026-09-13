import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/src/converters/json_converters.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'washer_profile.freezed.dart';
part 'washer_profile.g.dart';

/// A washer's working identity, separate from their `Profile`.
@freezed
abstract class WasherProfile with _$WasherProfile {
  const factory WasherProfile({
    required String userId,
    @WasherStatusConverter() required WasherStatus status,
    @SupplyModelConverter() required SupplyModel supplyModel,
    @KycStatusConverter() required KycStatus kycStatus,
    @Default(<VehicleClass>[]) List<VehicleClass> capabilities,
    double? ratingAvg,
    @Default(0) int ratingCount,
    @Default(0) int jobsCompleted,
    String? kitId,
  }) = _WasherProfile;

  const WasherProfile._();

  factory WasherProfile.fromJson(Map<String, dynamic> json) =>
      _$WasherProfileFromJson(json);

  /// Only an active washer may take jobs. Everything else routes to a screen
  /// explaining what is outstanding.
  bool get canWork => status.canAcceptJobs;
}
