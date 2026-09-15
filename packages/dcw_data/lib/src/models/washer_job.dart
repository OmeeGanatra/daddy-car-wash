import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/src/converters/json_converters.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'washer_job.freezed.dart';
part 'washer_job.g.dart';

/// A job as the washer sees it, from `washer_job_v`.
///
/// The nullable address and registration fields are not optional data — they
/// are redacted. Before the washer is committed to the job the view returns
/// null for the doorstep, the parking notes and the number plate, and returns
/// them once assignment makes the washer accountable for the visit. A washer
/// deciding on an offer sees the neighbourhood; a washer on the way sees the
/// door. See DECISIONS.md D013.
@freezed
abstract class WasherJob with _$WasherJob {
  const factory WasherJob({
    required String bookingId,
    required String bookingCode,
    @BookingStatusConverter() required BookingStatus status,
    required DateTime scheduledStart,
    required DateTime scheduledEnd,
    @PaymentModeConverter() required PaymentMode paymentMode,
    @PaiseConverter() required Paise totalPaise,
    required String serviceName,
    required int durationMinutes,
    required String make,
    required String model,
    @VehicleClassConverter() required VehicleClass vehicleClass,
    String? color,
    String? customerNotes,
    String? line1,
    String? line2,
    String? parkingNotes,
    String? gateAccessNotes,
    String? registrationNo,
    @NullableLatLngConverter() LatLng? location,
    String? landmark,
    String? pincode,
    String? city,
  }) = _WasherJob;

  const WasherJob._();

  factory WasherJob.fromJson(Map<String, dynamic> json) =>
      _$WasherJobFromJson(json);

  /// Whether the view has released the doorstep to this washer yet.
  bool get hasFullAddress => line1 != null;

  /// The best address the washer is currently allowed to see.
  String get addressLabel {
    if (hasFullAddress) {
      return [
        line1,
        line2,
        landmark,
        city,
        pincode,
      ].whereType<String>().where((part) => part.isNotEmpty).join(', ');
    }
    return [
      landmark,
      city,
      pincode,
    ].whereType<String>().where((part) => part.isNotEmpty).join(', ');
  }

  String get vehicleLabel => '$make $model';

  /// Cash to collect on arrival, or nothing for an online booking.
  Paise get cashToCollect =>
      paymentMode == PaymentMode.cod ? totalPaise : Paise.zero;

  /// The step the washer is on, which drives the whole job screen.
  JobStep get step => jobStepFor(status);
}

/// The step a washer is on for a booking in [status].
///
/// A free function as well as a getter on [WasherJob] because the customer app
/// has to agree with it: the two steps that ask for a verification code are
/// exactly the two where the customer's tracking screen must show one. A test
/// pins the two together, and it should not have to build a whole job to ask.
JobStep jobStepFor(BookingStatus status) => switch (status) {
  BookingStatus.assigned => JobStep.travel,
  BookingStatus.washerEnRoute => JobStep.arrive,
  BookingStatus.washerArrived => JobStep.start,
  BookingStatus.inProgress => JobStep.work,
  _ => JobStep.done,
};

/// Where the washer is in a job. Mirrors the server's transitions rather than
/// tracking its own state, so a job resumed on another device picks up where
/// it was rather than where this device last remembered.
///
/// Carries no copy: a model shared by two apps and the ops console cannot
/// reach a string catalogue, so a label on it can only ever be English.
enum JobStep { travel, arrive, start, work, done }

/// A live offer, with the job it is for.
@freezed
abstract class JobOffer with _$JobOffer {
  const factory JobOffer({
    required String id,
    required String bookingId,
    required DateTime offeredAt,
    required DateTime expiresAt,
    required WasherJob job,
  }) = _JobOffer;

  const JobOffer._();

  /// How long is left, never negative.
  ///
  /// Computed against the server's expiry rather than a local countdown that
  /// started when the screen opened: a phone that was asleep for a minute must
  /// not show thirty seconds remaining on an offer that is already gone.
  Duration remaining({DateTime? now}) {
    final left = expiresAt.difference(now ?? DateTime.now().toUtc());
    return left.isNegative ? Duration.zero : left;
  }

  bool hasExpired({DateTime? now}) => remaining(now: now) == Duration.zero;
}

/// One line of the job's checklist.
@freezed
abstract class ChecklistEntry with _$ChecklistEntry {
  const factory ChecklistEntry({
    required String id,
    required String bookingId,
    required String labelSnapshot,
    required bool isMandatory,
    required bool isDone,
  }) = _ChecklistEntry;

  factory ChecklistEntry.fromJson(Map<String, dynamic> json) =>
      _$ChecklistEntryFromJson(json);
}

/// A photograph attached to a job.
@freezed
abstract class JobPhoto with _$JobPhoto {
  const factory JobPhoto({
    required String id,
    required String bookingId,
    @PhotoPhaseConverter() required PhotoPhase phase,
    @PhotoAngleConverter() required PhotoAngle angle,
    required String storagePath,
  }) = _JobPhoto;

  factory JobPhoto.fromJson(Map<String, dynamic> json) =>
      _$JobPhotoFromJson(json);
}
