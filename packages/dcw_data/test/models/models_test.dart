import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('LatLng', () {
    test('reads GeoJSON longitude-first', () {
      // GeoJSON orders [longitude, latitude] — the opposite of how every
      // mapping API in the app names them. Getting this backwards puts a
      // Mumbai address in the Arabian Sea.
      final point = LatLng.fromGeoJson(const {
        'type': 'Point',
        'coordinates': [72.85, 19.05],
      });
      expect(point.longitude, 72.85);
      expect(point.latitude, 19.05);
    });

    test('writes GeoJSON longitude-first', () {
      const point = LatLng(latitude: 19.05, longitude: 72.85);
      expect(point.toGeoJson()['coordinates'], [72.85, 19.05]);
    });

    test('round-trips', () {
      const original = LatLng(latitude: 19.076, longitude: 72.8777);
      expect(LatLng.fromGeoJson(original.toGeoJson()), original);
    });

    test('handles integer coordinates from Postgres', () {
      // PostgREST can hand back a whole number without a decimal point.
      final point = LatLng.fromGeoJson(const {
        'type': 'Point',
        'coordinates': [73, 19],
      });
      expect(point.longitude, 73.0);
      expect(point.latitude, 19.0);
    });
  });

  group('Profile', () {
    Map<String, dynamic> json() => {
      'id': 'c0ffee00-0000-4000-8000-000000000001',
      'firebase_uid': 'fb_asha_0000000000000000',
      'phone': '+919876543210',
      'role': 'customer',
      'full_name': 'Asha Menon',
      'locale': 'en_IN',
    };

    test('parses snake_case columns into camelCase fields', () {
      final profile = Profile.fromJson(json());
      expect(profile.firebaseUid, 'fb_asha_0000000000000000');
      expect(profile.fullName, 'Asha Menon');
      expect(profile.role, UserRole.customer);
    });

    test('round-trips through JSON', () {
      final profile = Profile.fromJson(json());
      expect(Profile.fromJson(profile.toJson()), profile);
    });

    test('rejects an unknown role rather than defaulting', () {
      // An unrecognised role means this client is older than the schema.
      // Guessing would be worse than failing.
      expect(
        () => Profile.fromJson({...json(), 'role': 'superuser'}),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('is incomplete without a usable name', () {
      expect(Profile.fromJson(json()).isComplete, isTrue);
      expect(
        Profile.fromJson({...json(), 'full_name': null}).isComplete,
        isFalse,
      );
      expect(
        Profile.fromJson({...json(), 'full_name': ' '}).isComplete,
        isFalse,
      );
    });

    test('masks the phone number for logs', () {
      expect(Profile.fromJson(json()).maskedPhone, '+91*****43210');
    });
  });

  group('Address', () {
    Map<String, dynamic> json() => {
      'id': 'a0000000-0000-4000-8000-000000000001',
      'user_id': 'c0ffee00-0000-4000-8000-000000000001',
      'line1': '12 Hill Road',
      'line2': 'Flat 4B',
      'landmark': 'Mehboob Studio',
      'city': 'Mumbai',
      'state': 'Maharashtra',
      'pincode': '400050',
      'location': {
        'type': 'Point',
        'coordinates': [72.8264, 19.0544],
      },
      'parking_notes': 'Basement 2, pillar 14',
      'is_default': true,
    };

    test('parses a PostGIS point', () {
      final address = Address.fromJson(json());
      expect(address.location.latitude, 19.0544);
      expect(address.location.longitude, 72.8264);
    });

    test('renders a single summary line', () {
      // The word for "near" is passed in: this package is shared and has no
      // catalogue, and Hindi puts its equivalent after the landmark rather
      // than before it. See DECISIONS.md D116.
      expect(
        Address.fromJson(json()).singleLine((l) => 'near $l'),
        '12 Hill Road, Flat 4B, near Mehboob Studio, Mumbai, 400050',
      );
    });

    test('the landmark is placed by the caller, not by this package', () {
      expect(
        Address.fromJson(json()).singleLine((l) => '$l के पास'),
        contains('Mehboob Studio के पास'),
      );
    });

    test('approximateArea withholds the street address', () {
      // What a washer sees before accepting. The server enforces the same
      // restriction through washer_job_v; this is the client mirroring it.
      final area = Address.fromJson(json()).approximateArea;
      expect(area, 'Mehboob Studio, Mumbai, 400050');
      expect(area, isNot(contains('Hill Road')));
      expect(area, isNot(contains('pillar 14')));
    });

    test('summary line copes with missing optional parts', () {
      final sparse = Address.fromJson({
        ...json(),
        'line2': null,
        'landmark': null,
      });
      // No landmark, so the caller's formatter is never asked for one.
      expect(
        sparse.singleLine((l) => fail('formatter called for $l')),
        '12 Hill Road, Mumbai, 400050',
      );
    });
  });

  group('Vehicle', () {
    Map<String, dynamic> json() => {
      'id': 'f0000000-0000-4000-8000-000000000001',
      'user_id': 'c0ffee00-0000-4000-8000-000000000001',
      'make': 'Honda',
      'model': 'City',
      'registration_no': 'MH12AB1234',
      'vehicle_class': 'sedan',
      'year': 2021,
      'color': 'White',
    };

    test('parses the vehicle class', () {
      expect(Vehicle.fromJson(json()).vehicleClass, VehicleClass.sedan);
    });

    test('formats the plate the way it is written on the car', () {
      expect(Vehicle.fromJson(json()).formattedRegistration, 'MH 12 AB 1234');
    });

    test('leaves an unexpectedly short plate alone', () {
      expect(
        Vehicle.fromJson({
          ...json(),
          'registration_no': 'MH1A1',
        }).formattedRegistration,
        'MH1A1',
      );
    });

    test('displays the year only when known', () {
      expect(Vehicle.fromJson(json()).displayName, 'Honda City (2021)');
      expect(
        Vehicle.fromJson({...json(), 'year': null}).displayName,
        'Honda City',
      );
    });

    test('masks the plate for logs', () {
      expect(Vehicle.fromJson(json()).maskedRegistration, 'MH12**1234');
    });

    test('round-trips through JSON', () {
      final vehicle = Vehicle.fromJson(json());
      expect(Vehicle.fromJson(vehicle.toJson()), vehicle);
    });
  });
}
