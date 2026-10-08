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

  /// No description provided for @authPhoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to work'**
  String get authPhoneTitle;

  /// No description provided for @authPhoneSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Use the number your area manager registered for you.'**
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
  /// **'By continuing you agree to the Washer Partner Terms.'**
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

  /// No description provided for @authOtpWrongWithAttempts.
  ///
  /// In en, this message translates to:
  /// **'That code is not right. {attempts} attempts left.'**
  String authOtpWrongWithAttempts(int attempts);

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
  /// **'Your details'**
  String get profileTitle;

  /// No description provided for @profileSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Customers see your name when you are assigned a job.'**
  String get profileSubtitle;

  /// No description provided for @profileNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Your name'**
  String get profileNameLabel;

  /// No description provided for @profileNameHint.
  ///
  /// In en, this message translates to:
  /// **'Ravi Pawar'**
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

  /// No description provided for @jobsTitle.
  ///
  /// In en, this message translates to:
  /// **'Your jobs'**
  String get jobsTitle;

  /// No description provided for @jobsGreeting.
  ///
  /// In en, this message translates to:
  /// **'Hello, {name}'**
  String jobsGreeting(String name);

  /// No description provided for @jobsStats.
  ///
  /// In en, this message translates to:
  /// **'{completed} jobs completed'**
  String jobsStats(int completed);

  /// No description provided for @jobsStatsRated.
  ///
  /// In en, this message translates to:
  /// **'{completed} jobs completed · {rating} ★'**
  String jobsStatsRated(int completed, String rating);

  /// No description provided for @jobsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No jobs right now'**
  String get jobsEmptyTitle;

  /// No description provided for @jobsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Offers will appear here when work is nearby.'**
  String get jobsEmptyBody;

  /// No description provided for @jobsYourWork.
  ///
  /// In en, this message translates to:
  /// **'Your work'**
  String get jobsYourWork;

  /// No description provided for @jobsSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get jobsSignOut;

  /// No description provided for @jobsEarnings.
  ///
  /// In en, this message translates to:
  /// **'Earnings'**
  String get jobsEarnings;

  /// No description provided for @jobsOfferTaken.
  ///
  /// In en, this message translates to:
  /// **'That job has already gone to someone else.'**
  String get jobsOfferTaken;

  /// No description provided for @jobsAlreadyBusy.
  ///
  /// In en, this message translates to:
  /// **'You already have a job at that time.'**
  String get jobsAlreadyBusy;

  /// No description provided for @jobsGenericError.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Pull down to refresh.'**
  String get jobsGenericError;

  /// No description provided for @offerNew.
  ///
  /// In en, this message translates to:
  /// **'New job'**
  String get offerNew;

  /// No description provided for @offerAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get offerAccept;

  /// No description provided for @offerDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get offerDecline;

  /// No description provided for @offerCollectCash.
  ///
  /// In en, this message translates to:
  /// **'Collect {amount} in cash'**
  String offerCollectCash(String amount);

  /// No description provided for @jobLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load this job'**
  String get jobLoadFailed;

  /// No description provided for @jobWrongCode.
  ///
  /// In en, this message translates to:
  /// **'That code is not right. Ask the customer to read it again.'**
  String get jobWrongCode;

  /// No description provided for @jobNotYours.
  ///
  /// In en, this message translates to:
  /// **'This job is no longer yours.'**
  String get jobNotYours;

  /// No description provided for @jobCallFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not place the call. Try again, or message support.'**
  String get jobCallFailed;

  /// No description provided for @jobMovedOn.
  ///
  /// In en, this message translates to:
  /// **'This job has moved on. Pull down to see where it stands.'**
  String get jobMovedOn;

  /// No description provided for @jobOfflineAction.
  ///
  /// In en, this message translates to:
  /// **'No connection. Your last action did not go through.'**
  String get jobOfflineAction;

  /// No description provided for @jobGenericError.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong.'**
  String get jobGenericError;

  /// No description provided for @jobAddressLater.
  ///
  /// In en, this message translates to:
  /// **'The full address appears when you set out.'**
  String get jobAddressLater;

  /// No description provided for @jobCallCustomer.
  ///
  /// In en, this message translates to:
  /// **'Call the customer'**
  String get jobCallCustomer;

  /// No description provided for @jobCollectCashBefore.
  ///
  /// In en, this message translates to:
  /// **'Collect {amount} in cash before you leave'**
  String jobCollectCashBefore(String amount);

  /// No description provided for @jobDepart.
  ///
  /// In en, this message translates to:
  /// **'I am on my way'**
  String get jobDepart;

  /// No description provided for @jobArrive.
  ///
  /// In en, this message translates to:
  /// **'I have arrived'**
  String get jobArrive;

  /// No description provided for @jobAskStartCode.
  ///
  /// In en, this message translates to:
  /// **'Ask for the start code'**
  String get jobAskStartCode;

  /// No description provided for @jobAskStartCodeHint.
  ///
  /// In en, this message translates to:
  /// **'The customer has a 6-digit code in their app.'**
  String get jobAskStartCodeHint;

  /// No description provided for @jobStart.
  ///
  /// In en, this message translates to:
  /// **'Start the wash'**
  String get jobStart;

  /// No description provided for @jobAskEndCode.
  ///
  /// In en, this message translates to:
  /// **'Ask for the completion code'**
  String get jobAskEndCode;

  /// No description provided for @jobAskEndCodeHint.
  ///
  /// In en, this message translates to:
  /// **'Show the customer the car, then ask for their code.'**
  String get jobAskEndCodeHint;

  /// No description provided for @jobFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish the job'**
  String get jobFinish;

  /// No description provided for @jobComplete.
  ///
  /// In en, this message translates to:
  /// **'Job complete'**
  String get jobComplete;

  /// No description provided for @jobStepOf.
  ///
  /// In en, this message translates to:
  /// **'Step {current} of {total}: {label}'**
  String jobStepOf(int current, int total, String label);

  /// No description provided for @jobSharingOn.
  ///
  /// In en, this message translates to:
  /// **'The customer can see you on the way.'**
  String get jobSharingOn;

  /// No description provided for @jobSharingOff.
  ///
  /// In en, this message translates to:
  /// **'The customer cannot see you. Turn on location for this app so they know you are coming.'**
  String get jobSharingOff;

  /// No description provided for @jobPhotosNeeded.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 more photo needed first} other{{count} more photos needed first}}'**
  String jobPhotosNeeded(int count);

  /// No description provided for @jobChecklistLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 checklist item left} other{{count} checklist items left}}'**
  String jobChecklistLeft(int count);

  /// No description provided for @jobUploadsPending.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 change still to upload — waiting for signal} other{{count} changes still to upload — waiting for signal}}'**
  String jobUploadsPending(int count);

  /// No description provided for @stepTravel.
  ///
  /// In en, this message translates to:
  /// **'On your way'**
  String get stepTravel;

  /// No description provided for @stepArrive.
  ///
  /// In en, this message translates to:
  /// **'At the address'**
  String get stepArrive;

  /// No description provided for @stepStart.
  ///
  /// In en, this message translates to:
  /// **'Start the wash'**
  String get stepStart;

  /// No description provided for @stepWork.
  ///
  /// In en, this message translates to:
  /// **'Finish the wash'**
  String get stepWork;

  /// No description provided for @stepDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get stepDone;

  /// No description provided for @checklistTitle.
  ///
  /// In en, this message translates to:
  /// **'Checklist'**
  String get checklistTitle;

  /// No description provided for @checklistOptional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get checklistOptional;

  /// No description provided for @checklistProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total}'**
  String checklistProgress(int done, int total);

  /// No description provided for @photosBefore.
  ///
  /// In en, this message translates to:
  /// **'Before photos'**
  String get photosBefore;

  /// No description provided for @photosAfter.
  ///
  /// In en, this message translates to:
  /// **'After photos'**
  String get photosAfter;

  /// No description provided for @photosProgress.
  ///
  /// In en, this message translates to:
  /// **'{taken} of {total}'**
  String photosProgress(int taken, int total);

  /// No description provided for @angleFront.
  ///
  /// In en, this message translates to:
  /// **'Front'**
  String get angleFront;

  /// No description provided for @angleRear.
  ///
  /// In en, this message translates to:
  /// **'Rear'**
  String get angleRear;

  /// No description provided for @angleLeft.
  ///
  /// In en, this message translates to:
  /// **'Left'**
  String get angleLeft;

  /// No description provided for @angleRight.
  ///
  /// In en, this message translates to:
  /// **'Right'**
  String get angleRight;

  /// No description provided for @angleInterior.
  ///
  /// In en, this message translates to:
  /// **'Inside'**
  String get angleInterior;

  /// No description provided for @angleOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get angleOther;

  /// No description provided for @washerStatusApplied.
  ///
  /// In en, this message translates to:
  /// **'Applied'**
  String get washerStatusApplied;

  /// No description provided for @washerStatusUnderReview.
  ///
  /// In en, this message translates to:
  /// **'Under review'**
  String get washerStatusUnderReview;

  /// No description provided for @washerStatusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get washerStatusActive;

  /// No description provided for @washerStatusPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get washerStatusPaused;

  /// No description provided for @washerStatusBlocked.
  ///
  /// In en, this message translates to:
  /// **'Blocked'**
  String get washerStatusBlocked;

  /// No description provided for @photoTake.
  ///
  /// In en, this message translates to:
  /// **'Take {angle} photo'**
  String photoTake(String angle);

  /// No description provided for @photoTaken.
  ///
  /// In en, this message translates to:
  /// **'{angle} photo taken. Retake'**
  String photoTaken(String angle);

  /// No description provided for @photoWaiting.
  ///
  /// In en, this message translates to:
  /// **'{angle} photo taken, waiting to upload. Retake'**
  String photoWaiting(String angle);

  /// No description provided for @earningsTitle.
  ///
  /// In en, this message translates to:
  /// **'Earnings'**
  String get earningsTitle;

  /// No description provided for @earningsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load your earnings'**
  String get earningsLoadFailed;

  /// No description provided for @earningsBalance.
  ///
  /// In en, this message translates to:
  /// **'Your balance'**
  String get earningsBalance;

  /// No description provided for @earningsUnpaid.
  ///
  /// In en, this message translates to:
  /// **'Not yet paid out'**
  String get earningsUnpaid;

  /// No description provided for @earningsCashHeld.
  ///
  /// In en, this message translates to:
  /// **'Cash you are holding'**
  String get earningsCashHeld;

  /// No description provided for @earningsCashNote.
  ///
  /// In en, this message translates to:
  /// **'Cash you collected counts against what we owe you. Hand it in and your next payout goes up by the same amount.'**
  String get earningsCashNote;

  /// No description provided for @earningsPayouts.
  ///
  /// In en, this message translates to:
  /// **'Payments to you'**
  String get earningsPayouts;

  /// No description provided for @earningsJobByJob.
  ///
  /// In en, this message translates to:
  /// **'Job by job'**
  String get earningsJobByJob;

  /// No description provided for @earningsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing yet'**
  String get earningsEmptyTitle;

  /// No description provided for @earningsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Finish a job and it appears here.'**
  String get earningsEmptyBody;

  /// No description provided for @earningsJobValue.
  ///
  /// In en, this message translates to:
  /// **'Job value'**
  String get earningsJobValue;

  /// No description provided for @earningsCommission.
  ///
  /// In en, this message translates to:
  /// **'Platform commission'**
  String get earningsCommission;

  /// No description provided for @earningsGstOnCommission.
  ///
  /// In en, this message translates to:
  /// **'GST on commission'**
  String get earningsGstOnCommission;

  /// No description provided for @earningsTcs.
  ///
  /// In en, this message translates to:
  /// **'TCS (GST §52)'**
  String get earningsTcs;

  /// No description provided for @earningsTds.
  ///
  /// In en, this message translates to:
  /// **'TDS (income tax §194-O)'**
  String get earningsTds;

  /// No description provided for @earningsPaidOut.
  ///
  /// In en, this message translates to:
  /// **'Paid out'**
  String get earningsPaidOut;

  /// No description provided for @earningsRef.
  ///
  /// In en, this message translates to:
  /// **'Ref {utr}'**
  String earningsRef(String utr);

  /// No description provided for @payoutQueued.
  ///
  /// In en, this message translates to:
  /// **'Queued'**
  String get payoutQueued;

  /// No description provided for @payoutOnItsWay.
  ///
  /// In en, this message translates to:
  /// **'On its way'**
  String get payoutOnItsWay;

  /// No description provided for @payoutPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get payoutPaid;

  /// No description provided for @payoutReturned.
  ///
  /// In en, this message translates to:
  /// **'Returned'**
  String get payoutReturned;

  /// No description provided for @payoutFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get payoutFailed;

  /// No description provided for @outboxWaiting.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 change waiting to upload. It will send when you have signal.} other{{count} changes waiting to upload. They will send when you have signal.}}'**
  String outboxWaiting(int count);

  /// No description provided for @outboxDead.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 change could not be uploaded. Tell your supervisor.} other{{count} changes could not be uploaded. Tell your supervisor.}}'**
  String outboxDead(int count);

  /// No description provided for @outboxRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get outboxRetry;

  /// No description provided for @notifyPromptTitle.
  ///
  /// In en, this message translates to:
  /// **'Do not miss a job'**
  String get notifyPromptTitle;

  /// No description provided for @notifyPromptBody.
  ///
  /// In en, this message translates to:
  /// **'Offers last 45 seconds. Without notifications you will only see them if the app is already open.'**
  String get notifyPromptBody;

  /// No description provided for @notifyPromptAction.
  ///
  /// In en, this message translates to:
  /// **'Turn on notifications'**
  String get notifyPromptAction;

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

  /// No description provided for @statusTitle.
  ///
  /// In en, this message translates to:
  /// **'Your account'**
  String get statusTitle;

  /// No description provided for @statusSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get statusSignOut;

  /// No description provided for @statusLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load your account'**
  String get statusLoadFailed;

  /// No description provided for @statusLoadFailedBody.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get statusLoadFailedBody;

  /// No description provided for @statusNotAppliedTitle.
  ///
  /// In en, this message translates to:
  /// **'You have not applied yet'**
  String get statusNotAppliedTitle;

  /// No description provided for @statusNotAppliedBody.
  ///
  /// In en, this message translates to:
  /// **'Speak to your area manager to get set up.'**
  String get statusNotAppliedBody;

  /// No description provided for @statusIdentityVerified.
  ///
  /// In en, this message translates to:
  /// **'Identity verified'**
  String get statusIdentityVerified;

  /// No description provided for @statusApprovedToWork.
  ///
  /// In en, this message translates to:
  /// **'Approved to work'**
  String get statusApprovedToWork;

  /// No description provided for @statusRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get statusRefresh;

  /// No description provided for @statusAppliedTitle.
  ///
  /// In en, this message translates to:
  /// **'Application received'**
  String get statusAppliedTitle;

  /// No description provided for @statusAppliedBody.
  ///
  /// In en, this message translates to:
  /// **'We will call you to verify your identity. You can start taking jobs as soon as you are approved.'**
  String get statusAppliedBody;

  /// No description provided for @statusUnderReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'We are reviewing your documents'**
  String get statusUnderReviewTitle;

  /// No description provided for @statusUnderReviewBody.
  ///
  /// In en, this message translates to:
  /// **'This usually takes a working day. We will notify you.'**
  String get statusUnderReviewBody;

  /// No description provided for @statusPausedTitle.
  ///
  /// In en, this message translates to:
  /// **'Your account is paused'**
  String get statusPausedTitle;

  /// No description provided for @statusPausedBody.
  ///
  /// In en, this message translates to:
  /// **'Contact support to start taking jobs again.'**
  String get statusPausedBody;

  /// No description provided for @statusBlockedTitle.
  ///
  /// In en, this message translates to:
  /// **'Your account is blocked'**
  String get statusBlockedTitle;

  /// No description provided for @statusBlockedBody.
  ///
  /// In en, this message translates to:
  /// **'Contact support if you believe this is a mistake.'**
  String get statusBlockedBody;

  /// No description provided for @navJobs.
  ///
  /// In en, this message translates to:
  /// **'Jobs'**
  String get navJobs;

  /// No description provided for @navEarnings.
  ///
  /// In en, this message translates to:
  /// **'Earnings'**
  String get navEarnings;

  /// No description provided for @navAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get navAccount;

  /// No description provided for @jobNavigate.
  ///
  /// In en, this message translates to:
  /// **'Directions'**
  String get jobNavigate;

  /// No description provided for @jobNavigateFailed.
  ///
  /// In en, this message translates to:
  /// **'No maps app could open that.'**
  String get jobNavigateFailed;

  /// No description provided for @jobsGreetingFallback.
  ///
  /// In en, this message translates to:
  /// **'there'**
  String get jobsGreetingFallback;

  /// No description provided for @commonJob.
  ///
  /// In en, this message translates to:
  /// **'Job'**
  String get commonJob;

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

  /// No description provided for @gateChecklistLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 checklist item left} other{{count} checklist items left}}'**
  String gateChecklistLeft(int count);

  /// No description provided for @gatePhotosNeeded.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 more photo needed first} other{{count} more photos needed first}}'**
  String gatePhotosNeeded(int count);

  /// No description provided for @gateUploadsPending.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 change still to upload — waiting for signal} other{{count} changes still to upload — waiting for signal}}'**
  String gateUploadsPending(int count);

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

  /// Opens the support page on the website.
  ///
  /// In en, this message translates to:
  /// **'Help and support'**
  String get accountHelp;

  /// What deleting does, in the confirmation dialog.
  ///
  /// In en, this message translates to:
  /// **'You stop receiving jobs, and your name and details are permanently removed. Records of the jobs you did and your earnings are kept because tax law requires it. This cannot be undone.'**
  String get accountDeleteBody;

  /// Heading of the washer application form.
  ///
  /// In en, this message translates to:
  /// **'Apply to wash with WASHIT'**
  String get applyTitle;

  /// What applying involves.
  ///
  /// In en, this message translates to:
  /// **'Tell us how you travel and where you want to work. We will verify your identity and tell you here once you are approved.'**
  String get applyBody;

  /// Label above the vehicle choices.
  ///
  /// In en, this message translates to:
  /// **'You travel on'**
  String get applyVehicleLabel;

  /// Vehicle choice.
  ///
  /// In en, this message translates to:
  /// **'Bike'**
  String get applyVehicleBike;

  /// Vehicle choice.
  ///
  /// In en, this message translates to:
  /// **'Scooter'**
  String get applyVehicleScooter;

  /// Vehicle choice.
  ///
  /// In en, this message translates to:
  /// **'Van'**
  String get applyVehicleVan;

  /// Label above the area choices.
  ///
  /// In en, this message translates to:
  /// **'Areas you want to work in'**
  String get applyAreasLabel;

  /// Sends the application.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get applySubmit;

  /// Shown when applying fails.
  ///
  /// In en, this message translates to:
  /// **'Your application could not be sent. Check your connection and try again.'**
  String get applyFailed;

  /// Shown when a customer's number signs in to the washer app.
  ///
  /// In en, this message translates to:
  /// **'This number is a customer account'**
  String get statusCustomerNumberTitle;

  /// Shown when a customer's number signs in to the washer app.
  ///
  /// In en, this message translates to:
  /// **'Each number can be either a customer or a washer. To work with WASHIT, sign out and use a different number. This one keeps working in the WASHIT app.'**
  String get statusCustomerNumberBody;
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
