// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_strings.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppStringsEn extends AppStrings {
  AppStringsEn([String locale = 'en']) : super(locale);

  @override
  String get commonContinue => 'Continue';

  @override
  String get commonTryAgain => 'Check your connection and try again.';

  @override
  String get commonOffline =>
      'No connection. Check your network and try again.';

  @override
  String get authPhoneTitle => 'Sign in to work';

  @override
  String get authPhoneSubtitle =>
      'Use the number your area manager registered for you.';

  @override
  String get authPhoneLabel => 'Mobile number';

  @override
  String get authPhoneSend => 'Send code';

  @override
  String get authPhoneInvalid => 'Enter a valid Indian mobile number';

  @override
  String get authPhoneRateLimited => 'Too many attempts. Try again shortly.';

  @override
  String authPhoneRateLimitedIn(int seconds) {
    return 'Too many attempts. Try again in ${seconds}s.';
  }

  @override
  String get authPhoneTerms =>
      'By continuing you agree to the Washer Partner Terms.';

  @override
  String get authOtpTitle => 'Enter the code';

  @override
  String authOtpSentTo(String phone) {
    return 'Sent to $phone';
  }

  @override
  String get authOtpYourNumber => 'your number';

  @override
  String get authOtpResend => 'Resend code';

  @override
  String authOtpWrongWithAttempts(int attempts) {
    return 'That code is not right. $attempts attempts left.';
  }

  @override
  String get authOtpExpired => 'That code has expired. Request a new one.';

  @override
  String get authOtpWait => 'Please wait before requesting another code.';

  @override
  String authOtpAnotherIn(int seconds) {
    return 'Another code in ${seconds}s.';
  }

  @override
  String get authOtpOffline => 'No connection. Check your network.';

  @override
  String get profileTitle => 'Your details';

  @override
  String get profileSubtitle =>
      'Customers see your name when you are assigned a job.';

  @override
  String get profileNameLabel => 'Your name';

  @override
  String get profileNameHint => 'Ravi Pawar';

  @override
  String get profileNameRequired => 'Please enter your name';

  @override
  String get profileEmailLabel => 'Email (optional)';

  @override
  String get profileEmailHelper => 'For invoices and receipts.';

  @override
  String get profileSessionExpired =>
      'Your session expired. Please sign in again.';

  @override
  String get profileSaveFailed =>
      'Could not save your details. Please try again.';

  @override
  String get jobsTitle => 'Your jobs';

  @override
  String jobsGreeting(String name) {
    return 'Hello, $name';
  }

  @override
  String jobsStats(int completed) {
    return '$completed jobs completed';
  }

  @override
  String jobsStatsRated(int completed, String rating) {
    return '$completed jobs completed · $rating ★';
  }

  @override
  String get jobsEmptyTitle => 'No jobs right now';

  @override
  String get jobsEmptyBody => 'Offers will appear here when work is nearby.';

  @override
  String get jobsYourWork => 'Your work';

  @override
  String get jobsSignOut => 'Sign out';

  @override
  String get jobsEarnings => 'Earnings';

  @override
  String get jobsOfferTaken => 'That job has already gone to someone else.';

  @override
  String get jobsAlreadyBusy => 'You already have a job at that time.';

  @override
  String get jobsGenericError => 'Something went wrong. Pull down to refresh.';

  @override
  String get offerNew => 'New job';

  @override
  String get offerAccept => 'Accept';

  @override
  String get offerDecline => 'Decline';

  @override
  String offerCollectCash(String amount) {
    return 'Collect $amount in cash';
  }

  @override
  String get jobLoadFailed => 'Could not load this job';

  @override
  String get jobWrongCode =>
      'That code is not right. Ask the customer to read it again.';

  @override
  String get jobNotYours => 'This job is no longer yours.';

  @override
  String get jobCallFailed =>
      'Could not place the call. Try again, or message support.';

  @override
  String get jobMovedOn =>
      'This job has moved on. Pull down to see where it stands.';

  @override
  String get jobOfflineAction =>
      'No connection. Your last action did not go through.';

  @override
  String get jobGenericError => 'Something went wrong.';

  @override
  String get jobAddressLater => 'The full address appears when you set out.';

  @override
  String get jobCallCustomer => 'Call the customer';

  @override
  String jobCollectCashBefore(String amount) {
    return 'Collect $amount in cash before you leave';
  }

  @override
  String get jobDepart => 'I am on my way';

  @override
  String get jobArrive => 'I have arrived';

  @override
  String get jobAskStartCode => 'Ask for the start code';

  @override
  String get jobAskStartCodeHint =>
      'The customer has a 6-digit code in their app.';

  @override
  String get jobStart => 'Start the wash';

  @override
  String get jobAskEndCode => 'Ask for the completion code';

  @override
  String get jobAskEndCodeHint =>
      'Show the customer the car, then ask for their code.';

  @override
  String get jobFinish => 'Finish the job';

  @override
  String get jobComplete => 'Job complete';

  @override
  String jobStepOf(int current, int total, String label) {
    return 'Step $current of $total: $label';
  }

  @override
  String get jobSharingOn => 'The customer can see you on the way.';

  @override
  String get jobSharingOff =>
      'The customer cannot see you. Turn on location for this app so they know you are coming.';

  @override
  String jobPhotosNeeded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more photos needed first',
      one: '1 more photo needed first',
    );
    return '$_temp0';
  }

  @override
  String jobChecklistLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count checklist items left',
      one: '1 checklist item left',
    );
    return '$_temp0';
  }

  @override
  String jobUploadsPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes still to upload — waiting for signal',
      one: '1 change still to upload — waiting for signal',
    );
    return '$_temp0';
  }

  @override
  String get stepTravel => 'On your way';

  @override
  String get stepArrive => 'At the address';

  @override
  String get stepStart => 'Start the wash';

  @override
  String get stepWork => 'Finish the wash';

  @override
  String get stepDone => 'Done';

  @override
  String get checklistTitle => 'Checklist';

  @override
  String get checklistOptional => 'Optional';

  @override
  String checklistProgress(int done, int total) {
    return '$done of $total';
  }

  @override
  String get photosBefore => 'Before photos';

  @override
  String get photosAfter => 'After photos';

  @override
  String photosProgress(int taken, int total) {
    return '$taken of $total';
  }

  @override
  String get angleFront => 'Front';

  @override
  String get angleRear => 'Rear';

  @override
  String get angleLeft => 'Left';

  @override
  String get angleRight => 'Right';

  @override
  String get angleInterior => 'Inside';

  @override
  String get angleOther => 'Other';

  @override
  String get washerStatusApplied => 'Applied';

  @override
  String get washerStatusUnderReview => 'Under review';

  @override
  String get washerStatusActive => 'Active';

  @override
  String get washerStatusPaused => 'Paused';

  @override
  String get washerStatusBlocked => 'Blocked';

  @override
  String photoTake(String angle) {
    return 'Take $angle photo';
  }

  @override
  String photoTaken(String angle) {
    return '$angle photo taken. Retake';
  }

  @override
  String photoWaiting(String angle) {
    return '$angle photo taken, waiting to upload. Retake';
  }

  @override
  String get earningsTitle => 'Earnings';

  @override
  String get earningsLoadFailed => 'Could not load your earnings';

  @override
  String get earningsBalance => 'Your balance';

  @override
  String get earningsUnpaid => 'Not yet paid out';

  @override
  String get earningsCashHeld => 'Cash you are holding';

  @override
  String get earningsCashNote =>
      'Cash you collected counts against what we owe you. Hand it in and your next payout goes up by the same amount.';

  @override
  String get earningsPayouts => 'Payments to you';

  @override
  String get earningsJobByJob => 'Job by job';

  @override
  String get earningsEmptyTitle => 'Nothing yet';

  @override
  String get earningsEmptyBody => 'Finish a job and it appears here.';

  @override
  String get earningsJobValue => 'Job value';

  @override
  String get earningsCommission => 'Platform commission';

  @override
  String get earningsGstOnCommission => 'GST on commission';

  @override
  String get earningsTcs => 'TCS (GST §52)';

  @override
  String get earningsTds => 'TDS (income tax §194-O)';

  @override
  String get earningsPaidOut => 'Paid out';

  @override
  String earningsRef(String utr) {
    return 'Ref $utr';
  }

  @override
  String get payoutQueued => 'Queued';

  @override
  String get payoutOnItsWay => 'On its way';

  @override
  String get payoutPaid => 'Paid';

  @override
  String get payoutReturned => 'Returned';

  @override
  String get payoutFailed => 'Failed';

  @override
  String outboxWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count changes waiting to upload. They will send when you have signal.',
      one: '1 change waiting to upload. It will send when you have signal.',
    );
    return '$_temp0';
  }

  @override
  String outboxDead(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes could not be uploaded. Tell your supervisor.',
      one: '1 change could not be uploaded. Tell your supervisor.',
    );
    return '$_temp0';
  }

  @override
  String get outboxRetry => 'Retry';

  @override
  String get notifyPromptTitle => 'Do not miss a job';

  @override
  String get notifyPromptBody =>
      'Offers last 45 seconds. Without notifications you will only see them if the app is already open.';

  @override
  String get notifyPromptAction => 'Turn on notifications';

  @override
  String get languageTitle => 'Language';

  @override
  String get languageSystem => 'Match my phone';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageHindi => 'हिन्दी';

  @override
  String get statusTitle => 'Your account';

  @override
  String get statusSignOut => 'Sign out';

  @override
  String get statusLoadFailed => 'Could not load your account';

  @override
  String get statusLoadFailedBody => 'Check your connection and try again.';

  @override
  String get statusNotAppliedTitle => 'You have not applied yet';

  @override
  String get statusNotAppliedBody =>
      'Speak to your area manager to get set up.';

  @override
  String get statusIdentityVerified => 'Identity verified';

  @override
  String get statusApprovedToWork => 'Approved to work';

  @override
  String get statusRefresh => 'Refresh';

  @override
  String get statusAppliedTitle => 'Application received';

  @override
  String get statusAppliedBody =>
      'We will call you to verify your identity. You can start taking jobs as soon as you are approved.';

  @override
  String get statusUnderReviewTitle => 'We are reviewing your documents';

  @override
  String get statusUnderReviewBody =>
      'This usually takes a working day. We will notify you.';

  @override
  String get statusPausedTitle => 'Your account is paused';

  @override
  String get statusPausedBody => 'Contact support to start taking jobs again.';

  @override
  String get statusBlockedTitle => 'Your account is blocked';

  @override
  String get statusBlockedBody =>
      'Contact support if you believe this is a mistake.';

  @override
  String get navJobs => 'Jobs';

  @override
  String get navEarnings => 'Earnings';

  @override
  String get navAccount => 'Account';

  @override
  String get jobNavigate => 'Directions';

  @override
  String get jobNavigateFailed => 'No maps app could open that.';

  @override
  String get jobsGreetingFallback => 'there';

  @override
  String get commonJob => 'Job';

  @override
  String durationMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes min',
      one: '1 min',
    );
    return '$_temp0';
  }

  @override
  String durationHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours hr',
      one: '1 hr',
    );
    return '$_temp0';
  }

  @override
  String durationHoursMinutes(int hours, int minutes) {
    return '$hours hr $minutes min';
  }

  @override
  String gateChecklistLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count checklist items left',
      one: '1 checklist item left',
    );
    return '$_temp0';
  }

  @override
  String gatePhotosNeeded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more photos needed first',
      one: '1 more photo needed first',
    );
    return '$_temp0';
  }

  @override
  String gateUploadsPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes still to upload — waiting for signal',
      one: '1 change still to upload — waiting for signal',
    );
    return '$_temp0';
  }

  @override
  String get accountPrivacy => 'Privacy policy';

  @override
  String get accountTerms => 'Terms of service';

  @override
  String get accountDelete => 'Delete account';

  @override
  String get accountDeleteTitle => 'Delete your account?';

  @override
  String get accountDeleteKeep => 'Keep my account';

  @override
  String get accountDeleteFailed =>
      'Your account could not be deleted. If a wash is under way, try again once it is finished.';

  @override
  String get accountHelp => 'Help and support';

  @override
  String get accountDeleteBody =>
      'You stop receiving jobs, and your name and details are permanently removed. Records of the jobs you did and your earnings are kept because tax law requires it. This cannot be undone.';

  @override
  String get applyTitle => 'Apply to wash with WASHIT';

  @override
  String get applyBody =>
      'Tell us how you travel and where you want to work. We will verify your identity and tell you here once you are approved.';

  @override
  String get applyVehicleLabel => 'You travel on';

  @override
  String get applyVehicleBike => 'Bike';

  @override
  String get applyVehicleScooter => 'Scooter';

  @override
  String get applyVehicleVan => 'Van';

  @override
  String get applyAreasLabel => 'Areas you want to work in';

  @override
  String get applySubmit => 'Apply';

  @override
  String get applyFailed =>
      'Your application could not be sent. Check your connection and try again.';

  @override
  String get statusCustomerNumberTitle => 'This number is a customer account';

  @override
  String get statusCustomerNumberBody =>
      'Each number can be either a customer or a washer. To work with WASHIT, sign out and use a different number. This one keeps working in the WASHIT app.';
}
