import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:flutter_test/flutter_test.dart';

WasherJob job({
  BookingStatus status = BookingStatus.assigned,
  String? line1,
  String? landmark = 'Near Shivaji Park',
  PaymentMode mode = PaymentMode.online,
}) => WasherJob(
  bookingId: 'b1',
  bookingCode: 'DCW-2609-0001',
  status: status,
  scheduledStart: DateTime.utc(2026, 9, 20, 4, 30),
  scheduledEnd: DateTime.utc(2026, 9, 20, 5, 30),
  paymentMode: mode,
  totalPaise: const Paise(123600),
  serviceName: 'Premium Wash',
  durationMinutes: 60,
  make: 'Honda',
  model: 'City',
  vehicleClass: VehicleClass.sedan,
  line1: line1,
  landmark: landmark,
  city: 'Mumbai',
  pincode: '400050',
);

void main() {
  group('WasherJob address redaction', () {
    test('an unassigned job shows the neighbourhood, never the door', () {
      final j = job();
      expect(j.hasFullAddress, isFalse);
      expect(j.addressLabel, 'Near Shivaji Park, Mumbai, 400050');
      expect(j.addressLabel, isNot(contains('Flat')));
    });

    test('an assigned job shows the full address', () {
      final j = job(line1: 'Flat 4B, Sea View');
      expect(j.hasFullAddress, isTrue);
      expect(j.addressLabel, startsWith('Flat 4B, Sea View'));
    });

    test('a missing landmark does not leave stray punctuation', () {
      expect(job(landmark: null).addressLabel, 'Mumbai, 400050');
    });
  });

  group('WasherJob', () {
    test('step follows the server status, not local memory', () {
      expect(job().step, JobStep.travel);
      expect(job(status: BookingStatus.washerEnRoute).step, JobStep.arrive);
      expect(job(status: BookingStatus.washerArrived).step, JobStep.start);
      expect(job(status: BookingStatus.inProgress).step, JobStep.work);
      expect(job(status: BookingStatus.completed).step, JobStep.done);
    });

    test('cash to collect is zero unless the booking is COD', () {
      expect(job().cashToCollect, Paise.zero);
      expect(job(mode: PaymentMode.cod).cashToCollect, const Paise(123600));
    });

    test('parses the wire shape the view returns', () {
      final parsed = WasherJob.fromJson({
        'booking_id': 'b1',
        'booking_code': 'DCW-2609-0001',
        'status': 'washer_en_route',
        'scheduled_start': '2026-09-20T04:30:00Z',
        'scheduled_end': '2026-09-20T05:30:00Z',
        'payment_mode': 'cod',
        'total_paise': 123600,
        'service_name': 'Premium Wash',
        'duration_minutes': 60,
        'make': 'Honda',
        'model': 'City',
        'vehicle_class': 'sedan',
        'line1': null,
        'location': null,
        'landmark': 'Near Shivaji Park',
        'city': 'Mumbai',
        'pincode': '400050',
      });

      expect(parsed.status, BookingStatus.washerEnRoute);
      expect(parsed.totalPaise, const Paise(123600));
      // A redacted point must parse as absent rather than throwing: the view
      // returns null for it until the washer is assigned.
      expect(parsed.location, isNull);
    });
  });

  group('JobOffer', () {
    final expires = DateTime.utc(2026, 9, 20, 4, 0, 45);

    JobOffer offer() => JobOffer(
      id: 'o1',
      bookingId: 'b1',
      offeredAt: DateTime.utc(2026, 9, 20, 4),
      expiresAt: expires,
      job: job(),
    );

    test('counts down against the server expiry, not a local timer', () {
      expect(
        offer().remaining(now: DateTime.utc(2026, 9, 20, 4, 0, 20)),
        const Duration(seconds: 25),
      );
    });

    test('never reports negative time on a phone that was asleep', () {
      final late = DateTime.utc(2026, 9, 20, 4, 5);
      expect(offer().remaining(now: late), Duration.zero);
      expect(offer().hasExpired(now: late), isTrue);
    });

    test('is live right up to the instant it expires', () {
      expect(
        offer().hasExpired(now: expires.subtract(const Duration(seconds: 1))),
        isFalse,
      );
      expect(offer().hasExpired(now: expires), isTrue);
    });
  });
}
