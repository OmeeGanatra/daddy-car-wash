import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_strings_en.dart';
import 'app_strings_hi.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppStrings
/// returned by `AppStrings.of(context)`.
///
/// Applications need to include `AppStrings.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_strings.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppStrings.localizationsDelegates,
///   supportedLocales: AppStrings.supportedLocales,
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
/// be consistent with the languages listed in the AppStrings.supportedLocales
/// property.
abstract class AppStrings {
  AppStrings(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppStrings of(BuildContext context) {
    return Localizations.of<AppStrings>(context, AppStrings)!;
  }

  static const LocalizationsDelegate<AppStrings> delegate =
      _AppStringsDelegate();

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

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'WASHIT'**
  String get appTitle;

  /// No description provided for @commonContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get commonContinue;

  /// No description provided for @commonTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get commonTryAgain;

  /// No description provided for @commonOffline.
  ///
  /// In en, this message translates to:
  /// **'No connection. Check your network and try again.'**
  String get commonOffline;

  /// No description provided for @commonSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save that. Try again.'**
  String get commonSaveFailed;

  /// No description provided for @commonAddress.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get commonAddress;

  /// No description provided for @commonTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get commonTotal;

  /// No description provided for @commonSubtotal.
  ///
  /// In en, this message translates to:
  /// **'Subtotal'**
  String get commonSubtotal;

  /// No description provided for @commonRoundOff.
  ///
  /// In en, this message translates to:
  /// **'Round off'**
  String get commonRoundOff;

  /// No description provided for @commonTravelFee.
  ///
  /// In en, this message translates to:
  /// **'Travel fee'**
  String get commonTravelFee;

  /// No description provided for @commonSurge.
  ///
  /// In en, this message translates to:
  /// **'Surge'**
  String get commonSurge;

  /// No description provided for @commonPrice.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get commonPrice;

  /// No description provided for @commonAddons.
  ///
  /// In en, this message translates to:
  /// **'Add-ons'**
  String get commonAddons;

  /// No description provided for @commonCoupon.
  ///
  /// In en, this message translates to:
  /// **'Coupon'**
  String get commonCoupon;

  /// No description provided for @gstAt.
  ///
  /// In en, this message translates to:
  /// **'GST @{rate}%'**
  String gstAt(String rate);

  /// No description provided for @surgeAtPeak.
  ///
  /// In en, this message translates to:
  /// **'{multiplier}x peak'**
  String surgeAtPeak(String multiplier);

  /// No description provided for @authPhoneTitle.
  ///
  /// In en, this message translates to:
  /// **'What is your number?'**
  String get authPhoneTitle;

  /// No description provided for @authPhoneSubtitle.
  ///
  /// In en, this message translates to:
  /// **'We will text you a code to confirm it is you.'**
  String get authPhoneSubtitle;

  /// No description provided for @authPhoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Mobile number'**
  String get authPhoneLabel;

  /// No description provided for @authPhoneSend.
  ///
  /// In en, this message translates to:
  /// **'Send code'**
  String get authPhoneSend;

  /// No description provided for @authPhoneInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid Indian mobile number'**
  String get authPhoneInvalid;

  /// No description provided for @authPhoneRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Try again shortly.'**
  String get authPhoneRateLimited;

  /// No description provided for @authPhoneRateLimitedIn.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Try again in {seconds}s.'**
  String authPhoneRateLimitedIn(int seconds);

  /// No description provided for @authPhoneTerms.
  ///
  /// In en, this message translates to:
  /// **'By continuing you agree to our Terms and Privacy Policy.'**
  String get authPhoneTerms;

  /// No description provided for @authOtpTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter the code'**
  String get authOtpTitle;

  /// No description provided for @authOtpSentTo.
  ///
  /// In en, this message translates to:
  /// **'Sent to {phone}'**
  String authOtpSentTo(String phone);

  /// No description provided for @authOtpYourNumber.
  ///
  /// In en, this message translates to:
  /// **'your number'**
  String get authOtpYourNumber;

  /// No description provided for @authOtpResend.
  ///
  /// In en, this message translates to:
  /// **'Resend code'**
  String get authOtpResend;

  /// No description provided for @authOtpWrong.
  ///
  /// In en, this message translates to:
  /// **'That code is not right.'**
  String get authOtpWrong;

  /// No description provided for @authOtpExpired.
  ///
  /// In en, this message translates to:
  /// **'That code has expired. Request a new one.'**
  String get authOtpExpired;

  /// No description provided for @authOtpWait.
  ///
  /// In en, this message translates to:
  /// **'Please wait before requesting another code.'**
  String get authOtpWait;

  /// No description provided for @authOtpAnotherIn.
  ///
  /// In en, this message translates to:
  /// **'Another code in {seconds}s.'**
  String authOtpAnotherIn(int seconds);

  /// No description provided for @authOtpOffline.
  ///
  /// In en, this message translates to:
  /// **'No connection. Check your network.'**
  String get authOtpOffline;

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'Almost there'**
  String get profileTitle;

  /// No description provided for @profileSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your washer will greet you by name.'**
  String get profileSubtitle;

  /// No description provided for @profileNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Your name'**
  String get profileNameLabel;

  /// No description provided for @profileNameHint.
  ///
  /// In en, this message translates to:
  /// **'Asha Menon'**
  String get profileNameHint;

  /// No description provided for @profileNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter your name'**
  String get profileNameRequired;

  /// No description provided for @profileEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email (optional)'**
  String get profileEmailLabel;

  /// No description provided for @profileEmailHelper.
  ///
  /// In en, this message translates to:
  /// **'For invoices and receipts.'**
  String get profileEmailHelper;

  /// No description provided for @profileSessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Your session expired. Please sign in again.'**
  String get profileSessionExpired;

  /// No description provided for @profileSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save your details. Please try again.'**
  String get profileSaveFailed;

  /// No description provided for @onboardTitle1.
  ///
  /// In en, this message translates to:
  /// **'We come to your car'**
  String get onboardTitle1;

  /// No description provided for @onboardBody1.
  ///
  /// In en, this message translates to:
  /// **'No queues, no drive to a wash centre. Book at your address and stay where you are.'**
  String get onboardBody1;

  /// No description provided for @onboardTitle2.
  ///
  /// In en, this message translates to:
  /// **'Pick a time that suits'**
  String get onboardTitle2;

  /// No description provided for @onboardBody2.
  ///
  /// In en, this message translates to:
  /// **'Choose a slot up to a week ahead. We tell you exactly who is coming, and when.'**
  String get onboardBody2;

  /// No description provided for @onboardTitle3.
  ///
  /// In en, this message translates to:
  /// **'Watch them arrive'**
  String get onboardTitle3;

  /// No description provided for @onboardBody3.
  ///
  /// In en, this message translates to:
  /// **'Follow your washer on the map, with a live estimate of when they will reach you.'**
  String get onboardBody3;

  /// No description provided for @onboardTitle4.
  ///
  /// In en, this message translates to:
  /// **'See the difference'**
  String get onboardTitle4;

  /// No description provided for @onboardBody4.
  ///
  /// In en, this message translates to:
  /// **'Every wash is documented with before and after photos, from four angles.'**
  String get onboardBody4;

  /// No description provided for @onboardTitle5.
  ///
  /// In en, this message translates to:
  /// **'Pay how you like'**
  String get onboardTitle5;

  /// No description provided for @onboardBody5.
  ///
  /// In en, this message translates to:
  /// **'UPI, card or cash when the job is done.'**
  String get onboardBody5;

  /// No description provided for @homeGreeting.
  ///
  /// In en, this message translates to:
  /// **'Hello, {name}'**
  String homeGreeting(String name);

  /// No description provided for @homeBookWash.
  ///
  /// In en, this message translates to:
  /// **'Book a wash'**
  String get homeBookWash;

  /// No description provided for @homeVehicles.
  ///
  /// In en, this message translates to:
  /// **'Your vehicles'**
  String get homeVehicles;

  /// No description provided for @homeAddresses.
  ///
  /// In en, this message translates to:
  /// **'Your addresses'**
  String get homeAddresses;

  /// No description provided for @homeBookings.
  ///
  /// In en, this message translates to:
  /// **'Your bookings'**
  String get homeBookings;

  /// No description provided for @homeNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get homeNotifications;

  /// No description provided for @homeHelp.
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get homeHelp;

  /// No description provided for @homeSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get homeSignOut;

  /// No description provided for @homeLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load your account'**
  String get homeLoadFailed;

  /// No description provided for @homeNoProfile.
  ///
  /// In en, this message translates to:
  /// **'No profile found'**
  String get homeNoProfile;

  /// No description provided for @homeNoProfileBody.
  ///
  /// In en, this message translates to:
  /// **'Sign out and back in to finish setting up.'**
  String get homeNoProfileBody;

  /// No description provided for @vehiclesTitle.
  ///
  /// In en, this message translates to:
  /// **'Your vehicles'**
  String get vehiclesTitle;

  /// No description provided for @vehiclesAdd.
  ///
  /// In en, this message translates to:
  /// **'Add vehicle'**
  String get vehiclesAdd;

  /// No description provided for @vehiclesAddAnother.
  ///
  /// In en, this message translates to:
  /// **'Add another vehicle'**
  String get vehiclesAddAnother;

  /// No description provided for @vehiclesLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load your vehicles'**
  String get vehiclesLoadFailed;

  /// No description provided for @vehiclesEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Add a vehicle first'**
  String get vehiclesEmptyTitle;

  /// No description provided for @vehiclesEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'We need to know what we are washing.'**
  String get vehiclesEmptyBody;

  /// No description provided for @addressesTitle.
  ///
  /// In en, this message translates to:
  /// **'Your addresses'**
  String get addressesTitle;

  /// No description provided for @addressesAdd.
  ///
  /// In en, this message translates to:
  /// **'Add address'**
  String get addressesAdd;

  /// No description provided for @addressesAddAnother.
  ///
  /// In en, this message translates to:
  /// **'Add another address'**
  String get addressesAddAnother;

  /// No description provided for @addressesLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load your addresses'**
  String get addressesLoadFailed;

  /// No description provided for @addressesEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No addresses yet'**
  String get addressesEmptyTitle;

  /// No description provided for @addressesEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Add where you would like your car washed.'**
  String get addressesEmptyBody;

  /// No description provided for @addressesStepEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Add an address first'**
  String get addressesStepEmptyTitle;

  /// No description provided for @addressesStepEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'We come to you, so we need to know where.'**
  String get addressesStepEmptyBody;

  /// No description provided for @addAddressLabel.
  ///
  /// In en, this message translates to:
  /// **'Label'**
  String get addAddressLabel;

  /// No description provided for @addAddressLabelHint.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get addAddressLabelHint;

  /// No description provided for @addAddressLine1.
  ///
  /// In en, this message translates to:
  /// **'Flat, building, street'**
  String get addAddressLine1;

  /// No description provided for @addAddressLine1Hint.
  ///
  /// In en, this message translates to:
  /// **'12 Hill Road'**
  String get addAddressLine1Hint;

  /// No description provided for @addAddressArea.
  ///
  /// In en, this message translates to:
  /// **'Area (optional)'**
  String get addAddressArea;

  /// No description provided for @addAddressAreaHint.
  ///
  /// In en, this message translates to:
  /// **'Bandra West'**
  String get addAddressAreaHint;

  /// No description provided for @addAddressLandmark.
  ///
  /// In en, this message translates to:
  /// **'Landmark (optional)'**
  String get addAddressLandmark;

  /// No description provided for @addAddressLandmarkHint.
  ///
  /// In en, this message translates to:
  /// **'Near Mehboob Studio'**
  String get addAddressLandmarkHint;

  /// No description provided for @addAddressLandmarkHelper.
  ///
  /// In en, this message translates to:
  /// **'Helps your washer find you faster.'**
  String get addAddressLandmarkHelper;

  /// No description provided for @addAddressPincode.
  ///
  /// In en, this message translates to:
  /// **'PIN code'**
  String get addAddressPincode;

  /// No description provided for @addAddressPincodeInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a six-digit PIN code'**
  String get addAddressPincodeInvalid;

  /// No description provided for @addAddressParking.
  ///
  /// In en, this message translates to:
  /// **'Parking notes (optional)'**
  String get addAddressParking;

  /// No description provided for @addAddressParkingHint.
  ///
  /// In en, this message translates to:
  /// **'Basement 2, pillar 14'**
  String get addAddressParkingHint;

  /// No description provided for @addAddressParkingHelper.
  ///
  /// In en, this message translates to:
  /// **'Only shared once a washer is on the way.'**
  String get addAddressParkingHelper;

  /// No description provided for @addAddressSave.
  ///
  /// In en, this message translates to:
  /// **'Save address'**
  String get addAddressSave;

  /// No description provided for @addAddressRequired.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get addAddressRequired;

  /// No description provided for @addAddressServed.
  ///
  /// In en, this message translates to:
  /// **'We wash in {zone}.'**
  String addAddressServed(String zone);

  /// No description provided for @addAddressNotServed.
  ///
  /// In en, this message translates to:
  /// **'We do not wash here yet. We will let you know when we do.'**
  String get addAddressNotServed;

  /// No description provided for @addAddressNotServedSave.
  ///
  /// In en, this message translates to:
  /// **'Save it anyway and we will tell you when we do.'**
  String get addAddressNotServedSave;

  /// No description provided for @addAddressNotServedNotify.
  ///
  /// In en, this message translates to:
  /// **'We will let you know when we do.'**
  String get addAddressNotServedNotify;

  /// No description provided for @addAddressSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save this address. Please try again.'**
  String get addAddressSaveFailed;

  /// No description provided for @bookStepVehicle.
  ///
  /// In en, this message translates to:
  /// **'Which car?'**
  String get bookStepVehicle;

  /// No description provided for @bookStepService.
  ///
  /// In en, this message translates to:
  /// **'What kind of wash?'**
  String get bookStepService;

  /// No description provided for @bookStepAddress.
  ///
  /// In en, this message translates to:
  /// **'Where are you?'**
  String get bookStepAddress;

  /// No description provided for @bookStepSlot.
  ///
  /// In en, this message translates to:
  /// **'When suits you?'**
  String get bookStepSlot;

  /// No description provided for @bookStepReview.
  ///
  /// In en, this message translates to:
  /// **'Review and pay'**
  String get bookStepReview;

  /// No description provided for @serviceLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load our services'**
  String get serviceLoadFailed;

  /// No description provided for @serviceNoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing available for this vehicle'**
  String get serviceNoneTitle;

  /// No description provided for @serviceNoneBody.
  ///
  /// In en, this message translates to:
  /// **'We do not currently wash a {vehicleClass}.'**
  String serviceNoneBody(String vehicleClass);

  /// No description provided for @serviceChooseVehicleFirst.
  ///
  /// In en, this message translates to:
  /// **'Choose a vehicle first'**
  String get serviceChooseVehicleFirst;

  /// No description provided for @serviceAddonsTitle.
  ///
  /// In en, this message translates to:
  /// **'Add anything else?'**
  String get serviceAddonsTitle;

  /// No description provided for @serviceAddonsBody.
  ///
  /// In en, this message translates to:
  /// **'Optional extras, priced for your vehicle.'**
  String get serviceAddonsBody;

  /// No description provided for @slotChooseAddressFirst.
  ///
  /// In en, this message translates to:
  /// **'Choose an address first'**
  String get slotChooseAddressFirst;

  /// No description provided for @slotNotServedTitle.
  ///
  /// In en, this message translates to:
  /// **'We do not wash here yet'**
  String get slotNotServedTitle;

  /// No description provided for @slotNotServedBody.
  ///
  /// In en, this message translates to:
  /// **'Pick another address, or let us know and we will tell you when we reach you.'**
  String get slotNotServedBody;

  /// No description provided for @slotLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load available times'**
  String get slotLoadFailed;

  /// No description provided for @slotNoneTitle.
  ///
  /// In en, this message translates to:
  /// **'No times available'**
  String get slotNoneTitle;

  /// No description provided for @slotNoneBody.
  ///
  /// In en, this message translates to:
  /// **'We are fully booked here for the next week.'**
  String get slotNoneBody;

  /// No description provided for @slotNoneTodayTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing on this day'**
  String get slotNoneTodayTitle;

  /// No description provided for @slotNoneTodayBody.
  ///
  /// In en, this message translates to:
  /// **'Try another date.'**
  String get slotNoneTodayBody;

  /// No description provided for @slotArrivalWindow.
  ///
  /// In en, this message translates to:
  /// **'Your washer will arrive between {start} and {end}.'**
  String slotArrivalWindow(String start, String end);

  /// No description provided for @dayToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get dayToday;

  /// No description provided for @dayTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get dayTomorrow;

  /// No description provided for @dayYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get dayYesterday;

  /// No description provided for @whenDayTime.
  ///
  /// In en, this message translates to:
  /// **'{day}, {time}'**
  String whenDayTime(String day, String time);

  /// No description provided for @reviewPriceFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not price your booking'**
  String get reviewPriceFailed;

  /// No description provided for @reviewIncompleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Something is missing'**
  String get reviewIncompleteTitle;

  /// No description provided for @reviewIncompleteBody.
  ///
  /// In en, this message translates to:
  /// **'Go back and complete the earlier steps.'**
  String get reviewIncompleteBody;

  /// No description provided for @reviewCouponPrompt.
  ///
  /// In en, this message translates to:
  /// **'Have a coupon?'**
  String get reviewCouponPrompt;

  /// No description provided for @reviewCouponHint.
  ///
  /// In en, this message translates to:
  /// **'FIRST50'**
  String get reviewCouponHint;

  /// No description provided for @reviewCouponApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get reviewCouponApply;

  /// No description provided for @reviewCouponApplied.
  ///
  /// In en, this message translates to:
  /// **'Applied'**
  String get reviewCouponApplied;

  /// No description provided for @reviewCouponRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get reviewCouponRemove;

  /// No description provided for @reviewCouponLine.
  ///
  /// In en, this message translates to:
  /// **'Coupon {code}'**
  String reviewCouponLine(String code);

  /// No description provided for @reviewPayHow.
  ///
  /// In en, this message translates to:
  /// **'How would you like to pay?'**
  String get reviewPayHow;

  /// No description provided for @reviewPayOnline.
  ///
  /// In en, this message translates to:
  /// **'Pay online'**
  String get reviewPayOnline;

  /// No description provided for @reviewPayCash.
  ///
  /// In en, this message translates to:
  /// **'Cash on completion'**
  String get reviewPayCash;

  /// No description provided for @reviewTerms.
  ///
  /// In en, this message translates to:
  /// **'By confirming you agree to our Terms of Service and Privacy Policy. Free cancellation until 2 hours before your slot.'**
  String get reviewTerms;

  /// No description provided for @reviewConfirmCash.
  ///
  /// In en, this message translates to:
  /// **'Confirm · pay {amount} in cash'**
  String reviewConfirmCash(String amount);

  /// No description provided for @reviewPayNow.
  ///
  /// In en, this message translates to:
  /// **'Pay {amount}'**
  String reviewPayNow(String amount);

  /// No description provided for @reviewSlotTaken.
  ///
  /// In en, this message translates to:
  /// **'That time was just taken. Please pick another.'**
  String get reviewSlotTaken;

  /// No description provided for @reviewSlotGone.
  ///
  /// In en, this message translates to:
  /// **'That time is no longer available. Please pick another.'**
  String get reviewSlotGone;

  /// No description provided for @reviewConfirmFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not confirm your booking. Please try again.'**
  String get reviewConfirmFailed;

  /// No description provided for @bookingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Your bookings'**
  String get bookingsTitle;

  /// No description provided for @bookingsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load your bookings'**
  String get bookingsLoadFailed;

  /// No description provided for @bookingsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No bookings yet'**
  String get bookingsEmptyTitle;

  /// No description provided for @bookingsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Your washes will appear here once you book one.'**
  String get bookingsEmptyBody;

  /// No description provided for @bookingsAtTime.
  ///
  /// In en, this message translates to:
  /// **'{day}, {time}'**
  String bookingsAtTime(String day, String time);

  /// No description provided for @bookingTitle.
  ///
  /// In en, this message translates to:
  /// **'Your booking'**
  String get bookingTitle;

  /// No description provided for @bookingLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load this booking'**
  String get bookingLoadFailed;

  /// No description provided for @bookingMove.
  ///
  /// In en, this message translates to:
  /// **'Move to another time'**
  String get bookingMove;

  /// No description provided for @bookingCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel booking'**
  String get bookingCancel;

  /// No description provided for @bookingInvoice.
  ///
  /// In en, this message translates to:
  /// **'View invoice'**
  String get bookingInvoice;

  /// No description provided for @bookingRate.
  ///
  /// In en, this message translates to:
  /// **'Rate this wash'**
  String get bookingRate;

  /// No description provided for @bookingRated.
  ///
  /// In en, this message translates to:
  /// **'You rated this wash'**
  String get bookingRated;

  /// No description provided for @bookingPaymentPending.
  ///
  /// In en, this message translates to:
  /// **'Payment is not wired up yet — that is the next milestone. Your booking is held.'**
  String get bookingPaymentPending;

  /// No description provided for @cancelTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel this booking?'**
  String get cancelTitle;

  /// No description provided for @cancelRefund.
  ///
  /// In en, this message translates to:
  /// **'Refunded to you'**
  String get cancelRefund;

  /// No description provided for @cancelFee.
  ///
  /// In en, this message translates to:
  /// **'Cancellation fee'**
  String get cancelFee;

  /// No description provided for @cancelWalletCredit.
  ///
  /// In en, this message translates to:
  /// **'Wallet credit'**
  String get cancelWalletCredit;

  /// No description provided for @cancelKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep booking'**
  String get cancelKeep;

  /// No description provided for @cancelConfirm.
  ///
  /// In en, this message translates to:
  /// **'Cancel it'**
  String get cancelConfirm;

  /// No description provided for @cancelTooLate.
  ///
  /// In en, this message translates to:
  /// **'This booking can no longer be cancelled.'**
  String get cancelTooLate;

  /// No description provided for @cancelFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not cancel. Please try again.'**
  String get cancelFailed;

  /// No description provided for @rescheduleTitle.
  ///
  /// In en, this message translates to:
  /// **'Move this wash'**
  String get rescheduleTitle;

  /// No description provided for @rescheduleTerms.
  ///
  /// In en, this message translates to:
  /// **'You keep the same price and the same booking code. One move per booking, up to two hours before your slot.'**
  String get rescheduleTerms;

  /// No description provided for @rescheduleLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load times'**
  String get rescheduleLoadFailed;

  /// No description provided for @rescheduleNoneTitle.
  ///
  /// In en, this message translates to:
  /// **'No other times'**
  String get rescheduleNoneTitle;

  /// No description provided for @rescheduleNoneBody.
  ///
  /// In en, this message translates to:
  /// **'Nothing else is open in your area right now.'**
  String get rescheduleNoneBody;

  /// No description provided for @rescheduleConfirm.
  ///
  /// In en, this message translates to:
  /// **'Move to this time'**
  String get rescheduleConfirm;

  /// No description provided for @rescheduleRefused.
  ///
  /// In en, this message translates to:
  /// **'That time cannot be used for this booking. It may be full, cost more than you paid, or this booking may already have been moved once.'**
  String get rescheduleRefused;

  /// No description provided for @rescheduleSlotGone.
  ///
  /// In en, this message translates to:
  /// **'That time has just gone.'**
  String get rescheduleSlotGone;

  /// No description provided for @rescheduleOffline.
  ///
  /// In en, this message translates to:
  /// **'No connection. Nothing was changed.'**
  String get rescheduleOffline;

  /// No description provided for @rescheduleFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not move it. Nothing was changed.'**
  String get rescheduleFailed;

  /// No description provided for @rateTitle.
  ///
  /// In en, this message translates to:
  /// **'How was the wash?'**
  String get rateTitle;

  /// No description provided for @rateSubtitleNamed.
  ///
  /// In en, this message translates to:
  /// **'{name} will see this.'**
  String rateSubtitleNamed(String name);

  /// No description provided for @rateSubtitleAnon.
  ///
  /// In en, this message translates to:
  /// **'Your rating is shared with your washer.'**
  String get rateSubtitleAnon;

  /// No description provided for @rateComment.
  ///
  /// In en, this message translates to:
  /// **'Anything to add? (optional)'**
  String get rateComment;

  /// No description provided for @rateOnce.
  ///
  /// In en, this message translates to:
  /// **'You can rate a wash once.'**
  String get rateOnce;

  /// No description provided for @rateSend.
  ///
  /// In en, this message translates to:
  /// **'Send rating'**
  String get rateSend;

  /// No description provided for @rateStars.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 star} other{{count} stars}}'**
  String rateStars(int count);

  /// No description provided for @rateAlready.
  ///
  /// In en, this message translates to:
  /// **'This wash has already been rated.'**
  String get rateAlready;

  /// No description provided for @rateOffline.
  ///
  /// In en, this message translates to:
  /// **'No connection. Try again in a moment.'**
  String get rateOffline;

  /// No description provided for @trackTitle.
  ///
  /// In en, this message translates to:
  /// **'Track your wash'**
  String get trackTitle;

  /// No description provided for @trackYourWasher.
  ///
  /// In en, this message translates to:
  /// **'Your washer'**
  String get trackYourWasher;

  /// No description provided for @trackOnTheWay.
  ///
  /// In en, this message translates to:
  /// **'On the way'**
  String get trackOnTheWay;

  /// No description provided for @trackWaitingForLocation.
  ///
  /// In en, this message translates to:
  /// **'Waiting for your washer’s location.'**
  String get trackWaitingForLocation;

  /// No description provided for @trackLastSeen.
  ///
  /// In en, this message translates to:
  /// **'Last seen {ago} ago. Their signal may have dropped.'**
  String trackLastSeen(String ago);

  /// No description provided for @trackMovingTowards.
  ///
  /// In en, this message translates to:
  /// **'Moving towards you.'**
  String get trackMovingTowards;

  /// No description provided for @trackArrivingNow.
  ///
  /// In en, this message translates to:
  /// **'Arriving now'**
  String get trackArrivingNow;

  /// No description provided for @trackMinutesAway.
  ///
  /// In en, this message translates to:
  /// **'About {minutes} minutes away'**
  String trackMinutesAway(int minutes);

  /// No description provided for @trackMetresAway.
  ///
  /// In en, this message translates to:
  /// **'{metres} m away'**
  String trackMetresAway(int metres);

  /// No description provided for @trackKmAway.
  ///
  /// In en, this message translates to:
  /// **'{km} km away'**
  String trackKmAway(String km);

  /// No description provided for @trackArrivedTitle.
  ///
  /// In en, this message translates to:
  /// **'Your washer is here'**
  String get trackArrivedTitle;

  /// No description provided for @trackArrivedBody.
  ///
  /// In en, this message translates to:
  /// **'Share your start code to begin.'**
  String get trackArrivedBody;

  /// No description provided for @trackStartCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Your start code'**
  String get trackStartCodeLabel;

  /// No description provided for @trackCompleteCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Your finish code'**
  String get trackCompleteCodeLabel;

  /// No description provided for @trackCodeHint.
  ///
  /// In en, this message translates to:
  /// **'Read it out to your washer.'**
  String get trackCodeHint;

  /// No description provided for @trackCodeAnother.
  ///
  /// In en, this message translates to:
  /// **'Show another code'**
  String get trackCodeAnother;

  /// No description provided for @trackCodeFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not fetch your code. Tap to try again.'**
  String get trackCodeFailed;

  /// No description provided for @trackInProgressTitle.
  ///
  /// In en, this message translates to:
  /// **'Wash in progress'**
  String get trackInProgressTitle;

  /// No description provided for @trackInProgressBody.
  ///
  /// In en, this message translates to:
  /// **'Share your finish code when they are done.'**
  String get trackInProgressBody;

  /// No description provided for @trackAssignedTitle.
  ///
  /// In en, this message translates to:
  /// **'Washer assigned'**
  String get trackAssignedTitle;

  /// No description provided for @trackAssignedBody.
  ///
  /// In en, this message translates to:
  /// **'They will set out shortly.'**
  String get trackAssignedBody;

  /// No description provided for @trackDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'All done'**
  String get trackDoneTitle;

  /// No description provided for @trackDoneBody.
  ///
  /// In en, this message translates to:
  /// **'Thanks for using WASHIT.'**
  String get trackDoneBody;

  /// No description provided for @trackStepBooked.
  ///
  /// In en, this message translates to:
  /// **'Booked'**
  String get trackStepBooked;

  /// No description provided for @trackStepAssigned.
  ///
  /// In en, this message translates to:
  /// **'Washer assigned'**
  String get trackStepAssigned;

  /// No description provided for @trackStepEnRoute.
  ///
  /// In en, this message translates to:
  /// **'On the way'**
  String get trackStepEnRoute;

  /// No description provided for @trackStepArrived.
  ///
  /// In en, this message translates to:
  /// **'Arrived'**
  String get trackStepArrived;

  /// No description provided for @trackStepWashing.
  ///
  /// In en, this message translates to:
  /// **'Washing'**
  String get trackStepWashing;

  /// No description provided for @trackStepDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get trackStepDone;

  /// No description provided for @trackStepDoneState.
  ///
  /// In en, this message translates to:
  /// **'{step}, done'**
  String trackStepDoneState(String step);

  /// No description provided for @trackStepPendingState.
  ///
  /// In en, this message translates to:
  /// **'{step}, not yet'**
  String trackStepPendingState(String step);

  /// No description provided for @agoMoments.
  ///
  /// In en, this message translates to:
  /// **'moments'**
  String get agoMoments;

  /// No description provided for @agoMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String agoMinutes(int minutes);

  /// No description provided for @agoHours.
  ///
  /// In en, this message translates to:
  /// **'{hours} h'**
  String agoHours(int hours);

  /// No description provided for @invoiceTitle.
  ///
  /// In en, this message translates to:
  /// **'Invoice'**
  String get invoiceTitle;

  /// No description provided for @invoiceLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load your invoice'**
  String get invoiceLoadFailed;

  /// No description provided for @invoiceNoneTitle.
  ///
  /// In en, this message translates to:
  /// **'No invoice yet'**
  String get invoiceNoneTitle;

  /// No description provided for @invoiceNoneBody.
  ///
  /// In en, this message translates to:
  /// **'An invoice is issued when the wash is finished.'**
  String get invoiceNoneBody;

  /// No description provided for @invoiceTaxInvoice.
  ///
  /// In en, this message translates to:
  /// **'Tax invoice'**
  String get invoiceTaxInvoice;

  /// No description provided for @invoiceCreditNote.
  ///
  /// In en, this message translates to:
  /// **'Credit note'**
  String get invoiceCreditNote;

  /// No description provided for @invoiceNumberCopied.
  ///
  /// In en, this message translates to:
  /// **'Invoice number copied'**
  String get invoiceNumberCopied;

  /// No description provided for @invoiceCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled by a later credit note.'**
  String get invoiceCancelled;

  /// No description provided for @invoiceFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get invoiceFrom;

  /// No description provided for @invoiceTo.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get invoiceTo;

  /// No description provided for @invoiceGstin.
  ///
  /// In en, this message translates to:
  /// **'GSTIN'**
  String get invoiceGstin;

  /// No description provided for @invoiceYourGstin.
  ///
  /// In en, this message translates to:
  /// **'Your GSTIN'**
  String get invoiceYourGstin;

  /// No description provided for @invoicePlaceOfSupply.
  ///
  /// In en, this message translates to:
  /// **'Place of supply'**
  String get invoicePlaceOfSupply;

  /// No description provided for @invoiceSac.
  ///
  /// In en, this message translates to:
  /// **'SAC'**
  String get invoiceSac;

  /// No description provided for @invoiceFinancialYear.
  ///
  /// In en, this message translates to:
  /// **'Financial year'**
  String get invoiceFinancialYear;

  /// No description provided for @invoiceTaxableValue.
  ///
  /// In en, this message translates to:
  /// **'Taxable value'**
  String get invoiceTaxableValue;

  /// No description provided for @invoiceCgst.
  ///
  /// In en, this message translates to:
  /// **'CGST'**
  String get invoiceCgst;

  /// No description provided for @invoiceSgst.
  ///
  /// In en, this message translates to:
  /// **'SGST'**
  String get invoiceSgst;

  /// No description provided for @invoiceIgst.
  ///
  /// In en, this message translates to:
  /// **'IGST'**
  String get invoiceIgst;

  /// No description provided for @invoiceReverseCharge.
  ///
  /// In en, this message translates to:
  /// **'Tax payable under reverse charge.'**
  String get invoiceReverseCharge;

  /// No description provided for @notifyPromptTitle.
  ///
  /// In en, this message translates to:
  /// **'Know when we arrive'**
  String get notifyPromptTitle;

  /// No description provided for @notifyPromptBody.
  ///
  /// In en, this message translates to:
  /// **'We will tell you when your washer sets out, arrives and finishes. Nothing else.'**
  String get notifyPromptBody;

  /// No description provided for @notifyPromptAction.
  ///
  /// In en, this message translates to:
  /// **'Turn on notifications'**
  String get notifyPromptAction;

  /// No description provided for @notifySettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifySettingsTitle;

  /// No description provided for @notifyBlockedByOs.
  ///
  /// In en, this message translates to:
  /// **'Notifications are switched off for this app in your phone’s settings. Nothing below will reach you until you turn them back on there.'**
  String get notifyBlockedByOs;

  /// No description provided for @notifyMarketingTitle.
  ///
  /// In en, this message translates to:
  /// **'Offers and news'**
  String get notifyMarketingTitle;

  /// No description provided for @notifyMarketingBody.
  ///
  /// In en, this message translates to:
  /// **'Discounts and occasional updates. Never during the night.'**
  String get notifyMarketingBody;

  /// No description provided for @notifyAlwaysOnTitle.
  ///
  /// In en, this message translates to:
  /// **'Always on'**
  String get notifyAlwaysOnTitle;

  /// No description provided for @notifyAlwaysOnBody.
  ///
  /// In en, this message translates to:
  /// **'We will always tell you when your washer is on the way, when they arrive, when the wash is done, and about anything to do with your money. These are part of the service rather than marketing, so there is no switch for them.'**
  String get notifyAlwaysOnBody;

  /// No description provided for @notifyNotSaved.
  ///
  /// In en, this message translates to:
  /// **'No connection. Your choice was not saved.'**
  String get notifyNotSaved;

  /// No description provided for @supportTitle.
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get supportTitle;

  /// No description provided for @supportAsk.
  ///
  /// In en, this message translates to:
  /// **'Ask for help'**
  String get supportAsk;

  /// No description provided for @supportLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load your messages'**
  String get supportLoadFailed;

  /// No description provided for @supportEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing to see here'**
  String get supportEmptyTitle;

  /// No description provided for @supportEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'If something goes wrong with a wash, ask us here and we will answer in this app.'**
  String get supportEmptyBody;

  /// No description provided for @supportAddMessage.
  ///
  /// In en, this message translates to:
  /// **'Add a message'**
  String get supportAddMessage;

  /// No description provided for @supportSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get supportSend;

  /// No description provided for @supportClosed.
  ///
  /// In en, this message translates to:
  /// **'This conversation is closed.'**
  String get supportClosed;

  /// No description provided for @supportClosedRefused.
  ///
  /// In en, this message translates to:
  /// **'This conversation is closed. Start a new one.'**
  String get supportClosedRefused;

  /// No description provided for @supportNotSent.
  ///
  /// In en, this message translates to:
  /// **'No connection. Your message was not sent.'**
  String get supportNotSent;

  /// No description provided for @supportSendFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not send that.'**
  String get supportSendFailed;

  /// No description provided for @supportNewTitle.
  ///
  /// In en, this message translates to:
  /// **'What has happened?'**
  String get supportNewTitle;

  /// No description provided for @supportCategoryJob.
  ///
  /// In en, this message translates to:
  /// **'Something about a wash'**
  String get supportCategoryJob;

  /// No description provided for @supportCategoryBilling.
  ///
  /// In en, this message translates to:
  /// **'A charge or a refund'**
  String get supportCategoryBilling;

  /// No description provided for @supportCategoryAccount.
  ///
  /// In en, this message translates to:
  /// **'My account'**
  String get supportCategoryAccount;

  /// No description provided for @supportCategoryOther.
  ///
  /// In en, this message translates to:
  /// **'Something else'**
  String get supportCategoryOther;

  /// No description provided for @supportSubject.
  ///
  /// In en, this message translates to:
  /// **'In a few words'**
  String get supportSubject;

  /// No description provided for @supportBody.
  ///
  /// In en, this message translates to:
  /// **'Tell us what happened'**
  String get supportBody;

  /// No description provided for @supportTooMany.
  ///
  /// In en, this message translates to:
  /// **'You already have several conversations open. Reply on one of those instead — we read them all.'**
  String get supportTooMany;

  /// No description provided for @supportStatusOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get supportStatusOpen;

  /// No description provided for @supportStatusPending.
  ///
  /// In en, this message translates to:
  /// **'We have replied'**
  String get supportStatusPending;

  /// No description provided for @supportStatusResolved.
  ///
  /// In en, this message translates to:
  /// **'Resolved'**
  String get supportStatusResolved;

  /// No description provided for @supportStatusClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get supportStatusClosed;

  /// No description provided for @languageTitle.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageTitle;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'Match my phone'**
  String get languageSystem;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageHindi.
  ///
  /// In en, this message translates to:
  /// **'हिन्दी'**
  String get languageHindi;

  /// No description provided for @vehiclesEmptyListTitle.
  ///
  /// In en, this message translates to:
  /// **'No vehicles yet'**
  String get vehiclesEmptyListTitle;

  /// No description provided for @vehiclesEmptyListBody.
  ///
  /// In en, this message translates to:
  /// **'Add the car you would like washed.'**
  String get vehiclesEmptyListBody;

  /// No description provided for @addVehicleMake.
  ///
  /// In en, this message translates to:
  /// **'Make'**
  String get addVehicleMake;

  /// No description provided for @addVehicleMakeHint.
  ///
  /// In en, this message translates to:
  /// **'Honda'**
  String get addVehicleMakeHint;

  /// No description provided for @addVehicleModelHint.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get addVehicleModelHint;

  /// No description provided for @addVehicleModel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get addVehicleModel;

  /// No description provided for @addVehicleRegistration.
  ///
  /// In en, this message translates to:
  /// **'Registration number'**
  String get addVehicleRegistration;

  /// No description provided for @addVehicleRegistrationHint.
  ///
  /// In en, this message translates to:
  /// **'MH12AB1234'**
  String get addVehicleRegistrationHint;

  /// No description provided for @addVehicleRegistrationInvalid.
  ///
  /// In en, this message translates to:
  /// **'Use the format MH12AB1234 or 22BH1234A'**
  String get addVehicleRegistrationInvalid;

  /// No description provided for @addVehicleColour.
  ///
  /// In en, this message translates to:
  /// **'Colour (optional)'**
  String get addVehicleColour;

  /// No description provided for @addVehicleColourHint.
  ///
  /// In en, this message translates to:
  /// **'White'**
  String get addVehicleColourHint;

  /// No description provided for @addVehicleType.
  ///
  /// In en, this message translates to:
  /// **'Vehicle type'**
  String get addVehicleType;

  /// No description provided for @addVehicleTypeHelper.
  ///
  /// In en, this message translates to:
  /// **'This decides the price of every service.'**
  String get addVehicleTypeHelper;

  /// No description provided for @addVehicleSave.
  ///
  /// In en, this message translates to:
  /// **'Save vehicle'**
  String get addVehicleSave;

  /// No description provided for @addVehicleDuplicate.
  ///
  /// In en, this message translates to:
  /// **'You have already added this vehicle.'**
  String get addVehicleDuplicate;

  /// No description provided for @addVehicleSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save this vehicle. Please try again.'**
  String get addVehicleSaveFailed;

  /// No description provided for @onboardBody5Full.
  ///
  /// In en, this message translates to:
  /// **'UPI, card or cash when the job is done. A GST invoice either way.'**
  String get onboardBody5Full;

  /// No description provided for @onboardStart.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get onboardStart;

  /// No description provided for @onboardSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get onboardSkip;

  /// No description provided for @onboardNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get onboardNext;

  /// No description provided for @authOtpWrongWithAttempts.
  ///
  /// In en, this message translates to:
  /// **'That code is not right. {attempts} attempts left.'**
  String authOtpWrongWithAttempts(int attempts);

  /// No description provided for @bookingTrack.
  ///
  /// In en, this message translates to:
  /// **'Track your wash'**
  String get bookingTrack;

  /// No description provided for @addressNearLandmark.
  ///
  /// In en, this message translates to:
  /// **'near {landmark}'**
  String addressNearLandmark(String landmark);

  /// No description provided for @addressesDefaultSuffix.
  ///
  /// In en, this message translates to:
  /// **', default'**
  String get addressesDefaultSuffix;

  /// No description provided for @bookingStatusDraft.
  ///
  /// In en, this message translates to:
  /// **'Not submitted'**
  String get bookingStatusDraft;

  /// No description provided for @bookingStatusPendingPayment.
  ///
  /// In en, this message translates to:
  /// **'Awaiting payment'**
  String get bookingStatusPendingPayment;

  /// No description provided for @bookingStatusConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Confirmed'**
  String get bookingStatusConfirmed;

  /// No description provided for @bookingStatusInProgress.
  ///
  /// In en, this message translates to:
  /// **'Washing now'**
  String get bookingStatusInProgress;

  /// No description provided for @bookingStatusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get bookingStatusCompleted;

  /// No description provided for @bookingStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get bookingStatusCancelled;

  /// No description provided for @bookingStatusCancelledByOps.
  ///
  /// In en, this message translates to:
  /// **'Cancelled by us'**
  String get bookingStatusCancelledByOps;

  /// No description provided for @bookingStatusMissed.
  ///
  /// In en, this message translates to:
  /// **'Missed'**
  String get bookingStatusMissed;

  /// No description provided for @bookingStatusWasherNoShow.
  ///
  /// In en, this message translates to:
  /// **'Washer did not arrive'**
  String get bookingStatusWasherNoShow;

  /// No description provided for @bookingStatusPaymentFailed.
  ///
  /// In en, this message translates to:
  /// **'Payment failed'**
  String get bookingStatusPaymentFailed;

  /// No description provided for @bookingStatusDisputed.
  ///
  /// In en, this message translates to:
  /// **'Under review'**
  String get bookingStatusDisputed;

  /// No description provided for @commonWash.
  ///
  /// In en, this message translates to:
  /// **'Wash'**
  String get commonWash;

  /// No description provided for @durationMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes, plural, =1{1 min} other{{minutes} min}}'**
  String durationMinutes(int minutes);

  /// No description provided for @durationHours.
  ///
  /// In en, this message translates to:
  /// **'{hours, plural, =1{1 hr} other{{hours} hr}}'**
  String durationHours(int hours);

  /// No description provided for @durationHoursMinutes.
  ///
  /// In en, this message translates to:
  /// **'{hours} hr {minutes} min'**
  String durationHoursMinutes(int hours, int minutes);

  /// No description provided for @cancelReasonOpsCancelled.
  ///
  /// In en, this message translates to:
  /// **'We cancelled this booking, so you are refunded in full and credited for the inconvenience.'**
  String get cancelReasonOpsCancelled;

  /// No description provided for @cancelReasonArrived.
  ///
  /// In en, this message translates to:
  /// **'Your washer has already arrived, so this booking is not refundable.'**
  String get cancelReasonArrived;

  /// No description provided for @cancelReasonEnRoute.
  ///
  /// In en, this message translates to:
  /// **'Your washer is already on the way, so part of the amount is retained.'**
  String get cancelReasonEnRoute;

  /// No description provided for @cancelReasonFreeWindow.
  ///
  /// In en, this message translates to:
  /// **'Free cancellation — you are refunded in full.'**
  String get cancelReasonFreeWindow;

  /// No description provided for @cancelReasonInsideWindow.
  ///
  /// In en, this message translates to:
  /// **'This is inside the free cancellation window, so a portion is retained.'**
  String get cancelReasonInsideWindow;

  /// No description provided for @cancelReasonUnknown.
  ///
  /// In en, this message translates to:
  /// **'The amounts below are what you will be refunded.'**
  String get cancelReasonUnknown;

  /// No description provided for @payNow.
  ///
  /// In en, this message translates to:
  /// **'Pay now'**
  String get payNow;

  /// No description provided for @payAgain.
  ///
  /// In en, this message translates to:
  /// **'Try paying again'**
  String get payAgain;

  /// No description provided for @payUnavailable.
  ///
  /// In en, this message translates to:
  /// **'We cannot take this payment in the app just now. Contact support and we will sort it out.'**
  String get payUnavailable;

  /// No description provided for @payTaken.
  ///
  /// In en, this message translates to:
  /// **'Payment received. We are confirming it — this usually takes a moment.'**
  String get payTaken;

  /// No description provided for @payCouldNotStart.
  ///
  /// In en, this message translates to:
  /// **'We could not start the payment. Try again in a moment.'**
  String get payCouldNotStart;

  /// No description provided for @errorPaymentDeclined.
  ///
  /// In en, this message translates to:
  /// **'That payment did not go through. Nothing has been charged.'**
  String get errorPaymentDeclined;

  /// No description provided for @errorPaymentCancelled.
  ///
  /// In en, this message translates to:
  /// **'The payment was cancelled.'**
  String get errorPaymentCancelled;

  /// No description provided for @errorPaymentVerification.
  ///
  /// In en, this message translates to:
  /// **'We could not verify that payment. If money has left your account, contact support and we will trace it.'**
  String get errorPaymentVerification;

  /// No description provided for @errorCodNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'Cash is not available for this booking.'**
  String get errorCodNotAllowed;

  /// No description provided for @commonRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get commonRemove;

  /// No description provided for @commonKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep it'**
  String get commonKeep;

  /// No description provided for @addressesRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove this address?'**
  String get addressesRemoveTitle;

  /// No description provided for @addressesRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'Washes you have already had keep it. It will not be offered when you book again.'**
  String get addressesRemoveBody;

  /// No description provided for @vehiclesRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove this car?'**
  String get vehiclesRemoveTitle;

  /// No description provided for @vehiclesRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'Washes you have already had keep it. It will not be offered when you book again.'**
  String get vehiclesRemoveBody;

  /// No description provided for @errorInUse.
  ///
  /// In en, this message translates to:
  /// **'A booking that has not finished still needs this. Cancel or finish it first.'**
  String get errorInUse;

  /// No description provided for @removeFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not remove that. Try again.'**
  String get removeFailed;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navBookings.
  ///
  /// In en, this message translates to:
  /// **'Bookings'**
  String get navBookings;

  /// No description provided for @navAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get navAccount;

  /// No description provided for @accountTitle.
  ///
  /// In en, this message translates to:
  /// **'Your account'**
  String get accountTitle;

  /// No description provided for @homeThere.
  ///
  /// In en, this message translates to:
  /// **'there'**
  String get homeThere;

  /// No description provided for @homeNextWash.
  ///
  /// In en, this message translates to:
  /// **'Your next wash'**
  String get homeNextWash;

  /// No description provided for @homeNoBookingTitle.
  ///
  /// In en, this message translates to:
  /// **'No wash booked'**
  String get homeNoBookingTitle;

  /// No description provided for @homeNoBookingBody.
  ///
  /// In en, this message translates to:
  /// **'Book one and we will come to your car.'**
  String get homeNoBookingBody;

  /// No description provided for @homeQuickTitle.
  ///
  /// In en, this message translates to:
  /// **'Quick actions'**
  String get homeQuickTitle;

  /// No description provided for @pickLocationTitle.
  ///
  /// In en, this message translates to:
  /// **'Where exactly?'**
  String get pickLocationTitle;

  /// No description provided for @pickLocationMe.
  ///
  /// In en, this message translates to:
  /// **'Go to my location'**
  String get pickLocationMe;

  /// No description provided for @pickLocationChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking this spot…'**
  String get pickLocationChecking;

  /// No description provided for @pickLocationNotServed.
  ///
  /// In en, this message translates to:
  /// **'We do not wash here yet.'**
  String get pickLocationNotServed;

  /// No description provided for @pickLocationUse.
  ///
  /// In en, this message translates to:
  /// **'Use this spot'**
  String get pickLocationUse;

  /// No description provided for @addAddressSetOnMap.
  ///
  /// In en, this message translates to:
  /// **'Set the spot on a map'**
  String get addAddressSetOnMap;

  /// No description provided for @addAddressSpotSet.
  ///
  /// In en, this message translates to:
  /// **'Spot set on the map'**
  String get addAddressSpotSet;

  /// No description provided for @addAddressNeedsSpot.
  ///
  /// In en, this message translates to:
  /// **'Set the spot on the map first.'**
  String get addAddressNeedsSpot;

  /// No description provided for @pickLocationServed.
  ///
  /// In en, this message translates to:
  /// **'We wash in {zone}.'**
  String pickLocationServed(String zone);

  /// Opens the privacy policy on the website.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get accountPrivacy;

  /// Opens the terms on the website.
  ///
  /// In en, this message translates to:
  /// **'Terms of service'**
  String get accountTerms;

  /// Destructive action at the bottom of the account screen, and the confirm button.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get accountDelete;

  /// Title of the confirmation dialog.
  ///
  /// In en, this message translates to:
  /// **'Delete your account?'**
  String get accountDeleteTitle;

  /// Cancels deleting.
  ///
  /// In en, this message translates to:
  /// **'Keep my account'**
  String get accountDeleteKeep;

  /// Shown when deleting fails.
  ///
  /// In en, this message translates to:
  /// **'Your account could not be deleted. If a wash is under way, try again once it is finished.'**
  String get accountDeleteFailed;

  /// What deleting does, in the confirmation dialog.
  ///
  /// In en, this message translates to:
  /// **'We cancel any upcoming bookings and permanently remove your name, cars and addresses. Past bookings and invoices are kept because tax law requires it. This cannot be undone.'**
  String get accountDeleteBody;
}

class _AppStringsDelegate extends LocalizationsDelegate<AppStrings> {
  const _AppStringsDelegate();

  @override
  Future<AppStrings> load(Locale locale) {
    return SynchronousFuture<AppStrings>(lookupAppStrings(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'hi'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppStringsDelegate old) => false;
}

AppStrings lookupAppStrings(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppStringsEn();
    case 'hi':
      return AppStringsHi();
  }

  throw FlutterError(
    'AppStrings.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
