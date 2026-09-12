import 'package:dcw_core/dcw_core.dart';
import 'package:test/test.dart';

void main() {
  group('construction and display', () {
    test('fromRupees converts to paise', () {
      expect(Paise.fromRupees(499).value, 49900);
      expect(Paise.fromRupees(0).value, 0);
    });

    test('splits into rupees and paise for display', () {
      const amount = Paise(12348);
      expect(amount.wholeRupees, 123);
      expect(amount.paiseRemainder, 48);
    });

    test(
      'negative amounts report magnitude plus a sign, not a signed split',
      () {
        // A discount line. Rendering must be "-₹0.01", never "-₹1.99".
        const discount = Paise(-1);
        expect(discount.isNegative, isTrue);
        expect(discount.wholeRupees, 0);
        expect(discount.paiseRemainder, 1);

        const bigger = Paise(-15000);
        expect(bigger.wholeRupees, 150);
        expect(bigger.paiseRemainder, 0);
      },
    );
  });

  group('half-up rounding via scaleBps', () {
    test('18% GST on the spec worked example', () {
      // ₹686.00 subtotal -> ₹123.48 GST
      expect(Paise.fromRupees(686).scaleBps(1800), const Paise(12348));
    });

    test('rounds a tie up, not to even', () {
      // 50 paise * 50% = 25.0 exactly -> no tie. Use a true .5 case:
      // 5 paise * 1000bps (10%) = 0.5 paise -> ties up to 1.
      expect(const Paise(5).scaleBps(1000), const Paise(1));
      // 15 paise * 1000bps = 1.5 -> 2 (banker's rounding would give 2 here too)
      expect(const Paise(15).scaleBps(1000), const Paise(2));
      // 25 paise * 1000bps = 2.5 -> 3. Banker's rounding would give 2.
      // This assertion is what distinguishes half-up from the original spec.
      expect(const Paise(25).scaleBps(1000), const Paise(3));
    });

    test('rounds below a tie down', () {
      // 24 paise * 1000bps = 2.4 -> 2
      expect(const Paise(24).scaleBps(1000), const Paise(2));
    });

    test('negative ties round toward positive infinity', () {
      // -25 paise * 1000bps = -2.5 -> -2 (half-up, not away from zero)
      expect(const Paise(-25).scaleBps(1000), const Paise(-2));
    });

    test('zero and identity scales', () {
      expect(Paise.zero.scaleBps(1800), Paise.zero);
      expect(const Paise(49900).scaleBps(10000), const Paise(49900));
      expect(const Paise(49900).scaleBps(0), Paise.zero);
    });

    test('no floating point drift on a value that breaks IEEE-754', () {
      // 49900 * 1.2 is 59880.000000000007 as a double.
      expect(const Paise(49900).scaleBps(12000), const Paise(59880));
    });

    test('large amounts stay exact', () {
      // ₹10,00,000 with 18% GST
      expect(Paise.fromRupees(1000000).scaleBps(1800), const Paise(18000000));
    });
  });

  group('surgeUplift', () {
    test('1.2x yields 20% of the base as uplift', () {
      // base+addons of ₹648 at 1.2x -> ₹129.60 uplift
      expect(Paise.fromRupees(648).surgeUplift(12000), const Paise(12960));
    });

    test('1.0x yields nothing', () {
      expect(Paise.fromRupees(648).surgeUplift(10000), Paise.zero);
    });

    test(
      'rejects a multiplier below 1.0x rather than silently discounting',
      () {
        expect(
          () => Paise.fromRupees(648).surgeUplift(9000),
          throwsA(isA<ArgumentError>()),
        );
      },
    );
  });

  group('cappedAt', () {
    test('caps a percentage discount at its ceiling', () {
      // FIRST50: 50% of ₹648 is ₹324, capped at ₹150.
      final raw = Paise.fromRupees(648).scaleBps(5000);
      expect(raw, Paise.fromRupees(324));
      expect(raw.cappedAt(Paise.fromRupees(150)), Paise.fromRupees(150));
    });

    test('leaves a discount below the ceiling untouched', () {
      expect(
        Paise.fromRupees(80).cappedAt(Paise.fromRupees(150)),
        Paise.fromRupees(80),
      );
    });
  });

  group('roundUpToRupeeAdjustment', () {
    test('returns the paise needed to reach the next rupee', () {
      // ₹809.48 needs 52 paise to reach ₹810
      expect(const Paise(80948).roundUpToRupeeAdjustment(), const Paise(52));
    });

    test('returns zero when already whole', () {
      expect(Paise.fromRupees(809).roundUpToRupeeAdjustment(), Paise.zero);
    });

    test('one paise over a rupee needs 99 to round up', () {
      expect(const Paise(80901).roundUpToRupeeAdjustment(), const Paise(99));
    });
  });

  group('sum and the total == sum(lines) invariant', () {
    test('sums without intermediate rounding', () {
      expect(
        Paise.sum([
          Paise.fromRupees(499),
          Paise.fromRupees(149),
          Paise.fromRupees(49),
        ]),
        Paise.fromRupees(697),
      );
    });

    test('empty sum is zero', () {
      expect(Paise.sum(const []), Paise.zero);
    });

    test('a full booking reconciles to the paisa', () {
      // Lines round individually; subtotal is their sum, never re-rounded.
      //
      // Reproduces the build spec's §4.2 worked example. Surge applies to
      // base + addons + travel, per the owner's call on D028.
      const base = Paise(49900); // Foam Wash (Sedan)  ₹499.00
      const addon = Paise(14900); // Interior Vacuum    ₹149.00
      const travel = Paise(4900); // Travel fee (Zone 3) ₹49.00
      final surge = Paise.sum([base, addon, travel]).surgeUplift(12000);
      final discount = -Paise.fromRupees(150);

      final lines = [base, addon, travel, surge, discount];
      final subtotal = Paise.sum(lines);
      final gst = subtotal.scaleBps(1800);
      final total = subtotal + gst;

      expect(surge, const Paise(13940)); // ₹139.40
      expect(subtotal, const Paise(68640)); // ₹686.40
      expect(gst, const Paise(12355)); // ₹123.552 -> ₹123.55
      expect(total, const Paise(80995)); // ₹809.95

      // The invariant the spec demands, holding by construction.
      expect(total, Paise.sum([...lines, gst]));

      // D007: the invoice rounds up to the whole rupee, and the adjustment
      // is shown as its own line rather than silently absorbed.
      final roundOff = total.roundUpToRupeeAdjustment();
      expect(roundOff, const Paise(5)); // ₹0.05
      expect(total + roundOff, Paise.fromRupees(810));
    });
  });

  group('arithmetic', () {
    test('adds, subtracts and negates', () {
      expect(
        Paise.fromRupees(499) + Paise.fromRupees(149),
        Paise.fromRupees(648),
      );
      expect(
        Paise.fromRupees(648) - Paise.fromRupees(150),
        Paise.fromRupees(498),
      );
      expect(-Paise.fromRupees(150), const Paise(-15000));
    });

    test('times multiplies by a whole count', () {
      expect(Paise.fromRupees(149).times(3), Paise.fromRupees(447));
      expect(Paise.fromRupees(149).times(0), Paise.zero);
    });

    test('compares', () {
      expect(Paise.fromRupees(499) > Paise.fromRupees(149), isTrue);
      expect(Paise.fromRupees(149) <= Paise.fromRupees(149), isTrue);
    });
  });

  group('floorDiv', () {
    test('floors toward negative infinity, unlike ~/', () {
      expect(floorDiv(-1, 100), -1);
      expect(floorDiv(1, 100), 0);
      expect(floorDiv(-100, 100), -1);
      expect(floorDiv(-101, 100), -2);
      // Dart's ~/ truncates toward zero and would give 0 and -1 here.
      expect(-1 ~/ 100, 0);
    });
  });
}
