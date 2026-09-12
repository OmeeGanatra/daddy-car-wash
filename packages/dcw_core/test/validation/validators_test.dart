import 'package:dcw_core/dcw_core.dart';
import 'package:test/test.dart';

void main() {
  group('indianPhone', () {
    test('accepts the forms people actually type', () {
      const expected = '+919876543210';
      for (final input in [
        '9876543210',
        '+919876543210',
        '919876543210',
        '09876543210',
        '+91 98765 43210',
        '98765-43210',
        '+91-98765-43210',
        '(98765) 43210',
      ]) {
        expect(
          Validators.indianPhone(input).valueOrNull,
          expected,
          reason: 'failed to normalise "$input"',
        );
      }
    });

    test('accepts every valid leading digit', () {
      for (final lead in ['6', '7', '8', '9']) {
        expect(Validators.indianPhone('${lead}876543210').isOk, isTrue);
      }
    });

    test('rejects landline-style leading digits', () {
      for (final lead in ['0', '1', '2', '3', '4', '5']) {
        expect(
          Validators.indianPhone('${lead}12345678').isErr,
          isTrue,
          reason: '$lead should not start a mobile number',
        );
      }
    });

    test('rejects wrong lengths', () {
      expect(Validators.indianPhone('987654321').isErr, isTrue);
      expect(Validators.indianPhone('98765432101').isErr, isTrue);
    });

    test('rejects empty and null', () {
      expect(Validators.indianPhone(null).isErr, isTrue);
      expect(Validators.indianPhone('').isErr, isTrue);
      expect(Validators.indianPhone('   ').isErr, isTrue);
    });

    test('attaches the failure to the phone field', () {
      final failure = Validators.indianPhone('nope').failureOrNull;
      expect(failure, isA<ValidationFailure>());
      expect((failure! as ValidationFailure).field, 'phone');
    });
  });

  group('pincode', () {
    test('accepts six digits not starting with zero', () {
      expect(Validators.pincode('400080').valueOrNull, '400080');
      expect(Validators.pincode('110001').valueOrNull, '110001');
      expect(Validators.pincode('400 080').valueOrNull, '400080');
    });

    test('rejects a leading zero, wrong length and non-digits', () {
      expect(Validators.pincode('040008').isErr, isTrue);
      expect(Validators.pincode('40008').isErr, isTrue);
      expect(Validators.pincode('4000801').isErr, isTrue);
      expect(Validators.pincode('4000AB').isErr, isTrue);
      expect(Validators.pincode(null).isErr, isTrue);
    });
  });

  group('registrationNumber', () {
    test('accepts standard state plates and normalises them', () {
      expect(
        Validators.registrationNumber('MH12AB1234').valueOrNull,
        'MH12AB1234',
      );
      expect(
        Validators.registrationNumber('mh 12 ab 1234').valueOrNull,
        'MH12AB1234',
      );
      expect(
        Validators.registrationNumber('MH-12-AB-1234').valueOrNull,
        'MH12AB1234',
      );
      expect(
        Validators.registrationNumber('DL8CAF5031').valueOrNull,
        'DL8CAF5031',
      );
      expect(
        Validators.registrationNumber('KA01A1234').valueOrNull,
        'KA01A1234',
      );
    });

    test('accepts the Bharat series', () {
      expect(
        Validators.registrationNumber('22BH1234A').valueOrNull,
        '22BH1234A',
      );
      expect(
        Validators.registrationNumber('21 BH 5678 AB').valueOrNull,
        '21BH5678AB',
      );
    });

    test('rejects malformed plates', () {
      for (final bad in ['', 'ABCD', '1234', 'MH12AB12', 'MHAB1234', '12345']) {
        expect(
          Validators.registrationNumber(bad).isErr,
          isTrue,
          reason: '"$bad" should be rejected',
        );
      }
    });
  });

  group('fullName', () {
    test('accepts real names and trims', () {
      expect(Validators.fullName('  Asha Menon ').valueOrNull, 'Asha Menon');
      expect(Validators.fullName('Vikram').valueOrNull, 'Vikram');
    });

    test('rejects too-short names and names containing digits', () {
      expect(Validators.fullName('A').isErr, isTrue);
      expect(Validators.fullName('').isErr, isTrue);
      expect(Validators.fullName('User123').isErr, isTrue);
      expect(Validators.fullName(null).isErr, isTrue);
    });
  });

  group('masking for logs', () {
    test('masks the middle of a phone number', () {
      expect(Validators.maskPhone('+919876543210'), '+91*****43210');
    });

    test('never returns the full number even for short input', () {
      expect(Validators.maskPhone('123'), '*****');
    });

    test('masks the series of a registration number', () {
      expect(Validators.maskRegistration('MH12AB1234'), 'MH12**1234');
      expect(Validators.maskRegistration('ABC'), '****');
    });
  });
}
