// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'washer_job.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_WasherJob _$WasherJobFromJson(Map<String, dynamic> json) => _WasherJob(
  bookingId: json['booking_id'] as String,
  bookingCode: json['booking_code'] as String,
  status: const BookingStatusConverter().fromJson(json['status'] as String),
  scheduledStart: DateTime.parse(json['scheduled_start'] as String),
  scheduledEnd: DateTime.parse(json['scheduled_end'] as String),
  paymentMode: const PaymentModeConverter().fromJson(
    json['payment_mode'] as String,
  ),
  totalPaise: const PaiseConverter().fromJson(
    (json['total_paise'] as num).toInt(),
  ),
  serviceName: json['service_name'] as String,
  durationMinutes: (json['duration_minutes'] as num).toInt(),
  make: json['make'] as String,
  model: json['model'] as String,
  vehicleClass: const VehicleClassConverter().fromJson(
    json['vehicle_class'] as String,
  ),
  color: json['color'] as String?,
  customerNotes: json['customer_notes'] as String?,
  line1: json['line1'] as String?,
  line2: json['line2'] as String?,
  parkingNotes: json['parking_notes'] as String?,
  gateAccessNotes: json['gate_access_notes'] as String?,
  registrationNo: json['registration_no'] as String?,
  location: const NullableLatLngConverter().fromJson(
    json['location'] as Map<String, dynamic>?,
  ),
  landmark: json['landmark'] as String?,
  pincode: json['pincode'] as String?,
  city: json['city'] as String?,
);

Map<String, dynamic> _$WasherJobToJson(
  _WasherJob instance,
) => <String, dynamic>{
  'booking_id': instance.bookingId,
  'booking_code': instance.bookingCode,
  'status': const BookingStatusConverter().toJson(instance.status),
  'scheduled_start': instance.scheduledStart.toIso8601String(),
  'scheduled_end': instance.scheduledEnd.toIso8601String(),
  'payment_mode': const PaymentModeConverter().toJson(instance.paymentMode),
  'total_paise': const PaiseConverter().toJson(instance.totalPaise),
  'service_name': instance.serviceName,
  'duration_minutes': instance.durationMinutes,
  'make': instance.make,
  'model': instance.model,
  'vehicle_class': const VehicleClassConverter().toJson(instance.vehicleClass),
  'color': ?instance.color,
  'customer_notes': ?instance.customerNotes,
  'line1': ?instance.line1,
  'line2': ?instance.line2,
  'parking_notes': ?instance.parkingNotes,
  'gate_access_notes': ?instance.gateAccessNotes,
  'registration_no': ?instance.registrationNo,
  'location': ?const NullableLatLngConverter().toJson(instance.location),
  'landmark': ?instance.landmark,
  'pincode': ?instance.pincode,
  'city': ?instance.city,
};

_ChecklistEntry _$ChecklistEntryFromJson(Map<String, dynamic> json) =>
    _ChecklistEntry(
      id: json['id'] as String,
      bookingId: json['booking_id'] as String,
      labelSnapshot: json['label_snapshot'] as String,
      isMandatory: json['is_mandatory'] as bool,
      isDone: json['is_done'] as bool,
    );

Map<String, dynamic> _$ChecklistEntryToJson(_ChecklistEntry instance) =>
    <String, dynamic>{
      'id': instance.id,
      'booking_id': instance.bookingId,
      'label_snapshot': instance.labelSnapshot,
      'is_mandatory': instance.isMandatory,
      'is_done': instance.isDone,
    };

_JobPhoto _$JobPhotoFromJson(Map<String, dynamic> json) => _JobPhoto(
  id: json['id'] as String,
  bookingId: json['booking_id'] as String,
  phase: const PhotoPhaseConverter().fromJson(json['phase'] as String),
  angle: const PhotoAngleConverter().fromJson(json['angle'] as String),
  storagePath: json['storage_path'] as String,
);

Map<String, dynamic> _$JobPhotoToJson(_JobPhoto instance) => <String, dynamic>{
  'id': instance.id,
  'booking_id': instance.bookingId,
  'phase': const PhotoPhaseConverter().toJson(instance.phase),
  'angle': const PhotoAngleConverter().toJson(instance.angle),
  'storage_path': instance.storagePath,
};
