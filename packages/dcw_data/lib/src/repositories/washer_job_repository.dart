import 'dart:typed_data';

import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/src/converters/json_converters.dart';
import 'package:dcw_data/src/models/washer_job.dart';
import 'package:dcw_data/src/repositories/error_mapping.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// The washer's side of a job.
///
/// Every state change is an RPC rather than an update, because every state
/// change has preconditions the server owns: whether the washer has arrived,
/// whether the photographs exist, whether the customer's code is right. A
/// repository that wrote `status` directly would be a repository that could
/// complete a job from a sofa.
abstract interface class WasherJobRepository {
  /// Offers currently open to this washer.
  Future<Result<List<JobOffer>>> openOffers();

  /// Takes the job. Fails if it lapsed or someone else was assigned first.
  Future<Result<void>> acceptOffer(String offerId);

  /// Passes the job to the next washer in the chain.
  Future<Result<void>> declineOffer(String offerId);

  /// Jobs assigned to this washer, soonest first.
  Future<Result<List<WasherJob>>> myJobs();

  /// One job.
  Future<Result<WasherJob>> jobById(String bookingId);

  /// Sets out for the address.
  Future<Result<void>> depart(String bookingId, {LatLng? at});

  /// Arrives at the address.
  Future<Result<void>> arrive(String bookingId, {LatLng? at});

  /// Starts the wash, with the code the customer read aloud.
  Future<Result<void>> startJob(String bookingId, String code);

  /// Finishes the wash, with the customer's completion code.
  Future<Result<void>> completeJob(String bookingId, String code);

  /// This job's checklist.
  Future<Result<List<ChecklistEntry>>> checklist(String bookingId);

  /// Ticks or unticks one line.
  Future<Result<void>> setChecklistItem(String itemId, {required bool isDone});

  /// Photographs already recorded against this job.
  Future<Result<List<JobPhoto>>> photos(String bookingId);

  /// Asks the platform to connect this washer to the customer.
  ///
  /// Returns nothing about who was called. The washer's app never receives
  /// the customer's number — that is the whole point, and a number it never
  /// holds is one it cannot cache, display or leak in a screenshot.
  Future<Result<void>> callCustomer(String bookingId);

  /// Uploads [bytes] and records the photograph against the job.
  ///
  /// Upload and record are one call because a file in storage that no row
  /// points at is invisible to every gate that depends on it — the washer
  /// would have taken the photo and still be told to take it.
  Future<Result<JobPhoto>> uploadPhoto({
    required String bookingId,
    required PhotoPhase phase,
    required PhotoAngle angle,
    required List<int> bytes,
    LatLng? at,
  });
}

class SupabaseWasherJobRepository implements WasherJobRepository {
  const SupabaseWasherJobRepository(this._client);

  final SupabaseClient _client;

  static const _bucket = 'job-photos';

  @override
  Future<Result<List<JobOffer>>> openOffers() => guard(() async {
    final rows = await _client
        .from('booking_offers')
        .select('id, booking_id, offered_at, expires_at')
        .eq('status', 'offered')
        .gt('expires_at', DateTime.now().toUtc().toIso8601String())
        .order('offered_at', ascending: true);

    if (rows.isEmpty) return const <JobOffer>[];

    // The job detail lives in a view that redacts by assignment state, so it
    // cannot be embedded in the offer query — it is a separate fetch keyed by
    // the booking ids we just learned about.
    final ids = rows.map((row) => row['booking_id']! as String).toList();
    final jobs = await _client
        .from('washer_job_v')
        .select()
        .inFilter('booking_id', ids);
    final byId = {
      for (final job in jobs)
        job['booking_id']! as String: WasherJob.fromJson(job),
    };

    return rows
        .where((row) => byId.containsKey(row['booking_id']))
        .map(
          (row) => JobOffer(
            id: row['id']! as String,
            bookingId: row['booking_id']! as String,
            offeredAt: DateTime.parse(row['offered_at']! as String).toUtc(),
            expiresAt: DateTime.parse(row['expires_at']! as String).toUtc(),
            job: byId[row['booking_id']]!,
          ),
        )
        .toList();
  });

  @override
  Future<Result<void>> acceptOffer(String offerId) => guard(() async {
    await _client.rpc<void>('accept_offer', params: {'p_offer_id': offerId});
  });

  @override
  Future<Result<void>> declineOffer(String offerId) => guard(() async {
    await _client.rpc<void>('decline_offer', params: {'p_offer_id': offerId});
  });

  @override
  Future<Result<List<WasherJob>>> myJobs() => guard(() async {
    final rows = await _client
        .from('washer_job_v')
        .select()
        .order('scheduled_start', ascending: true);
    return rows.map(WasherJob.fromJson).toList();
  });

  @override
  Future<Result<WasherJob>> jobById(String bookingId) => guard(() async {
    final row = await _client
        .from('washer_job_v')
        .select()
        .eq('booking_id', bookingId)
        .maybeSingle();
    if (row == null) throw const NotFoundFailure('job');
    return WasherJob.fromJson(row);
  });

  @override
  Future<Result<void>> depart(String bookingId, {LatLng? at}) =>
      guard(() async {
        await _client.rpc<void>(
          'washer_depart',
          params: {
            'p_booking_id': bookingId,
            if (at != null) 'p_lat': at.latitude,
            if (at != null) 'p_lng': at.longitude,
          },
        );
      });

  @override
  Future<Result<void>> arrive(String bookingId, {LatLng? at}) =>
      guard(() async {
        await _client.rpc<void>(
          'washer_arrive',
          params: {
            'p_booking_id': bookingId,
            if (at != null) 'p_lat': at.latitude,
            if (at != null) 'p_lng': at.longitude,
          },
        );
      });

  @override
  Future<Result<void>> startJob(String bookingId, String code) =>
      guard(() async {
        await _client.rpc<void>(
          'start_job',
          params: {
            'p_booking_id': bookingId,
            'p_code': code,
          },
        );
      });

  @override
  Future<Result<void>> completeJob(String bookingId, String code) =>
      guard(() async {
        await _client.rpc<void>(
          'complete_job',
          params: {
            'p_booking_id': bookingId,
            'p_code': code,
          },
        );
      });

  @override
  Future<Result<List<ChecklistEntry>>> checklist(String bookingId) =>
      guard(() async {
        final rows = await _client
            .from('booking_checklist')
            .select('id, booking_id, label_snapshot, is_mandatory, is_done')
            .eq('booking_id', bookingId)
            .order('created_at', ascending: true);
        return rows.map(ChecklistEntry.fromJson).toList();
      });

  @override
  Future<Result<void>> setChecklistItem(
    String itemId, {
    required bool isDone,
  }) => guard(() async {
    await _client.rpc<void>(
      'set_checklist_item',
      params: {
        'p_item_id': itemId,
        'p_is_done': isDone,
      },
    );
  });

  @override
  Future<Result<void>> callCustomer(String bookingId) => guard(() async {
    await _client.functions.invoke(
      'place-masked-call',
      body: {'booking_id': bookingId},
    );
  });

  @override
  Future<Result<List<JobPhoto>>> photos(String bookingId) => guard(() async {
    final rows = await _client
        .from('booking_photos')
        .select('id, booking_id, phase, angle, storage_path')
        .eq('booking_id', bookingId)
        .order('taken_at', ascending: true);
    return rows.map(JobPhoto.fromJson).toList();
  });

  @override
  Future<Result<JobPhoto>> uploadPhoto({
    required String bookingId,
    required PhotoPhase phase,
    required PhotoAngle angle,
    required List<int> bytes,
    LatLng? at,
  }) => guard(() async {
    // The prefix is not cosmetic: record_photo refuses a path outside this
    // booking's folder, so one job's photographs cannot be laundered into
    // another's evidence.
    final stamp = DateTime.now().toUtc().millisecondsSinceEpoch;
    final path =
        'bookings/$bookingId/${phase.wireName}/${angle.wireName}_$stamp.jpg';

    await _client.storage
        .from(_bucket)
        .uploadBinary(
          path,
          Uint8List.fromList(bytes),
          fileOptions: const FileOptions(contentType: 'image/jpeg'),
        );

    final result = await _client.rpc<Map<String, dynamic>>(
      'record_photo',
      params: {
        'p_booking_id': bookingId,
        'p_phase': phase.wireName,
        'p_angle': angle.wireName,
        'p_storage_path': path,
        if (at != null) 'p_lat': at.latitude,
        if (at != null) 'p_lng': at.longitude,
      },
    );

    return JobPhoto(
      id: result['id']! as String,
      bookingId: bookingId,
      phase: phase,
      angle: angle,
      storagePath: path,
    );
  });
}
