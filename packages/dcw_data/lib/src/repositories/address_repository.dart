import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/src/converters/json_converters.dart';
import 'package:dcw_data/src/models/address.dart';
import 'package:dcw_data/src/repositories/error_mapping.dart';
import 'package:meta/meta.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

abstract interface class AddressRepository {
  Future<Result<List<Address>>> list();
  Future<Result<Address>> create(Address address);
  Future<Result<Address>> update(Address address);
  Future<Result<void>> softDelete(String id);
  Future<Result<void>> makeDefault(String id);

  /// The serviceable zone containing [point], or null if we do not operate
  /// there.
  ///
  /// Answered by the server, never by shipping zone polygons to the client —
  /// a patched client could otherwise decide for itself that it is in range.
  Future<Result<ServiceableZone?>> zoneFor(LatLng point);
}

class SupabaseAddressRepository implements AddressRepository {
  const SupabaseAddressRepository(this._client);

  final SupabaseClient _client;

  /// Reads go through `addresses_v`, which projects the PostGIS point as
  /// GeoJSON. PostgREST would otherwise return WKB hex, which the client would
  /// have to decode by hand.
  static const _view = 'addresses_v';

  @override
  Future<Result<List<Address>>> list() => guard(() async {
    final rows = await _client
        .from(_view)
        .select()
        .order('is_default', ascending: false)
        .order('created_at', ascending: true);
    return rows.map(Address.fromJson).toList();
  });

  @override
  Future<Result<Address>> create(Address address) => guard(() async {
    final row = await _client
        .from('addresses')
        .insert(_toRow(address))
        .select('id')
        .single();
    return _readOne(row['id'] as String);
  });

  @override
  Future<Result<Address>> update(Address address) => guard(() async {
    // Writes go to the base table; the row is re-read through the view so the
    // point comes back as GeoJSON rather than WKB.
    await _client
        .from('addresses')
        .update(_toRow(address))
        .eq('id', address.id);
    return _readOne(address.id);
  });

  @override
  Future<Result<void>> softDelete(String id) => guard(() async {
    await _client
        .from('addresses')
        .update({'deleted_at': DateTime.now().toUtc().toIso8601String()})
        .eq('id', id);
  });

  @override
  Future<Result<void>> makeDefault(String id) => guard(() async {
    // Clearing the old default first: the partial unique index permits
    // exactly one per user, so setting before clearing would be rejected.
    await _client
        .from('addresses')
        .update({'is_default': false})
        .eq('is_default', true);
    await _client.from('addresses').update({'is_default': true}).eq('id', id);
  });

  @override
  Future<Result<ServiceableZone?>> zoneFor(LatLng point) => guard(() async {
    final rows = await _client.rpc<List<dynamic>>(
      'zone_for_point',
      params: {'lng': point.longitude, 'lat': point.latitude},
    );
    if (rows.isEmpty) return null;
    return ServiceableZone.fromJson(rows.first as Map<String, dynamic>);
  });

  /// Re-reads through the view so a written row comes back with its point as
  /// GeoJSON rather than WKB.
  Future<Address> _readOne(String id) async {
    final row = await _client.from(_view).select().eq('id', id).single();
    return Address.fromJson(row);
  }

  Map<String, dynamic> _toRow(Address address) {
    final lng = address.location.longitude;
    final lat = address.location.latitude;
    return {
      'label': address.label,
      'line1': address.line1,
      'line2': address.line2,
      'landmark': address.landmark,
      'city': address.city,
      'state': address.state,
      'pincode': address.pincode,
      'parking_notes': address.parkingNotes,
      'gate_access_notes': address.gateAccessNotes,
      // EWKT, which PostGIS accepts directly for a geography column.
      'location': 'SRID=4326;POINT($lng $lat)',
    };
  }
}

/// The zone a point falls in, with the pricing inputs that depend on it.
@immutable
class ServiceableZone {
  const ServiceableZone({
    required this.id,
    required this.name,
    required this.travelFee,
    required this.surgeMultiplierBps,
  });

  factory ServiceableZone.fromJson(Map<String, dynamic> json) =>
      ServiceableZone(
        id: json['zone_id'] as String,
        name: json['zone_name'] as String,
        travelFee: Paise(json['travel_fee_paise'] as int),
        surgeMultiplierBps: json['surge_multiplier_bps'] as int,
      );

  final String id;
  final String name;
  final Paise travelFee;

  /// 10000 bps is 1.0x. Integer, so surge never introduces float drift into a
  /// price — the same discipline the database and dcw_core use.
  final int surgeMultiplierBps;

  /// Whether this zone is currently charging above base rate.
  bool get isSurging => surgeMultiplierBps > 10000;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is ServiceableZone && other.id == id);

  @override
  int get hashCode => id.hashCode;
}
