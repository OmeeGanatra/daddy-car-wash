// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'dcw_strings.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class DcwStringsHi extends DcwStrings {
  DcwStringsHi([String locale = 'hi']) : super(locale);

  @override
  String get vehicleHatchback => 'हैचबैक';

  @override
  String get vehicleSedan => 'सेडान';

  @override
  String get vehicleSuv => 'एसयूवी';

  @override
  String get vehicleLuxury => 'लग्ज़री';

  @override
  String get vehicleBike => 'दोपहिया';

  @override
  String get slotFullyBooked => 'पूरा भर चुका है';

  @override
  String get slotPast => 'समय निकल गया';

  @override
  String get slotTooSoon => 'बहुत जल्दी है';

  @override
  String slotPlacesLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count जगह बाकी',
      one: '1 जगह बाकी',
    );
    return '$_temp0';
  }

  @override
  String offerSecondsToAccept(int seconds) {
    return 'स्वीकार करने के लिए $seconds सेकंड बाकी';
  }

  @override
  String otpFieldLabel(int length) {
    return 'सत्यापन कोड, $length अंक';
  }

  @override
  String get addressDefault => 'मुख्य';

  @override
  String get loading => 'लोड हो रहा है';

  @override
  String stepOf(int current, int total) {
    return 'चरण $current, कुल $total';
  }

  @override
  String get tryAgain => 'फिर कोशिश करें';
}
