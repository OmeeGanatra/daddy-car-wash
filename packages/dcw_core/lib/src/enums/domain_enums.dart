/// Enums mirroring Postgres enum types.
///
/// Each carries the exact `wireName` stored in the database. Adding a value
/// here without a migration — or the reverse — is a bug, and the pgTAP suite
/// asserts the two sets match.
library;

/// Shared parser. Throws rather than defaulting, because an unrecognised value
/// means this client is older than the schema and guessing would silently
/// mis-render real data.
T _fromWire<T>(
  List<T> values,
  String Function(T) wireOf,
  String input,
  String typeName,
) {
  for (final value in values) {
    if (wireOf(value) == input) return value;
  }
  throw ArgumentError.value(
    input,
    'wireName',
    'Unknown $typeName. This client is older than the database schema.',
  );
}

/// What kind of vehicle is being washed. Drives pricing.
enum VehicleClass {
  hatchback('hatchback'),
  sedan('sedan'),
  suv('suv'),
  luxury('luxury'),
  bike('bike');

  const VehicleClass(this.wireName);
  final String wireName;

  static VehicleClass fromWire(String w) =>
      _fromWire(values, (v) => v.wireName, w, 'VehicleClass');

  /// Two-wheelers are a different job entirely — different kit, different
  /// duration, and most car add-ons do not apply.
  bool get isTwoWheeler => this == VehicleClass.bike;
}

/// How the customer intends to pay.
enum PaymentMode {
  online('online'),
  cod('cod');

  const PaymentMode(this.wireName);
  final String wireName;

  static PaymentMode fromWire(String w) =>
      _fromWire(values, (v) => v.wireName, w, 'PaymentMode');
}

/// Where a booking's money currently stands.
enum PaymentStatus {
  pending('pending'),
  authorized('authorized'),
  paid('paid'),
  refunded('refunded'),
  partiallyRefunded('partially_refunded'),
  failed('failed');

  const PaymentStatus(this.wireName);
  final String wireName;

  static PaymentStatus fromWire(String w) =>
      _fromWire(values, (v) => v.wireName, w, 'PaymentStatus');

  /// Whether any money has actually been captured.
  bool get isSettled =>
      this == PaymentStatus.paid ||
      this == PaymentStatus.refunded ||
      this == PaymentStatus.partiallyRefunded;
}

/// Who someone is. One phone number maps to exactly one role — see D006.
enum UserRole {
  customer('customer'),
  washer('washer'),
  admin('admin');

  const UserRole(this.wireName);
  final String wireName;

  static UserRole fromWire(String w) =>
      _fromWire(values, (v) => v.wireName, w, 'UserRole');
}

/// How a washer is engaged, which decides who is the supplier of record and
/// therefore how GST, TCS and TDS apply. See D010.
enum SupplyModel {
  /// On payroll. Daddy Car Wash invoices the customer for the full value.
  employee('employee'),

  /// Independent. The washer supplies; the platform invoices commission and
  /// withholds TCS §52 and TDS §194-O.
  partner('partner');

  const SupplyModel(this.wireName);
  final String wireName;

  static SupplyModel fromWire(String w) =>
      _fromWire(values, (v) => v.wireName, w, 'SupplyModel');

  /// Whether the platform is the supplier of record for this model.
  bool get platformIsSupplier => this == SupplyModel.employee;
}

/// Where a washer is in their onboarding. Only [active] may take jobs.
enum WasherStatus {
  applied('applied'),
  underReview('under_review'),
  active('active'),
  paused('paused'),
  blocked('blocked');

  const WasherStatus(this.wireName);
  final String wireName;

  static WasherStatus fromWire(String w) =>
      _fromWire(values, (v) => v.wireName, w, 'WasherStatus');

  bool get canAcceptJobs => this == WasherStatus.active;
}

/// Which stage of the job a photo documents.
enum PhotoPhase {
  before('before'),
  after('after'),
  damage('damage');

  const PhotoPhase(this.wireName);
  final String wireName;

  static PhotoPhase fromWire(String w) =>
      _fromWire(values, (v) => v.wireName, w, 'PhotoPhase');
}

/// Which side of the vehicle a photo shows.
enum PhotoAngle {
  front('front'),
  rear('rear'),
  left('left'),
  right('right'),
  interior('interior'),
  other('other');

  const PhotoAngle(this.wireName);
  final String wireName;

  static PhotoAngle fromWire(String w) =>
      _fromWire(values, (v) => v.wireName, w, 'PhotoAngle');

  /// The four angles a washer must capture before a job can start and again
  /// before it can complete.
  static const Set<PhotoAngle> mandatory = {
    PhotoAngle.front,
    PhotoAngle.rear,
    PhotoAngle.left,
    PhotoAngle.right,
  };
}

/// Direction of a wallet ledger entry.
enum LedgerDirection {
  credit('credit'),
  debit('debit');

  const LedgerDirection(this.wireName);
  final String wireName;

  static LedgerDirection fromWire(String w) =>
      _fromWire(values, (v) => v.wireName, w, 'LedgerDirection');
}

/// How a coupon reduces the price.
enum CouponType {
  flat('flat'),
  percent('percent');

  const CouponType(this.wireName);
  final String wireName;

  static CouponType fromWire(String w) =>
      _fromWire(values, (v) => v.wireName, w, 'CouponType');
}

/// Where a washer's identity verification stands.
enum KycStatus {
  pending('pending'),
  submitted('submitted'),
  verified('verified'),
  rejected('rejected');

  const KycStatus(this.wireName);
  final String wireName;

  static KycStatus fromWire(String w) =>
      _fromWire(values, (v) => v.wireName, w, 'KycStatus');

  bool get isVerified => this == KycStatus.verified;
}
