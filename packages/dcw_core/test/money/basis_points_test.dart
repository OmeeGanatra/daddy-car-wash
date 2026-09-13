import 'package:dcw_core/dcw_core.dart';
import 'package:test/test.dart';

/// The two rates a customer reads off a price breakdown.
///
/// Bare numbers on purpose: the `%` and the `x` live in the string catalogue,
/// and the bug that put them here instead rendered "GST @18%%" on the last
/// screen before payment. See DECISIONS.md D134.
void main() {
  group('as a percentage', () {
    test('renders the GST rate the catalogue expects', () {
      expect(BasisPoints.asPercent(1800), '18');
    });

    test('carries no symbol of its own', () {
      expect(BasisPoints.asPercent(1800), isNot(contains('%')));
    });

    test('drops the fraction rather than showing 5.00%', () {
      // No GST slab in India has a fractional rate, and "18.00" in a caption
      // is noise beside a total that is already to the paisa.
      expect(BasisPoints.asPercent(500), '5');
      expect(BasisPoints.asPercent(1250), '13');
      expect(BasisPoints.asPercent(0), '0');
    });
  });

  group('as a multiplier', () {
    test('renders one decimal, because 1.5 and 1.0 must look alike', () {
      expect(BasisPoints.asMultiplier(15000), '1.5');
      expect(BasisPoints.asMultiplier(10000), '1.0');
      expect(BasisPoints.asMultiplier(12000), '1.2');
    });

    test('carries no symbol of its own', () {
      expect(BasisPoints.asMultiplier(15000), isNot(contains('x')));
    });

    test('rounds rather than truncating', () {
      expect(BasisPoints.asMultiplier(12550), '1.3');
    });
  });

  test('agrees with the arithmetic that charges the money', () {
    // The caption says 1.5x; surgeUplift must charge half again on top. A
    // caption that disagrees with the charge is the one a customer disputes.
    const subtotal = Paise(100000);
    expect(BasisPoints.asMultiplier(15000), '1.5');
    expect(subtotal.surgeUplift(15000), const Paise(50000));
  });
}
