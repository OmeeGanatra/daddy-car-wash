import 'package:dcw_core/dcw_core.dart';
import 'package:test/test.dart';

void main() {
  /// Every enum that mirrors a Postgres type, with its parser.
  final mirrored =
      <
        String,
        (List<Object>, String Function(Object), Object Function(String))
      >{
        'VehicleClass': (
          VehicleClass.values,
          (v) => (v as VehicleClass).wireName,
          VehicleClass.fromWire,
        ),
        'PaymentMode': (
          PaymentMode.values,
          (v) => (v as PaymentMode).wireName,
          PaymentMode.fromWire,
        ),
        'PaymentStatus': (
          PaymentStatus.values,
          (v) => (v as PaymentStatus).wireName,
          PaymentStatus.fromWire,
        ),
        'UserRole': (
          UserRole.values,
          (v) => (v as UserRole).wireName,
          UserRole.fromWire,
        ),
        'SupplyModel': (
          SupplyModel.values,
          (v) => (v as SupplyModel).wireName,
          SupplyModel.fromWire,
        ),
        'WasherStatus': (
          WasherStatus.values,
          (v) => (v as WasherStatus).wireName,
          WasherStatus.fromWire,
        ),
        'PhotoPhase': (
          PhotoPhase.values,
          (v) => (v as PhotoPhase).wireName,
          PhotoPhase.fromWire,
        ),
        'PhotoAngle': (
          PhotoAngle.values,
          (v) => (v as PhotoAngle).wireName,
          PhotoAngle.fromWire,
        ),
        'LedgerDirection': (
          LedgerDirection.values,
          (v) => (v as LedgerDirection).wireName,
          LedgerDirection.fromWire,
        ),
        'CouponType': (
          CouponType.values,
          (v) => (v as CouponType).wireName,
          CouponType.fromWire,
        ),
      };

  group('every mirrored enum', () {
    mirrored.forEach((name, spec) {
      final (values, wireOf, fromWire) = spec;

      test('$name round-trips through its wire representation', () {
        for (final value in values) {
          expect(fromWire(wireOf(value)), value);
        }
      });

      test('$name has unique wire names', () {
        final names = values.map(wireOf).toSet();
        expect(names, hasLength(values.length));
      });

      test('$name wire names are snake_case', () {
        for (final value in values) {
          expect(
            RegExp(r'^[a-z][a-z0-9_]*$').hasMatch(wireOf(value)),
            isTrue,
            reason: '${wireOf(value)} is not snake_case',
          );
        }
      });

      test('$name rejects an unknown value rather than defaulting', () {
        expect(
          () => fromWire('not_a_real_value'),
          throwsA(isA<ArgumentError>()),
        );
      });
    });
  });

  group('domain helpers', () {
    test('only bikes are two-wheelers', () {
      expect(VehicleClass.bike.isTwoWheeler, isTrue);
      for (final v in VehicleClass.values.where(
        (v) => v != VehicleClass.bike,
      )) {
        expect(v.isTwoWheeler, isFalse);
      }
    });

    test('only an active washer may accept jobs', () {
      expect(WasherStatus.active.canAcceptJobs, isTrue);
      for (final s in WasherStatus.values.where(
        (s) => s != WasherStatus.active,
      )) {
        expect(s.canAcceptJobs, isFalse, reason: '${s.wireName} must not work');
      }
    });

    test('settled payment states are those where money actually moved', () {
      expect(PaymentStatus.paid.isSettled, isTrue);
      expect(PaymentStatus.refunded.isSettled, isTrue);
      expect(PaymentStatus.partiallyRefunded.isSettled, isTrue);
      expect(PaymentStatus.pending.isSettled, isFalse);
      expect(PaymentStatus.authorized.isSettled, isFalse);
      expect(PaymentStatus.failed.isSettled, isFalse);
    });

    test('the platform is supplier of record only for employees (D010)', () {
      expect(SupplyModel.employee.platformIsSupplier, isTrue);
      expect(SupplyModel.partner.platformIsSupplier, isFalse);
    });

    test('four mandatory photo angles, excluding interior and other', () {
      expect(PhotoAngle.mandatory, hasLength(4));
      expect(PhotoAngle.mandatory.contains(PhotoAngle.interior), isFalse);
      expect(PhotoAngle.mandatory.contains(PhotoAngle.other), isFalse);
    });
  });
}
