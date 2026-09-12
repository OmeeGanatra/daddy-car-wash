import 'package:dcw_core/src/result/failure.dart';
import 'package:dcw_core/src/result/result.dart';

/// Domain validation for Indian-format inputs.
///
/// Every validator returns a [Result] carrying a [ValidationFailure] with the
/// offending field name, so the UI can attach the message to the right input
/// without a second lookup.
abstract final class Validators {
  /// Indian mobile numbers are ten digits beginning 6, 7, 8 or 9.
  static final RegExp _mobileDigits = RegExp(r'^[6-9]\d{9}$');

  /// Six digits; the first is never 0.
  static final RegExp _pincode = RegExp(r'^[1-9]\d{5}$');

  /// Standard plate: two-letter state, one or two digit RTO, one to three
  /// letter series, four digits. e.g. MH12AB1234, DL8CAF5031.
  static final RegExp _plateStandard = RegExp(
    r'^[A-Z]{2}\d{1,2}[A-Z]{1,3}\d{4}$',
  );

  /// Bharat series: two-digit year, BH, four digits, one or two letters.
  /// e.g. 22BH1234A.
  static final RegExp _plateBharat = RegExp(r'^\d{2}BH\d{4}[A-Z]{1,2}$');

  /// Normalises an Indian mobile number to E.164 (`+919876543210`).
  ///
  /// Accepts the forms people actually type: with or without `+91`, with a
  /// leading `0`, and with spaces or hyphens anywhere.
  static Result<String> indianPhone(String? input) {
    if (input == null || input.trim().isEmpty) {
      return const Result.err(
        ValidationFailure(field: 'phone', messageKey: 'validationPhoneEmpty'),
      );
    }

    var digits = input.replaceAll(RegExp(r'[\s\-()]'), '');
    if (digits.startsWith('+91')) {
      digits = digits.substring(3);
    } else if (digits.startsWith('91') && digits.length == 12) {
      digits = digits.substring(2);
    } else if (digits.startsWith('0') && digits.length == 11) {
      digits = digits.substring(1);
    }

    if (!_mobileDigits.hasMatch(digits)) {
      return const Result.err(
        ValidationFailure(field: 'phone', messageKey: 'validationPhoneInvalid'),
      );
    }
    return Result.ok('+91$digits');
  }

  /// Validates a six-digit Indian PIN code.
  static Result<String> pincode(String? input) {
    final trimmed = input?.replaceAll(RegExp(r'\s'), '') ?? '';
    if (!_pincode.hasMatch(trimmed)) {
      return const Result.err(
        ValidationFailure(
          field: 'pincode',
          messageKey: 'validationPincodeInvalid',
        ),
      );
    }
    return Result.ok(trimmed);
  }

  /// Normalises a vehicle registration number to unspaced upper case.
  ///
  /// Accepts both the standard state format and the Bharat (BH) series.
  static Result<String> registrationNumber(String? input) {
    final normalised = (input ?? '').toUpperCase().replaceAll(
      RegExp(r'[\s\-]'),
      '',
    );
    if (normalised.isEmpty) {
      return const Result.err(
        ValidationFailure(
          field: 'registrationNo',
          messageKey: 'validationRegistrationEmpty',
        ),
      );
    }
    if (!_plateStandard.hasMatch(normalised) &&
        !_plateBharat.hasMatch(normalised)) {
      return const Result.err(
        ValidationFailure(
          field: 'registrationNo',
          messageKey: 'validationRegistrationInvalid',
        ),
      );
    }
    return Result.ok(normalised);
  }

  /// A person's name: at least two characters, no digits.
  static Result<String> fullName(String? input) {
    final trimmed = input?.trim() ?? '';
    if (trimmed.length < 2 || RegExp(r'\d').hasMatch(trimmed)) {
      return const Result.err(
        ValidationFailure(
          field: 'fullName',
          messageKey: 'validationNameInvalid',
        ),
      );
    }
    return Result.ok(trimmed);
  }

  /// Masks a phone number for logging. PII never reaches a log intact.
  ///
  /// `+919876543210` becomes `+91*****43210`.
  static String maskPhone(String e164) {
    if (e164.length < 8) return '*****';
    return '${e164.substring(0, 3)}*****${e164.substring(e164.length - 5)}';
  }

  /// Masks a registration number for logging. `MH12AB1234` -> `MH12**1234`.
  static String maskRegistration(String plate) {
    if (plate.length < 6) return '****';
    return '${plate.substring(0, 4)}**${plate.substring(plate.length - 4)}';
  }
}
