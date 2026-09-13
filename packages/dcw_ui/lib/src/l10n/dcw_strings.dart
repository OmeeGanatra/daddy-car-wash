import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'dcw_strings_en.dart';
import 'dcw_strings_hi.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of DcwStrings
/// returned by `DcwStrings.of(context)`.
///
/// Applications need to include `DcwStrings.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/dcw_strings.dart';
///
/// return MaterialApp(
///   localizationsDelegates: DcwStrings.localizationsDelegates,
///   supportedLocales: DcwStrings.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the DcwStrings.supportedLocales
/// property.
abstract class DcwStrings {
  DcwStrings(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static DcwStrings of(BuildContext context) {
    return Localizations.of<DcwStrings>(context, DcwStrings)!;
  }

  static const LocalizationsDelegate<DcwStrings> delegate =
      _DcwStringsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('hi'),
  ];

  /// No description provided for @vehicleHatchback.
  ///
  /// In en, this message translates to:
  /// **'Hatchback'**
  String get vehicleHatchback;

  /// No description provided for @vehicleSedan.
  ///
  /// In en, this message translates to:
  /// **'Sedan'**
  String get vehicleSedan;

  /// No description provided for @vehicleSuv.
  ///
  /// In en, this message translates to:
  /// **'SUV'**
  String get vehicleSuv;

  /// No description provided for @vehicleLuxury.
  ///
  /// In en, this message translates to:
  /// **'Luxury'**
  String get vehicleLuxury;

  /// No description provided for @vehicleBike.
  ///
  /// In en, this message translates to:
  /// **'Two wheeler'**
  String get vehicleBike;

  /// No description provided for @slotFullyBooked.
  ///
  /// In en, this message translates to:
  /// **'Fully booked'**
  String get slotFullyBooked;

  /// No description provided for @slotPast.
  ///
  /// In en, this message translates to:
  /// **'Gone'**
  String get slotPast;

  /// No description provided for @slotTooSoon.
  ///
  /// In en, this message translates to:
  /// **'Too soon'**
  String get slotTooSoon;

  /// No description provided for @slotPlacesLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 place left} other{{count} places left}}'**
  String slotPlacesLeft(int count);

  /// No description provided for @offerSecondsToAccept.
  ///
  /// In en, this message translates to:
  /// **'{seconds} seconds remaining to accept'**
  String offerSecondsToAccept(int seconds);

  /// No description provided for @otpFieldLabel.
  ///
  /// In en, this message translates to:
  /// **'Verification code, {length} digits'**
  String otpFieldLabel(int length);

  /// No description provided for @addressDefault.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get addressDefault;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get loading;

  /// No description provided for @stepOf.
  ///
  /// In en, this message translates to:
  /// **'Step {current} of {total}'**
  String stepOf(int current, int total);

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;
}

class _DcwStringsDelegate extends LocalizationsDelegate<DcwStrings> {
  const _DcwStringsDelegate();

  @override
  Future<DcwStrings> load(Locale locale) {
    return SynchronousFuture<DcwStrings>(lookupDcwStrings(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'hi'].contains(locale.languageCode);

  @override
  bool shouldReload(_DcwStringsDelegate old) => false;
}

DcwStrings lookupDcwStrings(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return DcwStringsEn();
    case 'hi':
      return DcwStringsHi();
  }

  throw FlutterError(
    'DcwStrings.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
