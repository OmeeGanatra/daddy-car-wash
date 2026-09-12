import 'package:meta/meta.dart';

/// An amount of Indian currency, stored as whole **paise**.
///
/// Money is never a `double` and never rupees. This is an extension type
/// over [int], so it costs nothing at runtime while making it a compile-time
/// error to pass a raw count of paise where rupees are expected, or the
/// reverse.
///
/// All arithmetic is integer arithmetic. Rates (GST, surge, percentage coupons)
/// are expressed in **basis points** rather than as doubles precisely so that
/// no step in a price calculation touches floating point — `49900 * 1.2` is
/// `59880.000000000007` in IEEE-754, and a booking total assembled from values
/// like that will not reconcile against its own line items.
///
/// Rounding is **half-up** (ties go toward positive infinity), matching Indian
/// commercial convention. See DECISIONS.md D007.
extension type const Paise(int value) implements Object {
  /// Constructs from whole rupees.
  factory Paise.fromRupees(int rupees) => Paise(rupees * 100);

  /// Sums [amounts] without any intermediate rounding.
  ///
  /// A subtotal is always the sum of already-rounded lines and is never itself
  /// re-rounded; that is what makes `total == sum(lines)` hold by
  /// construction.
  factory Paise.sum(Iterable<Paise> amounts) =>
      Paise(amounts.fold(0, (acc, a) => acc + a.value));

  /// Zero.
  static const Paise zero = Paise(0);

  /// Whole-rupee part of the **magnitude**. For display only — never compute
  /// with this, and read the sign from [isNegative] rather than from here.
  ///
  /// Magnitude rather than signed value because discount lines are negative:
  /// a signed `_floorDiv(-1, 100)` yields -1 rupee and 99 paise, which would
  /// render "-₹1.99" for what is actually one paise off.
  int get wholeRupees => value.abs() ~/ 100;

  /// Paise remainder of the magnitude, 0-99. For display only.
  int get paiseRemainder => value.abs() % 100;

  bool get isZero => value == 0;
  bool get isNegative => value < 0;
  bool get isPositive => value > 0;

  Paise operator +(Paise other) => Paise(value + other.value);
  Paise operator -(Paise other) => Paise(value - other.value);
  Paise operator -() => Paise(-value);

  bool operator <(Paise other) => value < other.value;
  bool operator <=(Paise other) => value <= other.value;
  bool operator >(Paise other) => value > other.value;
  bool operator >=(Paise other) => value >= other.value;

  /// Multiplies by a whole count, e.g. three of the same add-on.
  Paise times(int count) => Paise(value * count);

  /// This amount scaled by [bps] basis points, rounded half-up.
  ///
  /// 1 basis point = 0.01%. So 18% GST is `1800`, and a 50% coupon is `5000`.
  ///
  /// ```dart
  /// Paise.fromRupees(686).scaleBps(1800); // ₹123.48 -> 12348 paise
  /// ```
  Paise scaleBps(int bps) => Paise(_halfUpDiv(value * bps, 10000));

  /// The *uplift* produced by a surge multiplier expressed in basis points,
  /// where 10000 bps is 1.0x. A 1.2x surge is `12000` and yields 20% of this
  /// amount — the extra charged, not the surged total.
  ///
  /// Throws [ArgumentError] if [multiplierBps] is below 1.0x, since a surge
  /// must never silently discount.
  Paise surgeUplift(int multiplierBps) {
    if (multiplierBps < 10000) {
      throw ArgumentError.value(
        multiplierBps,
        'multiplierBps',
        'Surge multiplier must be >= 10000 bps (1.0x); '
            'discounts are applied as coupons, not negative surge',
      );
    }
    return scaleBps(multiplierBps - 10000);
  }

  /// Caps this amount at [ceiling]. Used for a percentage coupon's
  /// `max_discount_paise`.
  Paise cappedAt(Paise ceiling) => value <= ceiling.value ? this : ceiling;

  /// Rounds **up** to the next whole rupee, returning the rounding adjustment
  /// to show as a "Round Off" line on a GST invoice.
  ///
  /// Returns the adjustment, not the rounded total, so the caller must add it
  /// explicitly — an invoice that silently gains paise is an audit problem.
  /// See DECISIONS.md D007.
  Paise roundUpToRupeeAdjustment() {
    final remainder = value - _floorDiv(value, 100) * 100;
    return remainder == 0 ? Paise.zero : Paise(100 - remainder);
  }
}

/// Floor division. Dart's `~/` truncates toward zero, which rounds negative
/// values the wrong way for money.
@visibleForTesting
int floorDiv(int a, int b) => _floorDiv(a, b);

int _floorDiv(int a, int b) {
  final q = a ~/ b;
  return (a % b != 0 && (a < 0) != (b < 0)) ? q - 1 : q;
}

/// Divides half-up: ties round toward positive infinity.
int _halfUpDiv(int numerator, int denominator) =>
    _floorDiv(2 * numerator + denominator, 2 * denominator);
