// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_strings.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppStringsEn extends AppStrings {
  AppStringsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'WASHIT';

  @override
  String get commonContinue => 'Continue';

  @override
  String get commonTryAgain => 'Check your connection and try again.';

  @override
  String get commonOffline =>
      'No connection. Check your network and try again.';

  @override
  String get commonSaveFailed => 'Could not save that. Try again.';

  @override
  String get commonAddress => 'Address';

  @override
  String get commonTotal => 'Total';

  @override
  String get commonSubtotal => 'Subtotal';

  @override
  String get commonRoundOff => 'Round off';

  @override
  String get commonTravelFee => 'Travel fee';

  @override
  String get commonSurge => 'Surge';

  @override
  String get commonPrice => 'Price';

  @override
  String get commonAddons => 'Add-ons';

  @override
  String get commonCoupon => 'Coupon';

  @override
  String gstAt(String rate) {
    return 'GST @$rate%';
  }

  @override
  String surgeAtPeak(String multiplier) {
    return '${multiplier}x peak';
  }

  @override
  String get authPhoneTitle => 'What is your number?';

  @override
  String get authPhoneSubtitle =>
      'We will text you a code to confirm it is you.';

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
      'By continuing you agree to our Terms and Privacy Policy.';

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
  String get authOtpWrong => 'That code is not right.';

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
  String get profileTitle => 'Almost there';

  @override
  String get profileSubtitle => 'Your washer will greet you by name.';

  @override
  String get profileNameLabel => 'Your name';

  @override
  String get profileNameHint => 'Asha Menon';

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
  String get onboardTitle1 => 'We come to your car';

  @override
  String get onboardBody1 =>
      'No queues, no drive to a wash centre. Book at your address and stay where you are.';

  @override
  String get onboardTitle2 => 'Pick a time that suits';

  @override
  String get onboardBody2 =>
      'Choose a slot up to a week ahead. We tell you exactly who is coming, and when.';

  @override
  String get onboardTitle3 => 'Watch them arrive';

  @override
  String get onboardBody3 =>
      'Follow your washer on the map, with a live estimate of when they will reach you.';

  @override
  String get onboardTitle4 => 'See the difference';

  @override
  String get onboardBody4 =>
      'Every wash is documented with before and after photos, from four angles.';

  @override
  String get onboardTitle5 => 'Pay how you like';

  @override
  String get onboardBody5 => 'UPI, card or cash when the job is done.';

  @override
  String homeGreeting(String name) {
    return 'Hello, $name';
  }

  @override
  String get homeBookWash => 'Book a wash';

  @override
  String get homeVehicles => 'Your vehicles';

  @override
  String get homeAddresses => 'Your addresses';

  @override
  String get homeBookings => 'Your bookings';

  @override
  String get homeNotifications => 'Notifications';

  @override
  String get homeHelp => 'Help';

  @override
  String get homeSignOut => 'Sign out';

  @override
  String get homeLoadFailed => 'Could not load your account';

  @override
  String get homeNoProfile => 'No profile found';

  @override
  String get homeNoProfileBody => 'Sign out and back in to finish setting up.';

  @override
  String get vehiclesTitle => 'Your vehicles';

  @override
  String get vehiclesAdd => 'Add vehicle';

  @override
  String get vehiclesAddAnother => 'Add another vehicle';

  @override
  String get vehiclesLoadFailed => 'Could not load your vehicles';

  @override
  String get vehiclesEmptyTitle => 'Add a vehicle first';

  @override
  String get vehiclesEmptyBody => 'We need to know what we are washing.';

  @override
  String get addressesTitle => 'Your addresses';

  @override
  String get addressesAdd => 'Add address';

  @override
  String get addressesAddAnother => 'Add another address';

  @override
  String get addressesLoadFailed => 'Could not load your addresses';

  @override
  String get addressesEmptyTitle => 'No addresses yet';

  @override
  String get addressesEmptyBody => 'Add where you would like your car washed.';

  @override
  String get addressesStepEmptyTitle => 'Add an address first';

  @override
  String get addressesStepEmptyBody =>
      'We come to you, so we need to know where.';

  @override
  String get addAddressLabel => 'Label';

  @override
  String get addAddressLabelHint => 'Home';

  @override
  String get addAddressLine1 => 'Flat, building, street';

  @override
  String get addAddressLine1Hint => '12 Hill Road';

  @override
  String get addAddressArea => 'Area (optional)';

  @override
  String get addAddressAreaHint => 'Bandra West';

  @override
  String get addAddressLandmark => 'Landmark (optional)';

  @override
  String get addAddressLandmarkHint => 'Near Mehboob Studio';

  @override
  String get addAddressLandmarkHelper => 'Helps your washer find you faster.';

  @override
  String get addAddressPincode => 'PIN code';

  @override
  String get addAddressPincodeInvalid => 'Enter a six-digit PIN code';

  @override
  String get addAddressParking => 'Parking notes (optional)';

  @override
  String get addAddressParkingHint => 'Basement 2, pillar 14';

  @override
  String get addAddressParkingHelper =>
      'Only shared once a washer is on the way.';

  @override
  String get addAddressSave => 'Save address';

  @override
  String get addAddressRequired => 'Required';

  @override
  String addAddressServed(String zone) {
    return 'We wash in $zone.';
  }

  @override
  String get addAddressNotServed =>
      'We do not wash here yet. We will let you know when we do.';

  @override
  String get addAddressNotServedSave =>
      'Save it anyway and we will tell you when we do.';

  @override
  String get addAddressNotServedNotify => 'We will let you know when we do.';

  @override
  String get addAddressSaveFailed =>
      'Could not save this address. Please try again.';

  @override
  String get bookStepVehicle => 'Which car?';

  @override
  String get bookStepService => 'What kind of wash?';

  @override
  String get bookStepAddress => 'Where are you?';

  @override
  String get bookStepSlot => 'When suits you?';

  @override
  String get bookStepReview => 'Review and pay';

  @override
  String get serviceLoadFailed => 'Could not load our services';

  @override
  String get serviceNoneTitle => 'Nothing available for this vehicle';

  @override
  String serviceNoneBody(String vehicleClass) {
    return 'We do not currently wash a $vehicleClass.';
  }

  @override
  String get serviceChooseVehicleFirst => 'Choose a vehicle first';

  @override
  String get serviceAddonsTitle => 'Add anything else?';

  @override
  String get serviceAddonsBody => 'Optional extras, priced for your vehicle.';

  @override
  String get slotChooseAddressFirst => 'Choose an address first';

  @override
  String get slotNotServedTitle => 'We do not wash here yet';

  @override
  String get slotNotServedBody =>
      'Pick another address, or let us know and we will tell you when we reach you.';

  @override
  String get slotLoadFailed => 'Could not load available times';

  @override
  String get slotNoneTitle => 'No times available';

  @override
  String get slotNoneBody => 'We are fully booked here for the next week.';

  @override
  String get slotNoneTodayTitle => 'Nothing on this day';

  @override
  String get slotNoneTodayBody => 'Try another date.';

  @override
  String slotArrivalWindow(String start, String end) {
    return 'Your washer will arrive between $start and $end.';
  }

  @override
  String get dayToday => 'Today';

  @override
  String get dayTomorrow => 'Tomorrow';

  @override
  String get dayYesterday => 'Yesterday';

  @override
  String whenDayTime(String day, String time) {
    return '$day, $time';
  }

  @override
  String get reviewPriceFailed => 'Could not price your booking';

  @override
  String get reviewIncompleteTitle => 'Something is missing';

  @override
  String get reviewIncompleteBody => 'Go back and complete the earlier steps.';

  @override
  String get reviewCouponPrompt => 'Have a coupon?';

  @override
  String get reviewCouponHint => 'FIRST50';

  @override
  String get reviewCouponApply => 'Apply';

  @override
  String get reviewCouponApplied => 'Applied';

  @override
  String get reviewCouponRemove => 'Remove';

  @override
  String reviewCouponLine(String code) {
    return 'Coupon $code';
  }

  @override
  String get reviewPayHow => 'How would you like to pay?';

  @override
  String get reviewPayOnline => 'Pay online';

  @override
  String get reviewPayCash => 'Cash on completion';

  @override
  String get reviewTerms =>
      'By confirming you agree to our Terms of Service and Privacy Policy. Free cancellation until 2 hours before your slot.';

  @override
  String reviewConfirmCash(String amount) {
    return 'Confirm · pay $amount in cash';
  }

  @override
  String reviewPayNow(String amount) {
    return 'Pay $amount';
  }

  @override
  String get reviewSlotTaken =>
      'That time was just taken. Please pick another.';

  @override
  String get reviewSlotGone =>
      'That time is no longer available. Please pick another.';

  @override
  String get reviewConfirmFailed =>
      'Could not confirm your booking. Please try again.';

  @override
  String get bookingsTitle => 'Your bookings';

  @override
  String get bookingsLoadFailed => 'Could not load your bookings';

  @override
  String get bookingsEmptyTitle => 'No bookings yet';

  @override
  String get bookingsEmptyBody =>
      'Your washes will appear here once you book one.';

  @override
  String bookingsAtTime(String day, String time) {
    return '$day, $time';
  }

  @override
  String get bookingTitle => 'Your booking';

  @override
  String get bookingLoadFailed => 'Could not load this booking';

  @override
  String get bookingMove => 'Move to another time';

  @override
  String get bookingCancel => 'Cancel booking';

  @override
  String get bookingInvoice => 'View invoice';

  @override
  String get bookingRate => 'Rate this wash';

  @override
  String get bookingRated => 'You rated this wash';

  @override
  String get bookingPaymentPending =>
      'Payment is not wired up yet — that is the next milestone. Your booking is held.';

  @override
  String get cancelTitle => 'Cancel this booking?';

  @override
  String get cancelRefund => 'Refunded to you';

  @override
  String get cancelFee => 'Cancellation fee';

  @override
  String get cancelWalletCredit => 'Wallet credit';

  @override
  String get cancelKeep => 'Keep booking';

  @override
  String get cancelConfirm => 'Cancel it';

  @override
  String get cancelTooLate => 'This booking can no longer be cancelled.';

  @override
  String get cancelFailed => 'Could not cancel. Please try again.';

  @override
  String get rescheduleTitle => 'Move this wash';

  @override
  String get rescheduleTerms =>
      'You keep the same price and the same booking code. One move per booking, up to two hours before your slot.';

  @override
  String get rescheduleLoadFailed => 'Could not load times';

  @override
  String get rescheduleNoneTitle => 'No other times';

  @override
  String get rescheduleNoneBody =>
      'Nothing else is open in your area right now.';

  @override
  String get rescheduleConfirm => 'Move to this time';

  @override
  String get rescheduleRefused =>
      'That time cannot be used for this booking. It may be full, cost more than you paid, or this booking may already have been moved once.';

  @override
  String get rescheduleSlotGone => 'That time has just gone.';

  @override
  String get rescheduleOffline => 'No connection. Nothing was changed.';

  @override
  String get rescheduleFailed => 'Could not move it. Nothing was changed.';

  @override
  String get rateTitle => 'How was the wash?';

  @override
  String rateSubtitleNamed(String name) {
    return '$name will see this.';
  }

  @override
  String get rateSubtitleAnon => 'Your rating is shared with your washer.';

  @override
  String get rateComment => 'Anything to add? (optional)';

  @override
  String get rateOnce => 'You can rate a wash once.';

  @override
  String get rateSend => 'Send rating';

  @override
  String rateStars(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stars',
      one: '1 star',
    );
    return '$_temp0';
  }

  @override
  String get rateAlready => 'This wash has already been rated.';

  @override
  String get rateOffline => 'No connection. Try again in a moment.';

  @override
  String get trackTitle => 'Track your wash';

  @override
  String get trackYourWasher => 'Your washer';

  @override
  String get trackOnTheWay => 'On the way';

  @override
  String get trackWaitingForLocation => 'Waiting for your washer’s location.';

  @override
  String trackLastSeen(String ago) {
    return 'Last seen $ago ago. Their signal may have dropped.';
  }

  @override
  String get trackMovingTowards => 'Moving towards you.';

  @override
  String get trackArrivingNow => 'Arriving now';

  @override
  String trackMinutesAway(int minutes) {
    return 'About $minutes minutes away';
  }

  @override
  String trackMetresAway(int metres) {
    return '$metres m away';
  }

  @override
  String trackKmAway(String km) {
    return '$km km away';
  }

  @override
  String get trackArrivedTitle => 'Your washer is here';

  @override
  String get trackArrivedBody => 'Share your start code to begin.';

  @override
  String get trackStartCodeLabel => 'Your start code';

  @override
  String get trackCompleteCodeLabel => 'Your finish code';

  @override
  String get trackCodeHint => 'Read it out to your washer.';

  @override
  String get trackCodeAnother => 'Show another code';

  @override
  String get trackCodeFailed => 'Could not fetch your code. Tap to try again.';

  @override
  String get trackInProgressTitle => 'Wash in progress';

  @override
  String get trackInProgressBody =>
      'Share your finish code when they are done.';

  @override
  String get trackAssignedTitle => 'Washer assigned';

  @override
  String get trackAssignedBody => 'They will set out shortly.';

  @override
  String get trackDoneTitle => 'All done';

  @override
  String get trackDoneBody => 'Thanks for using WASHIT.';

  @override
  String get trackStepBooked => 'Booked';

  @override
  String get trackStepAssigned => 'Washer assigned';

  @override
  String get trackStepEnRoute => 'On the way';

  @override
  String get trackStepArrived => 'Arrived';

  @override
  String get trackStepWashing => 'Washing';

  @override
  String get trackStepDone => 'Done';

  @override
  String trackStepDoneState(String step) {
    return '$step, done';
  }

  @override
  String trackStepPendingState(String step) {
    return '$step, not yet';
  }

  @override
  String get agoMoments => 'moments';

  @override
  String agoMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String agoHours(int hours) {
    return '$hours h';
  }

  @override
  String get invoiceTitle => 'Invoice';

  @override
  String get invoiceLoadFailed => 'Could not load your invoice';

  @override
  String get invoiceNoneTitle => 'No invoice yet';

  @override
  String get invoiceNoneBody =>
      'An invoice is issued when the wash is finished.';

  @override
  String get invoiceTaxInvoice => 'Tax invoice';

  @override
  String get invoiceCreditNote => 'Credit note';

  @override
  String get invoiceNumberCopied => 'Invoice number copied';

  @override
  String get invoiceCancelled => 'Cancelled by a later credit note.';

  @override
  String get invoiceFrom => 'From';

  @override
  String get invoiceTo => 'To';

  @override
  String get invoiceGstin => 'GSTIN';

  @override
  String get invoiceYourGstin => 'Your GSTIN';

  @override
  String get invoicePlaceOfSupply => 'Place of supply';

  @override
  String get invoiceSac => 'SAC';

  @override
  String get invoiceFinancialYear => 'Financial year';

  @override
  String get invoiceTaxableValue => 'Taxable value';

  @override
  String get invoiceCgst => 'CGST';

  @override
  String get invoiceSgst => 'SGST';

  @override
  String get invoiceIgst => 'IGST';

  @override
  String get invoiceReverseCharge => 'Tax payable under reverse charge.';

  @override
  String get notifyPromptTitle => 'Know when we arrive';

  @override
  String get notifyPromptBody =>
      'We will tell you when your washer sets out, arrives and finishes. Nothing else.';

  @override
  String get notifyPromptAction => 'Turn on notifications';

  @override
  String get notifySettingsTitle => 'Notifications';

  @override
  String get notifyBlockedByOs =>
      'Notifications are switched off for this app in your phone’s settings. Nothing below will reach you until you turn them back on there.';

  @override
  String get notifyMarketingTitle => 'Offers and news';

  @override
  String get notifyMarketingBody =>
      'Discounts and occasional updates. Never during the night.';

  @override
  String get notifyAlwaysOnTitle => 'Always on';

  @override
  String get notifyAlwaysOnBody =>
      'We will always tell you when your washer is on the way, when they arrive, when the wash is done, and about anything to do with your money. These are part of the service rather than marketing, so there is no switch for them.';

  @override
  String get notifyNotSaved => 'No connection. Your choice was not saved.';

  @override
  String get supportTitle => 'Help';

  @override
  String get supportAsk => 'Ask for help';

  @override
  String get supportLoadFailed => 'Could not load your messages';

  @override
  String get supportEmptyTitle => 'Nothing to see here';

  @override
  String get supportEmptyBody =>
      'If something goes wrong with a wash, ask us here and we will answer in this app.';

  @override
  String get supportAddMessage => 'Add a message';

  @override
  String get supportSend => 'Send';

  @override
  String get supportClosed => 'This conversation is closed.';

  @override
  String get supportClosedRefused =>
      'This conversation is closed. Start a new one.';

  @override
  String get supportNotSent => 'No connection. Your message was not sent.';

  @override
  String get supportSendFailed => 'Could not send that.';

  @override
  String get supportNewTitle => 'What has happened?';

  @override
  String get supportCategoryJob => 'Something about a wash';

  @override
  String get supportCategoryBilling => 'A charge or a refund';

  @override
  String get supportCategoryAccount => 'My account';

  @override
  String get supportCategoryOther => 'Something else';

  @override
  String get supportSubject => 'In a few words';

  @override
  String get supportBody => 'Tell us what happened';

  @override
  String get supportTooMany =>
      'You already have several conversations open. Reply on one of those instead — we read them all.';

  @override
  String get supportStatusOpen => 'Open';

  @override
  String get supportStatusPending => 'We have replied';

  @override
  String get supportStatusResolved => 'Resolved';

  @override
  String get supportStatusClosed => 'Closed';

  @override
  String get languageTitle => 'Language';

  @override
  String get languageSystem => 'Match my phone';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageHindi => 'हिन्दी';

  @override
  String get vehiclesEmptyListTitle => 'No vehicles yet';

  @override
  String get vehiclesEmptyListBody => 'Add the car you would like washed.';

  @override
  String get addVehicleMake => 'Make';

  @override
  String get addVehicleMakeHint => 'Honda';

  @override
  String get addVehicleModelHint => 'City';

  @override
  String get addVehicleModel => 'Model';

  @override
  String get addVehicleRegistration => 'Registration number';

  @override
  String get addVehicleRegistrationHint => 'MH12AB1234';

  @override
  String get addVehicleRegistrationInvalid =>
      'Use the format MH12AB1234 or 22BH1234A';

  @override
  String get addVehicleColour => 'Colour (optional)';

  @override
  String get addVehicleColourHint => 'White';

  @override
  String get addVehicleType => 'Vehicle type';

  @override
  String get addVehicleTypeHelper => 'This decides the price of every service.';

  @override
  String get addVehicleSave => 'Save vehicle';

  @override
  String get addVehicleDuplicate => 'You have already added this vehicle.';

  @override
  String get addVehicleSaveFailed =>
      'Could not save this vehicle. Please try again.';

  @override
  String get onboardBody5Full =>
      'UPI, card or cash when the job is done. A GST invoice either way.';

  @override
  String get onboardStart => 'Get started';

  @override
  String get onboardSkip => 'Skip';

  @override
  String get onboardNext => 'Next';

  @override
  String authOtpWrongWithAttempts(int attempts) {
    return 'That code is not right. $attempts attempts left.';
  }

  @override
  String get bookingTrack => 'Track your wash';

  @override
  String addressNearLandmark(String landmark) {
    return 'near $landmark';
  }

  @override
  String get addressesDefaultSuffix => ', default';

  @override
  String get bookingStatusDraft => 'Not submitted';

  @override
  String get bookingStatusPendingPayment => 'Awaiting payment';

  @override
  String get bookingStatusConfirmed => 'Confirmed';

  @override
  String get bookingStatusInProgress => 'Washing now';

  @override
  String get bookingStatusCompleted => 'Completed';

  @override
  String get bookingStatusCancelled => 'Cancelled';

  @override
  String get bookingStatusCancelledByOps => 'Cancelled by us';

  @override
  String get bookingStatusMissed => 'Missed';

  @override
  String get bookingStatusWasherNoShow => 'Washer did not arrive';

  @override
  String get bookingStatusPaymentFailed => 'Payment failed';

  @override
  String get bookingStatusDisputed => 'Under review';

  @override
  String get commonWash => 'Wash';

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
  String get cancelReasonOpsCancelled =>
      'We cancelled this booking, so you are refunded in full and credited for the inconvenience.';

  @override
  String get cancelReasonArrived =>
      'Your washer has already arrived, so this booking is not refundable.';

  @override
  String get cancelReasonEnRoute =>
      'Your washer is already on the way, so part of the amount is retained.';

  @override
  String get cancelReasonFreeWindow =>
      'Free cancellation — you are refunded in full.';

  @override
  String get cancelReasonInsideWindow =>
      'This is inside the free cancellation window, so a portion is retained.';

  @override
  String get cancelReasonUnknown =>
      'The amounts below are what you will be refunded.';

  @override
  String get payNow => 'Pay now';

  @override
  String get payAgain => 'Try paying again';

  @override
  String get payUnavailable =>
      'We cannot take this payment in the app just now. Contact support and we will sort it out.';

  @override
  String get payTaken =>
      'Payment received. We are confirming it — this usually takes a moment.';

  @override
  String get payCouldNotStart =>
      'We could not start the payment. Try again in a moment.';

  @override
  String get errorPaymentDeclined =>
      'That payment did not go through. Nothing has been charged.';

  @override
  String get errorPaymentCancelled => 'The payment was cancelled.';

  @override
  String get errorPaymentVerification =>
      'We could not verify that payment. If money has left your account, contact support and we will trace it.';

  @override
  String get errorCodNotAllowed => 'Cash is not available for this booking.';

  @override
  String get commonRemove => 'Remove';

  @override
  String get commonKeep => 'Keep it';

  @override
  String get addressesRemoveTitle => 'Remove this address?';

  @override
  String get addressesRemoveBody =>
      'Washes you have already had keep it. It will not be offered when you book again.';

  @override
  String get vehiclesRemoveTitle => 'Remove this car?';

  @override
  String get vehiclesRemoveBody =>
      'Washes you have already had keep it. It will not be offered when you book again.';

  @override
  String get errorInUse =>
      'A booking that has not finished still needs this. Cancel or finish it first.';

  @override
  String get removeFailed => 'Could not remove that. Try again.';

  @override
  String get navHome => 'Home';

  @override
  String get navBookings => 'Bookings';

  @override
  String get navAccount => 'Account';

  @override
  String get accountTitle => 'Your account';

  @override
  String get homeThere => 'there';

  @override
  String get homeNextWash => 'Your next wash';

  @override
  String get homeNoBookingTitle => 'No wash booked';

  @override
  String get homeNoBookingBody => 'Book one and we will come to your car.';

  @override
  String get homeQuickTitle => 'Quick actions';

  @override
  String get pickLocationTitle => 'Where exactly?';

  @override
  String get pickLocationMe => 'Go to my location';

  @override
  String get pickLocationChecking => 'Checking this spot…';

  @override
  String get pickLocationNotServed => 'We do not wash here yet.';

  @override
  String get pickLocationUse => 'Use this spot';

  @override
  String get addAddressSetOnMap => 'Set the spot on a map';

  @override
  String get addAddressSpotSet => 'Spot set on the map';

  @override
  String get addAddressNeedsSpot => 'Set the spot on the map first.';

  @override
  String pickLocationServed(String zone) {
    return 'We wash in $zone.';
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
  String get accountDeleteBody =>
      'We cancel any upcoming bookings and permanently remove your name, cars and addresses. Past bookings and invoices are kept because tax law requires it. This cannot be undone.';
}
