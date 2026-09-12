import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/src/models/vehicle.dart';
import 'package:dcw_data/src/repositories/error_mapping.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

abstract interface class VehicleRepository {
  Future<Result<List<Vehicle>>> list();
  Future<Result<Vehicle>> create(Vehicle vehicle);
  Future<Result<Vehicle>> update(Vehicle vehicle);
  Future<Result<void>> softDelete(String id);
  Future<Result<void>> makeDefault(String id);
}

class SupabaseVehicleRepository implements VehicleRepository {
  const SupabaseVehicleRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<Result<List<Vehicle>>> list() => guard(() async {
    final rows = await _client
        .from('vehicles')
        .select()
        .order('is_default', ascending: false)
        .order('created_at', ascending: true);
    return rows.map(Vehicle.fromJson).toList();
  });

  @override
  Future<Result<Vehicle>> create(Vehicle vehicle) => guard(() async {
    final row = await _client
        .from('vehicles')
        .insert(_toRow(vehicle))
        .select()
        .single();
    return Vehicle.fromJson(row);
  });

  @override
  Future<Result<Vehicle>> update(Vehicle vehicle) => guard(() async {
    final row = await _client
        .from('vehicles')
        .update(_toRow(vehicle))
        .eq('id', vehicle.id)
        .select()
        .single();
    return Vehicle.fromJson(row);
  });

  @override
  Future<Result<void>> softDelete(String id) => guard(() async {
    await _client
        .from('vehicles')
        .update({'deleted_at': DateTime.now().toUtc().toIso8601String()})
        .eq('id', id);
  });

  @override
  Future<Result<void>> makeDefault(String id) => guard(() async {
    await _client
        .from('vehicles')
        .update({'is_default': false})
        .eq('is_default', true);
    await _client.from('vehicles').update({'is_default': true}).eq('id', id);
  });

  Map<String, dynamic> _toRow(Vehicle vehicle) => {
    'make': vehicle.make,
    'model': vehicle.model,
    'year': vehicle.year,
    'color': vehicle.color,
    // Normalised by Validators before it reaches here, so the database
    // CHECK and the client agree on what a plate looks like.
    'registration_no': vehicle.registrationNo,
    'vehicle_class': vehicle.vehicleClass.wireName,
    'photo_url': vehicle.photoUrl,
  };
}
