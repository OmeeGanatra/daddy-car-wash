// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'dcw_strings.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class DcwStringsEn extends DcwStrings {
  DcwStringsEn([String locale = 'en']) : super(locale);

  @override
  String get vehicleHatchback => 'Hatchback';

  @override
  String get vehicleSedan => 'Sedan';

  @override
  String get vehicleSuv => 'SUV';

  @override
  String get vehicleLuxury => 'Luxury';

  @override
  String get vehicleBike => 'Two wheeler';

  @override
  String get slotFullyBooked => 'Fully booked';

  @override
  String get slotPast => 'Gone';

  @override
  String get slotTooSoon => 'Too soon';

  @override
  String slotPlacesLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count places left',
      one: '1 place left',
    );
    return '$_temp0';
  }

  @override
  String offerSecondsToAccept(int seconds) {
    return '$seconds seconds remaining to accept';
  }

  @override
  String otpFieldLabel(int length) {
    return 'Verification code, $length digits';
  }

  @override
  String get addressDefault => 'Default';

  @override
  String get loading => 'Loading';

  @override
  String stepOf(int current, int total) {
    return 'Step $current of $total';
  }

  @override
  String get tryAgain => 'Try again';
}
