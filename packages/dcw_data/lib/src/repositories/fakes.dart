import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/src/converters/json_converters.dart';
import 'package:dcw_data/src/models/address.dart';
import 'package:dcw_data/src/models/profile.dart';
import 'package:dcw_data/src/models/vehicle.dart';
import 'package:dcw_data/src/repositories/address_repository.dart';
import 'package:dcw_data/src/repositories/profile_repository.dart';
import 'package:dcw_data/src/repositories/vehicle_repository.dart';

/// In-memory repositories for widget tests and for running the apps without a
/// backend.
///
/// Shipped in `lib/` rather than hidden in `test/` on purpose: both apps'
/// tests need them, and a package cannot import another package's test folder.
class FakeProfileRepository implements ProfileRepository {
  FakeProfileRepository({Profile? initial}) : _profile = initial;

  Profile? _profile;

  /// Fails the next call to any method. Per-method hooks below are more
  /// precise: a single shared hook gets consumed by whichever call happens
  /// first, which in practice is the provider's own fetch rather than the one
  /// the test meant to fail.
  DcwFailure? nextFailure;
  DcwFailure? nextFetchFailure;
  DcwFailure? nextCreateFailure;
  DcwFailure? nextUpdateFailure;

  DcwFailure? _take(DcwFailure? specific, void Function() clearSpecific) {
    if (specific != null) {
      clearSpecific();
      return specific;
    }
    final failure = nextFailure;
    nextFailure = null;
    return failure;
  }

  @override
  Future<Result<Profile?>> fetchMine() async {
    final failure = _take(nextFetchFailure, () => nextFetchFailure = null);
    if (failure != null) return Result.err(failure);
    return Result.ok(_profile);
  }

  @override
  Future<Result<Profile>> create({
    required String firebaseUid,
    required String phone,
    required String fullName,
    required UserRole role,
    String? email,
    String? referredByCode,
  }) async {
    final failure = _take(nextCreateFailure, () => nextCreateFailure = null);
    if (failure != null) return Result.err(failure);
    _profile = Profile(
      id: 'fake-profile-id',
      firebaseUid: firebaseUid,
      phone: phone,
      role: role,
      fullName: fullName,
      email: email,
    );
    return Result.ok(_profile!);
  }

  @override
  Future<Result<Profile>> updateMine({
    String? fullName,
    String? email,
    String? avatarUrl,
    String? locale,
  }) async {
    final failure = _take(nextUpdateFailure, () => nextUpdateFailure = null);
    if (failure != null) return Result.err(failure);
    if (_profile == null) {
      return const Result.err(NotFoundFailure('profile'));
    }
    _profile = _profile!.copyWith(
      fullName: fullName ?? _profile!.fullName,
      email: email ?? _profile!.email,
      avatarUrl: avatarUrl ?? _profile!.avatarUrl,
      locale: locale ?? _profile!.locale,
    );
    return Result.ok(_profile!);
  }
}

class FakeAddressRepository implements AddressRepository {
  FakeAddressRepository({List<Address>? initial}) : _addresses = [...?initial];

  final List<Address> _addresses;

  /// Fails exactly one call.
  DcwFailure? nextFailure;

  /// Fails every call until cleared. See [FakeVehicleRepository].
  DcwFailure? persistentFailure;

  /// The zone returned by [zoneFor]. Null means "we do not operate there",
  /// which is the case the funnel must handle.
  ServiceableZone? zone = const ServiceableZone(
    id: 'fake-zone',
    name: 'Bandra',
    travelFee: Paise(4900),
    surgeMultiplierBps: 10000,
  );

  DcwFailure? _takeFailure() {
    if (persistentFailure != null) return persistentFailure;
    final failure = nextFailure;
    nextFailure = null;
    return failure;
  }

  @override
  Future<Result<List<Address>>> list() async {
    final failure = _takeFailure();
    if (failure != null) return Result.err(failure);
    return Result.ok(List.unmodifiable(_addresses));
  }

  @override
  Future<Result<Address>> create(Address address) async {
    final failure = _takeFailure();
    if (failure != null) return Result.err(failure);
    _addresses.add(address);
    return Result.ok(address);
  }

  @override
  Future<Result<Address>> update(Address address) async {
    final failure = _takeFailure();
    if (failure != null) return Result.err(failure);
    final index = _addresses.indexWhere((a) => a.id == address.id);
    if (index == -1) return const Result.err(NotFoundFailure('address'));
    _addresses[index] = address;
    return Result.ok(address);
  }

  @override
  Future<Result<void>> softDelete(String id) async {
    _addresses.removeWhere((a) => a.id == id);
    return const Result.ok(null);
  }

  @override
  Future<Result<void>> makeDefault(String id) async {
    for (var i = 0; i < _addresses.length; i++) {
      _addresses[i] = _addresses[i].copyWith(isDefault: _addresses[i].id == id);
    }
    return const Result.ok(null);
  }

  @override
  Future<Result<ServiceableZone?>> zoneFor(LatLng point) async {
    final failure = _takeFailure();
    if (failure != null) return Result.err(failure);
    return Result.ok(zone);
  }
}

class FakeVehicleRepository implements VehicleRepository {
  FakeVehicleRepository({List<Vehicle>? initial}) : _vehicles = [...?initial];

  final List<Vehicle> _vehicles;

  /// Fails exactly one call. For testing a single failed action.
  DcwFailure? nextFailure;

  /// Fails every call until cleared. For testing an error *state*, which a
  /// one-shot failure cannot hold: any refetch — a session arriving, a
  /// provider invalidating — would consume it and the screen would recover
  /// before the assertion runs.
  DcwFailure? persistentFailure;

  DcwFailure? _takeFailure() {
    if (persistentFailure != null) return persistentFailure;
    final failure = nextFailure;
    nextFailure = null;
    return failure;
  }

  @override
  Future<Result<List<Vehicle>>> list() async {
    final failure = _takeFailure();
    if (failure != null) return Result.err(failure);
    return Result.ok(List.unmodifiable(_vehicles));
  }

  @override
  Future<Result<Vehicle>> create(Vehicle vehicle) async {
    final failure = _takeFailure();
    if (failure != null) return Result.err(failure);
    _vehicles.add(vehicle);
    return Result.ok(vehicle);
  }

  @override
  Future<Result<Vehicle>> update(Vehicle vehicle) async {
    final failure = _takeFailure();
    if (failure != null) return Result.err(failure);
    final index = _vehicles.indexWhere((v) => v.id == vehicle.id);
    if (index == -1) return const Result.err(NotFoundFailure('vehicle'));
    _vehicles[index] = vehicle;
    return Result.ok(vehicle);
  }

  @override
  Future<Result<void>> softDelete(String id) async {
    _vehicles.removeWhere((v) => v.id == id);
    return const Result.ok(null);
  }

  @override
  Future<Result<void>> makeDefault(String id) async {
    for (var i = 0; i < _vehicles.length; i++) {
      _vehicles[i] = _vehicles[i].copyWith(isDefault: _vehicles[i].id == id);
    }
    return const Result.ok(null);
  }
}
