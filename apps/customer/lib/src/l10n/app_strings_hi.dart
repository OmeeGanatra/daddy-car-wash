// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_strings.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppStringsHi extends AppStrings {
  AppStringsHi([String locale = 'hi']) : super(locale);

  @override
  String get appTitle => 'WASHIT';

  @override
  String get commonContinue => 'आगे बढ़ें';

  @override
  String get commonTryAgain => 'अपना नेटवर्क देखकर फिर कोशिश करें।';

  @override
  String get commonOffline => 'इंटरनेट नहीं है। नेटवर्क देखकर फिर कोशिश करें।';

  @override
  String get commonSaveFailed => 'सेव नहीं हो पाया। फिर कोशिश करें।';

  @override
  String get commonAddress => 'पता';

  @override
  String get commonTotal => 'कुल';

  @override
  String get commonSubtotal => 'उप-योग';

  @override
  String get commonRoundOff => 'राउंड ऑफ़';

  @override
  String get commonTravelFee => 'आने का शुल्क';

  @override
  String get commonSurge => 'अतिरिक्त शुल्क';

  @override
  String get commonPrice => 'दाम';

  @override
  String get commonAddons => 'अतिरिक्त सेवाएँ';

  @override
  String get commonCoupon => 'कूपन';

  @override
  String gstAt(String rate) {
    return 'जीएसटी @$rate%';
  }

  @override
  String surgeAtPeak(String multiplier) {
    return '${multiplier}x व्यस्त समय';
  }

  @override
  String get authPhoneTitle => 'आपका नंबर क्या है?';

  @override
  String get authPhoneSubtitle => 'पुष्टि के लिए हम आपको एक कोड भेजेंगे।';

  @override
  String get authPhoneLabel => 'मोबाइल नंबर';

  @override
  String get authPhoneSend => 'कोड भेजें';

  @override
  String get authPhoneInvalid => 'सही भारतीय मोबाइल नंबर डालें';

  @override
  String get authPhoneRateLimited =>
      'बहुत बार कोशिश हुई। थोड़ी देर बाद फिर कोशिश करें।';

  @override
  String authPhoneRateLimitedIn(int seconds) {
    return 'बहुत बार कोशिश हुई। $seconds सेकंड बाद फिर कोशिश करें।';
  }

  @override
  String get authPhoneTerms =>
      'आगे बढ़ने पर आप हमारी शर्तें और प्राइवेसी पॉलिसी स्वीकार करते हैं।';

  @override
  String get authOtpTitle => 'कोड डालें';

  @override
  String authOtpSentTo(String phone) {
    return '$phone पर भेजा गया';
  }

  @override
  String get authOtpYourNumber => 'आपके नंबर';

  @override
  String get authOtpResend => 'कोड दोबारा भेजें';

  @override
  String get authOtpWrong => 'यह कोड सही नहीं है।';

  @override
  String get authOtpExpired => 'इस कोड की समय-सीमा बीत गई। नया कोड मँगाएँ।';

  @override
  String get authOtpWait => 'नया कोड माँगने से पहले थोड़ा रुकें।';

  @override
  String authOtpAnotherIn(int seconds) {
    return 'नया कोड $seconds सेकंड में।';
  }

  @override
  String get authOtpOffline => 'इंटरनेट नहीं है। नेटवर्क देखें।';

  @override
  String get profileTitle => 'बस थोड़ा और';

  @override
  String get profileSubtitle => 'आपका वॉशर आपको नाम से बुलाएगा।';

  @override
  String get profileNameLabel => 'आपका नाम';

  @override
  String get profileNameHint => 'आशा मेनन';

  @override
  String get profileNameRequired => 'कृपया अपना नाम डालें';

  @override
  String get profileEmailLabel => 'ईमेल (ज़रूरी नहीं)';

  @override
  String get profileEmailHelper => 'बिल और रसीद के लिए।';

  @override
  String get profileSessionExpired =>
      'आपका सेशन खत्म हो गया। दोबारा साइन इन करें।';

  @override
  String get profileSaveFailed =>
      'आपकी जानकारी सेव नहीं हो पाई। फिर कोशिश करें।';

  @override
  String get onboardTitle1 => 'हम आपकी कार तक आते हैं';

  @override
  String get onboardBody1 =>
      'न कतार, न वॉश सेंटर तक जाना। अपने पते पर बुक करें और जहाँ हैं वहीं रहें।';

  @override
  String get onboardTitle2 => 'अपने हिसाब से समय चुनें';

  @override
  String get onboardBody2 =>
      'एक हफ़्ते आगे तक का समय चुनें। कौन आ रहा है और कब, हम पहले ही बता देते हैं।';

  @override
  String get onboardTitle3 => 'आते हुए देखें';

  @override
  String get onboardBody3 =>
      'अपने वॉशर को नक्शे पर देखें, और जानें कि वे कब तक पहुँचेंगे।';

  @override
  String get onboardTitle4 => 'फ़र्क़ ख़ुद देखें';

  @override
  String get onboardBody4 =>
      'हर वॉश की पहले और बाद की तस्वीरें, चारों तरफ़ से।';

  @override
  String get onboardTitle5 => 'जैसे चाहें भुगतान करें';

  @override
  String get onboardBody5 => 'यूपीआई, कार्ड, या काम पूरा होने पर नकद।';

  @override
  String homeGreeting(String name) {
    return 'नमस्ते, $name';
  }

  @override
  String get homeBookWash => 'वॉश बुक करें';

  @override
  String get homeVehicles => 'आपकी गाड़ियाँ';

  @override
  String get homeAddresses => 'आपके पते';

  @override
  String get homeBookings => 'आपकी बुकिंग';

  @override
  String get homeNotifications => 'सूचनाएँ';

  @override
  String get homeHelp => 'मदद';

  @override
  String get homeSignOut => 'साइन आउट';

  @override
  String get homeLoadFailed => 'आपका अकाउंट नहीं खुल पाया';

  @override
  String get homeNoProfile => 'प्रोफ़ाइल नहीं मिली';

  @override
  String get homeNoProfileBody => 'साइन आउट करके दोबारा साइन इन करें।';

  @override
  String get vehiclesTitle => 'आपकी गाड़ियाँ';

  @override
  String get vehiclesAdd => 'गाड़ी जोड़ें';

  @override
  String get vehiclesAddAnother => 'एक और गाड़ी जोड़ें';

  @override
  String get vehiclesLoadFailed => 'आपकी गाड़ियाँ नहीं आ पाईं';

  @override
  String get vehiclesEmptyTitle => 'पहले एक गाड़ी जोड़ें';

  @override
  String get vehiclesEmptyBody =>
      'हमें पता होना चाहिए कि कौन सी गाड़ी धोनी है।';

  @override
  String get addressesTitle => 'आपके पते';

  @override
  String get addressesAdd => 'पता जोड़ें';

  @override
  String get addressesAddAnother => 'एक और पता जोड़ें';

  @override
  String get addressesLoadFailed => 'आपके पते नहीं आ पाए';

  @override
  String get addressesEmptyTitle => 'अभी कोई पता नहीं';

  @override
  String get addressesEmptyBody => 'बताइए कार कहाँ धुलवानी है।';

  @override
  String get addressesStepEmptyTitle => 'पहले एक पता जोड़ें';

  @override
  String get addressesStepEmptyBody =>
      'हम आपके पास आते हैं, तो जगह पता होनी चाहिए।';

  @override
  String get addAddressLabel => 'नाम';

  @override
  String get addAddressLabelHint => 'घर';

  @override
  String get addAddressLine1 => 'फ़्लैट, बिल्डिंग, सड़क';

  @override
  String get addAddressLine1Hint => '12 हिल रोड';

  @override
  String get addAddressArea => 'इलाक़ा (ज़रूरी नहीं)';

  @override
  String get addAddressAreaHint => 'बांद्रा वेस्ट';

  @override
  String get addAddressLandmark => 'लैंडमार्क (ज़रूरी नहीं)';

  @override
  String get addAddressLandmarkHint => 'महबूब स्टूडियो के पास';

  @override
  String get addAddressLandmarkHelper => 'इससे वॉशर आपको जल्दी ढूँढ़ लेगा।';

  @override
  String get addAddressPincode => 'पिन कोड';

  @override
  String get addAddressPincodeInvalid => 'छह अंकों का पिन कोड डालें';

  @override
  String get addAddressParking => 'पार्किंग की जानकारी (ज़रूरी नहीं)';

  @override
  String get addAddressParkingHint => 'बेसमेंट 2, पिलर 14';

  @override
  String get addAddressParkingHelper => 'यह तभी दिखेगा जब वॉशर रास्ते में हो।';

  @override
  String get addAddressSave => 'पता सेव करें';

  @override
  String get addAddressRequired => 'ज़रूरी है';

  @override
  String addAddressServed(String zone) {
    return 'हम $zone में सेवा देते हैं।';
  }

  @override
  String get addAddressNotServed =>
      'हम अभी यहाँ वॉश नहीं करते। जब शुरू करेंगे, आपको बता देंगे।';

  @override
  String get addAddressNotServedSave =>
      'फिर भी सेव करें, शुरू होते ही हम बता देंगे।';

  @override
  String get addAddressNotServedNotify =>
      'जब शुरू करेंगे तब हम आपको बता देंगे।';

  @override
  String get addAddressSaveFailed => 'यह पता सेव नहीं हो पाया। फिर कोशिश करें।';

  @override
  String get bookStepVehicle => 'कौन सी गाड़ी?';

  @override
  String get bookStepService => 'किस तरह का वॉश?';

  @override
  String get bookStepAddress => 'आप कहाँ हैं?';

  @override
  String get bookStepSlot => 'कौन सा समय ठीक रहेगा?';

  @override
  String get bookStepReview => 'देखें और भुगतान करें';

  @override
  String get serviceLoadFailed => 'हमारी सेवाएँ नहीं आ पाईं';

  @override
  String get serviceNoneTitle => 'इस गाड़ी के लिए कुछ उपलब्ध नहीं';

  @override
  String serviceNoneBody(String vehicleClass) {
    return '$vehicleClass के लिए हम अभी सेवा नहीं देते।';
  }

  @override
  String get serviceChooseVehicleFirst => 'पहले गाड़ी चुनें';

  @override
  String get serviceAddonsTitle => 'कुछ और जोड़ना है?';

  @override
  String get serviceAddonsBody =>
      'अतिरिक्त सेवाएँ, आपकी गाड़ी के हिसाब से दाम।';

  @override
  String get slotChooseAddressFirst => 'पहले पता चुनें';

  @override
  String get slotNotServedTitle => 'यहाँ हम अभी सेवा नहीं देते';

  @override
  String get slotNotServedBody =>
      'दूसरा पता चुनें, या हमें बताएँ — जब हम वहाँ पहुँचेंगे तो बता देंगे।';

  @override
  String get slotLoadFailed => 'उपलब्ध समय नहीं आ पाया';

  @override
  String get slotNoneTitle => 'कोई समय उपलब्ध नहीं';

  @override
  String get slotNoneBody => 'अगले हफ़्ते तक यहाँ सब बुक हो चुका है।';

  @override
  String get slotNoneTodayTitle => 'इस दिन कुछ नहीं';

  @override
  String get slotNoneTodayBody => 'कोई और तारीख़ देखें।';

  @override
  String slotArrivalWindow(String start, String end) {
    return 'आपका वॉशर $start से $end के बीच आएगा।';
  }

  @override
  String get dayToday => 'आज';

  @override
  String get dayTomorrow => 'कल';

  @override
  String get dayYesterday => 'बीता कल';

  @override
  String whenDayTime(String day, String time) {
    return '$day, $time';
  }

  @override
  String get reviewPriceFailed => 'आपकी बुकिंग का दाम नहीं निकल पाया';

  @override
  String get reviewIncompleteTitle => 'कुछ छूट रहा है';

  @override
  String get reviewIncompleteBody => 'पीछे जाकर पिछले चरण पूरे करें।';

  @override
  String get reviewCouponPrompt => 'कूपन है?';

  @override
  String get reviewCouponHint => 'FIRST50';

  @override
  String get reviewCouponApply => 'लगाएँ';

  @override
  String get reviewCouponApplied => 'लग गया';

  @override
  String get reviewCouponRemove => 'हटाएँ';

  @override
  String reviewCouponLine(String code) {
    return 'कूपन $code';
  }

  @override
  String get reviewPayHow => 'भुगतान कैसे करेंगे?';

  @override
  String get reviewPayOnline => 'ऑनलाइन भुगतान';

  @override
  String get reviewPayCash => 'काम पूरा होने पर नकद';

  @override
  String get reviewTerms =>
      'पुष्टि करने पर आप हमारी सेवा शर्तें और प्राइवेसी पॉलिसी स्वीकार करते हैं। समय से 2 घंटे पहले तक रद्द करना मुफ़्त है।';

  @override
  String reviewConfirmCash(String amount) {
    return 'पक्का करें · $amount नकद';
  }

  @override
  String reviewPayNow(String amount) {
    return '$amount का भुगतान करें';
  }

  @override
  String get reviewSlotTaken =>
      'यह समय अभी-अभी किसी और ने ले लिया। दूसरा चुनें।';

  @override
  String get reviewSlotGone => 'यह समय अब उपलब्ध नहीं है। दूसरा चुनें।';

  @override
  String get reviewConfirmFailed =>
      'आपकी बुकिंग पक्की नहीं हो पाई। फिर कोशिश करें।';

  @override
  String get bookingsTitle => 'आपकी बुकिंग';

  @override
  String get bookingsLoadFailed => 'आपकी बुकिंग नहीं आ पाई';

  @override
  String get bookingsEmptyTitle => 'अभी कोई बुकिंग नहीं';

  @override
  String get bookingsEmptyBody => 'बुक करते ही आपके वॉश यहाँ दिखेंगे।';

  @override
  String bookingsAtTime(String day, String time) {
    return '$day, $time';
  }

  @override
  String get bookingTitle => 'आपकी बुकिंग';

  @override
  String get bookingLoadFailed => 'यह बुकिंग नहीं खुल पाई';

  @override
  String get bookingMove => 'समय बदलें';

  @override
  String get bookingCancel => 'बुकिंग रद्द करें';

  @override
  String get bookingInvoice => 'बिल देखें';

  @override
  String get bookingRate => 'इस वॉश को रेटिंग दें';

  @override
  String get bookingRated => 'आपने इस वॉश को रेटिंग दी है';

  @override
  String get bookingPaymentPending =>
      'भुगतान अभी जुड़ा नहीं है — वह अगला चरण है। आपकी बुकिंग सुरक्षित है।';

  @override
  String get cancelTitle => 'यह बुकिंग रद्द करें?';

  @override
  String get cancelRefund => 'आपको वापस';

  @override
  String get cancelFee => 'रद्द करने का शुल्क';

  @override
  String get cancelWalletCredit => 'वॉलेट में जमा';

  @override
  String get cancelKeep => 'रहने दें';

  @override
  String get cancelConfirm => 'रद्द करें';

  @override
  String get cancelTooLate => 'यह बुकिंग अब रद्द नहीं हो सकती।';

  @override
  String get cancelFailed => 'रद्द नहीं हो पाई। फिर कोशिश करें।';

  @override
  String get rescheduleTitle => 'इस वॉश का समय बदलें';

  @override
  String get rescheduleTerms =>
      'दाम और बुकिंग कोड वही रहेंगे। हर बुकिंग में एक बार, समय से 2 घंटे पहले तक।';

  @override
  String get rescheduleLoadFailed => 'समय नहीं आ पाए';

  @override
  String get rescheduleNoneTitle => 'कोई दूसरा समय नहीं';

  @override
  String get rescheduleNoneBody => 'आपके इलाक़े में अभी और कुछ खाली नहीं है।';

  @override
  String get rescheduleConfirm => 'इस समय पर ले जाएँ';

  @override
  String get rescheduleRefused =>
      'यह समय इस बुकिंग के लिए नहीं चल सकता। हो सकता है वह भर चुका हो, आपके दिए दाम से महँगा हो, या यह बुकिंग पहले ही एक बार बदली जा चुकी हो।';

  @override
  String get rescheduleSlotGone => 'यह समय अभी-अभी चला गया।';

  @override
  String get rescheduleOffline => 'इंटरनेट नहीं है। कुछ नहीं बदला।';

  @override
  String get rescheduleFailed => 'समय नहीं बदल पाया। कुछ नहीं बदला।';

  @override
  String get rateTitle => 'वॉश कैसा रहा?';

  @override
  String rateSubtitleNamed(String name) {
    return '$name इसे देखेंगे।';
  }

  @override
  String get rateSubtitleAnon => 'आपकी रेटिंग आपके वॉशर को दिखेगी।';

  @override
  String get rateComment => 'कुछ और कहना है? (ज़रूरी नहीं)';

  @override
  String get rateOnce => 'रेटिंग एक ही बार दी जा सकती है।';

  @override
  String get rateSend => 'रेटिंग भेजें';

  @override
  String rateStars(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count सितारे',
      one: '1 सितारा',
    );
    return '$_temp0';
  }

  @override
  String get rateAlready => 'इस वॉश को रेटिंग दी जा चुकी है।';

  @override
  String get rateOffline => 'इंटरनेट नहीं है। थोड़ी देर में फिर कोशिश करें।';

  @override
  String get trackTitle => 'अपना वॉश देखें';

  @override
  String get trackYourWasher => 'आपका वॉशर';

  @override
  String get trackOnTheWay => 'रास्ते में';

  @override
  String get trackWaitingForLocation => 'वॉशर की लोकेशन का इंतज़ार है।';

  @override
  String trackLastSeen(String ago) {
    return '$ago पहले दिखे थे। शायद उनका नेटवर्क चला गया है।';
  }

  @override
  String get trackMovingTowards => 'आपकी तरफ़ आ रहे हैं।';

  @override
  String get trackArrivingNow => 'बस पहुँचने वाले हैं';

  @override
  String trackMinutesAway(int minutes) {
    return 'लगभग $minutes मिनट दूर';
  }

  @override
  String trackMetresAway(int metres) {
    return '$metres मीटर दूर';
  }

  @override
  String trackKmAway(String km) {
    return '$km किमी दूर';
  }

  @override
  String get trackArrivedTitle => 'आपका वॉशर आ गया है';

  @override
  String get trackArrivedBody => 'शुरू करने के लिए अपना कोड बताएँ।';

  @override
  String get trackStartCodeLabel => 'शुरू करने का कोड';

  @override
  String get trackCompleteCodeLabel => 'ख़त्म करने का कोड';

  @override
  String get trackCodeHint => 'अपने वॉशर को पढ़कर सुनाएँ।';

  @override
  String get trackCodeAnother => 'दूसरा कोड दिखाएँ';

  @override
  String get trackCodeFailed =>
      'कोड नहीं मिल सका। दोबारा कोशिश करने के लिए टैप करें।';

  @override
  String get trackInProgressTitle => 'वॉश चल रहा है';

  @override
  String get trackInProgressBody => 'काम पूरा होने पर ख़त्म करने का कोड बताएँ।';

  @override
  String get trackAssignedTitle => 'वॉशर तय हो गया';

  @override
  String get trackAssignedBody => 'वे थोड़ी देर में निकलेंगे।';

  @override
  String get trackDoneTitle => 'हो गया';

  @override
  String get trackDoneBody => 'WASHIT चुनने के लिए धन्यवाद।';

  @override
  String get trackStepBooked => 'बुक हुआ';

  @override
  String get trackStepAssigned => 'वॉशर तय हुआ';

  @override
  String get trackStepEnRoute => 'रास्ते में';

  @override
  String get trackStepArrived => 'पहुँच गए';

  @override
  String get trackStepWashing => 'धुलाई';

  @override
  String get trackStepDone => 'पूरा';

  @override
  String trackStepDoneState(String step) {
    return '$step, हो गया';
  }

  @override
  String trackStepPendingState(String step) {
    return '$step, अभी नहीं';
  }

  @override
  String get agoMoments => 'कुछ पल';

  @override
  String agoMinutes(int minutes) {
    return '$minutes मिनट';
  }

  @override
  String agoHours(int hours) {
    return '$hours घंटे';
  }

  @override
  String get invoiceTitle => 'बिल';

  @override
  String get invoiceLoadFailed => 'आपका बिल नहीं खुल पाया';

  @override
  String get invoiceNoneTitle => 'अभी कोई बिल नहीं';

  @override
  String get invoiceNoneBody => 'वॉश पूरा होने पर बिल बनता है।';

  @override
  String get invoiceTaxInvoice => 'टैक्स इनवॉइस';

  @override
  String get invoiceCreditNote => 'क्रेडिट नोट';

  @override
  String get invoiceNumberCopied => 'बिल नंबर कॉपी हो गया';

  @override
  String get invoiceCancelled => 'बाद के क्रेडिट नोट से रद्द किया गया।';

  @override
  String get invoiceFrom => 'किससे';

  @override
  String get invoiceTo => 'किसे';

  @override
  String get invoiceGstin => 'जीएसटीआईएन';

  @override
  String get invoiceYourGstin => 'आपका जीएसटीआईएन';

  @override
  String get invoicePlaceOfSupply => 'आपूर्ति का स्थान';

  @override
  String get invoiceSac => 'एसएसी';

  @override
  String get invoiceFinancialYear => 'वित्त वर्ष';

  @override
  String get invoiceTaxableValue => 'कर योग्य मूल्य';

  @override
  String get invoiceCgst => 'सीजीएसटी';

  @override
  String get invoiceSgst => 'एसजीएसटी';

  @override
  String get invoiceIgst => 'आईजीएसटी';

  @override
  String get invoiceReverseCharge => 'कर रिवर्स चार्ज के तहत देय है।';

  @override
  String get notifyPromptTitle => 'पता रहे कि हम कब पहुँच रहे हैं';

  @override
  String get notifyPromptBody =>
      'वॉशर के निकलने, पहुँचने और काम पूरा होने पर हम बताएँगे। और कुछ नहीं।';

  @override
  String get notifyPromptAction => 'सूचनाएँ चालू करें';

  @override
  String get notifySettingsTitle => 'सूचनाएँ';

  @override
  String get notifyBlockedByOs =>
      'आपके फ़ोन की सेटिंग में इस ऐप की सूचनाएँ बंद हैं। जब तक वहाँ चालू नहीं करेंगे, नीचे का कुछ भी आप तक नहीं पहुँचेगा।';

  @override
  String get notifyMarketingTitle => 'ऑफ़र और ख़बरें';

  @override
  String get notifyMarketingBody =>
      'छूट और कभी-कभार की जानकारी। रात में कभी नहीं।';

  @override
  String get notifyAlwaysOnTitle => 'हमेशा चालू';

  @override
  String get notifyAlwaysOnBody =>
      'वॉशर कब रास्ते में है, कब पहुँचा, वॉश कब पूरा हुआ, और आपके पैसे से जुड़ी हर बात हम हमेशा बताएँगे। ये सेवा का हिस्सा हैं, विज्ञापन नहीं — इसलिए इन्हें बंद करने का विकल्प नहीं है।';

  @override
  String get notifyNotSaved => 'इंटरनेट नहीं है। आपका चुनाव सेव नहीं हुआ।';

  @override
  String get supportTitle => 'मदद';

  @override
  String get supportAsk => 'मदद माँगें';

  @override
  String get supportLoadFailed => 'आपके संदेश नहीं आ पाए';

  @override
  String get supportEmptyTitle => 'यहाँ अभी कुछ नहीं';

  @override
  String get supportEmptyBody =>
      'वॉश में कोई दिक़्क़त हो तो यहाँ पूछें — हम इसी ऐप में जवाब देंगे।';

  @override
  String get supportAddMessage => 'संदेश जोड़ें';

  @override
  String get supportSend => 'भेजें';

  @override
  String get supportClosed => 'यह बातचीत बंद हो चुकी है।';

  @override
  String get supportClosedRefused => 'यह बातचीत बंद हो चुकी है। नई शुरू करें।';

  @override
  String get supportNotSent => 'इंटरनेट नहीं है। आपका संदेश नहीं गया।';

  @override
  String get supportSendFailed => 'संदेश नहीं भेजा जा सका।';

  @override
  String get supportNewTitle => 'क्या हुआ?';

  @override
  String get supportCategoryJob => 'वॉश से जुड़ी बात';

  @override
  String get supportCategoryBilling => 'पैसे या रिफ़ंड की बात';

  @override
  String get supportCategoryAccount => 'मेरा अकाउंट';

  @override
  String get supportCategoryOther => 'कुछ और';

  @override
  String get supportSubject => 'थोड़े शब्दों में';

  @override
  String get supportBody => 'बताइए क्या हुआ';

  @override
  String get supportTooMany =>
      'आपकी कई बातचीत पहले से खुली हैं। उन्हीं में से किसी पर जवाब दें — हम सब पढ़ते हैं।';

  @override
  String get supportStatusOpen => 'खुली है';

  @override
  String get supportStatusPending => 'हमने जवाब दिया है';

  @override
  String get supportStatusResolved => 'हल हो गई';

  @override
  String get supportStatusClosed => 'बंद';

  @override
  String get languageTitle => 'भाषा';

  @override
  String get languageSystem => 'फ़ोन के हिसाब से';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageHindi => 'हिन्दी';

  @override
  String get vehiclesEmptyListTitle => 'अभी कोई गाड़ी नहीं';

  @override
  String get vehiclesEmptyListBody => 'जो कार धुलवानी है वह जोड़ें।';

  @override
  String get addVehicleMake => 'कंपनी';

  @override
  String get addVehicleMakeHint => 'होंडा';

  @override
  String get addVehicleModelHint => 'सिटी';

  @override
  String get addVehicleModel => 'मॉडल';

  @override
  String get addVehicleRegistration => 'गाड़ी नंबर';

  @override
  String get addVehicleRegistrationHint => 'MH12AB1234';

  @override
  String get addVehicleRegistrationInvalid =>
      'MH12AB1234 या 22BH1234A जैसा नंबर डालें';

  @override
  String get addVehicleColour => 'रंग (ज़रूरी नहीं)';

  @override
  String get addVehicleColourHint => 'सफ़ेद';

  @override
  String get addVehicleType => 'गाड़ी का प्रकार';

  @override
  String get addVehicleTypeHelper => 'इसी से हर सेवा का दाम तय होता है।';

  @override
  String get addVehicleSave => 'गाड़ी सेव करें';

  @override
  String get addVehicleDuplicate => 'यह गाड़ी आप पहले ही जोड़ चुके हैं।';

  @override
  String get addVehicleSaveFailed =>
      'यह गाड़ी सेव नहीं हो पाई। फिर कोशिश करें।';

  @override
  String get onboardBody5Full =>
      'यूपीआई, कार्ड, या काम पूरा होने पर नकद। जीएसटी बिल हर हाल में।';

  @override
  String get onboardStart => 'शुरू करें';

  @override
  String get onboardSkip => 'छोड़ें';

  @override
  String get onboardNext => 'आगे';

  @override
  String authOtpWrongWithAttempts(int attempts) {
    return 'यह कोड सही नहीं है। $attempts कोशिशें बाकी हैं।';
  }

  @override
  String get bookingTrack => 'अपना वॉश देखें';

  @override
  String addressNearLandmark(String landmark) {
    return '$landmark के पास';
  }

  @override
  String get addressesDefaultSuffix => ', डिफ़ॉल्ट';

  @override
  String get bookingStatusDraft => 'जमा नहीं हुआ';

  @override
  String get bookingStatusPendingPayment => 'भुगतान बाकी है';

  @override
  String get bookingStatusConfirmed => 'कन्फ़र्म';

  @override
  String get bookingStatusInProgress => 'अभी धुलाई हो रही है';

  @override
  String get bookingStatusCompleted => 'पूरा हुआ';

  @override
  String get bookingStatusCancelled => 'रद्द';

  @override
  String get bookingStatusCancelledByOps => 'हमने रद्द किया';

  @override
  String get bookingStatusMissed => 'छूट गया';

  @override
  String get bookingStatusWasherNoShow => 'वॉशर नहीं आया';

  @override
  String get bookingStatusPaymentFailed => 'भुगतान नहीं हुआ';

  @override
  String get bookingStatusDisputed => 'समीक्षा चल रही है';

  @override
  String get commonWash => 'वॉश';

  @override
  String durationMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes मिनट',
      one: '1 मिनट',
    );
    return '$_temp0';
  }

  @override
  String durationHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours घंटे',
      one: '1 घंटा',
    );
    return '$_temp0';
  }

  @override
  String durationHoursMinutes(int hours, int minutes) {
    return '$hours घंटे $minutes मिनट';
  }

  @override
  String get cancelReasonOpsCancelled =>
      'यह बुकिंग हमने रद्द की है, इसलिए आपको पूरा पैसा वापस मिलेगा और असुविधा के लिए क्रेडिट भी।';

  @override
  String get cancelReasonArrived =>
      'आपका वॉशर पहुँच चुका है, इसलिए इस बुकिंग का पैसा वापस नहीं होगा।';

  @override
  String get cancelReasonEnRoute =>
      'आपका वॉशर रास्ते में है, इसलिए कुछ रकम काट ली जाएगी।';

  @override
  String get cancelReasonFreeWindow =>
      'रद्द करना मुफ़्त है — पूरा पैसा वापस मिलेगा।';

  @override
  String get cancelReasonInsideWindow =>
      'यह मुफ़्त रद्दीकरण की अवधि के अंदर है, इसलिए कुछ हिस्सा काटा जाएगा।';

  @override
  String get cancelReasonUnknown => 'नीचे दी गई रकम ही आपको वापस मिलेगी।';

  @override
  String get payNow => 'अभी भुगतान करें';

  @override
  String get payAgain => 'फिर से भुगतान करें';

  @override
  String get payUnavailable =>
      'फ़िलहाल ऐप में यह भुगतान नहीं लिया जा सकता। सपोर्ट से संपर्क करें, हम हल कर देंगे।';

  @override
  String get payTaken =>
      'भुगतान मिल गया। हम इसकी पुष्टि कर रहे हैं — इसमें आम तौर पर थोड़ा ही समय लगता है।';

  @override
  String get payCouldNotStart =>
      'भुगतान शुरू नहीं हो सका। थोड़ी देर बाद फिर कोशिश करें।';

  @override
  String get errorPaymentDeclined =>
      'वह भुगतान नहीं हो पाया। कोई पैसा नहीं कटा है।';

  @override
  String get errorPaymentCancelled => 'भुगतान रद्द कर दिया गया।';

  @override
  String get errorPaymentVerification =>
      'हम उस भुगतान की पुष्टि नहीं कर सके। अगर आपके खाते से पैसा कट गया है तो सपोर्ट से संपर्क करें, हम पता लगाएँगे।';

  @override
  String get errorCodNotAllowed =>
      'इस बुकिंग के लिए नकद भुगतान उपलब्ध नहीं है।';

  @override
  String get commonRemove => 'हटाएँ';

  @override
  String get commonKeep => 'रहने दें';

  @override
  String get addressesRemoveTitle => 'यह पता हटाएँ?';

  @override
  String get addressesRemoveBody =>
      'पहले हो चुकी वॉश में यह बना रहेगा। अगली बार बुक करते समय यह नहीं दिखेगा।';

  @override
  String get vehiclesRemoveTitle => 'यह गाड़ी हटाएँ?';

  @override
  String get vehiclesRemoveBody =>
      'पहले हो चुकी वॉश में यह बनी रहेगी। अगली बार बुक करते समय यह नहीं दिखेगी।';

  @override
  String get errorInUse =>
      'एक बुकिंग अभी चल रही है जिसे इसकी ज़रूरत है। पहले उसे पूरा करें या रद्द करें।';

  @override
  String get removeFailed => 'यह हटाया नहीं जा सका। फिर कोशिश करें।';

  @override
  String get navHome => 'होम';

  @override
  String get navBookings => 'बुकिंग';

  @override
  String get navAccount => 'अकाउंट';

  @override
  String get accountTitle => 'आपका अकाउंट';

  @override
  String get homeThere => 'आप';

  @override
  String get homeNextWash => 'आपकी अगली वॉश';

  @override
  String get homeNoBookingTitle => 'कोई वॉश बुक नहीं है';

  @override
  String get homeNoBookingBody => 'एक बुक करें, हम आपकी गाड़ी तक आएँगे।';

  @override
  String get homeQuickTitle => 'झटपट काम';

  @override
  String get pickLocationTitle => 'जगह कहाँ है?';

  @override
  String get pickLocationMe => 'मेरी जगह पर जाएँ';

  @override
  String get pickLocationChecking => 'यह जगह देख रहे हैं…';

  @override
  String get pickLocationNotServed => 'हम अभी यहाँ वॉश नहीं करते।';

  @override
  String get pickLocationUse => 'यही जगह चुनें';

  @override
  String get addAddressSetOnMap => 'नक़्शे पर जगह चुनें';

  @override
  String get addAddressSpotSet => 'नक़्शे पर जगह चुनी गई';

  @override
  String get addAddressNeedsSpot => 'पहले नक़्शे पर जगह चुनें।';

  @override
  String pickLocationServed(String zone) {
    return 'हम $zone में वॉश करते हैं।';
  }

  @override
  String get accountPrivacy => 'गोपनीयता नीति';

  @override
  String get accountTerms => 'सेवा की शर्तें';

  @override
  String get accountDelete => 'खाता हटाएं';

  @override
  String get accountDeleteTitle => 'अपना खाता हटाएं?';

  @override
  String get accountDeleteKeep => 'खाता रखें';

  @override
  String get accountDeleteFailed =>
      'आपका खाता नहीं हट सका। अगर कोई धुलाई चल रही है, तो उसके पूरी होने के बाद फिर कोशिश करें।';

  @override
  String get accountDeleteBody =>
      'आपकी आने वाली बुकिंग रद्द हो जाएंगी और आपका नाम, गाड़ियाँ और पते हमेशा के लिए हटा दिए जाएंगे। पिछली बुकिंग और बिल टैक्स कानून के कारण रखे जाते हैं। इसे वापस नहीं किया जा सकता।';
}
