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

  /// What the washer app should show instead of the job list.
  ///
  /// Each state gets its own message because "you cannot work" is useless:
  /// the washer needs to know whether to wait, act, or call support.
  String get blockedHeadline => switch (status) {
    WasherStatus.applied => 'Application received',
    WasherStatus.underReview => 'We are reviewing your documents',
    WasherStatus.active => '',
    WasherStatus.paused => 'Your account is paused',
    WasherStatus.blocked => 'Your account is blocked',
  };

  String get blockedDetail => switch (status) {
    WasherStatus.applied => 'Upload your documents so we can verify you.',
    WasherStatus.underReview =>
      'This usually takes a working day. We will notify you.',
    WasherStatus.active => '',
    WasherStatus.paused => 'Contact support to start taking jobs again.',
    WasherStatus.blocked => 'Contact support if you believe this is a mistake.',
  };
}
