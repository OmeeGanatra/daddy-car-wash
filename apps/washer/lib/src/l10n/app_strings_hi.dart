// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_strings.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppStringsHi extends AppStrings {
  AppStringsHi([String locale = 'hi']) : super(locale);

  @override
  String get commonContinue => 'आगे बढ़ें';

  @override
  String get commonTryAgain => 'अपना नेटवर्क देखकर फिर कोशिश करें।';

  @override
  String get commonOffline => 'इंटरनेट नहीं है। नेटवर्क देखकर फिर कोशिश करें।';

  @override
  String get authPhoneTitle => 'काम के लिए साइन इन करें';

  @override
  String get authPhoneSubtitle =>
      'वही नंबर डालें जो आपके एरिया मैनेजर ने रजिस्टर किया है।';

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
      'आगे बढ़ने पर आप वॉशर पार्टनर शर्तें स्वीकार करते हैं।';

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
  String authOtpWrongWithAttempts(int attempts) {
    return 'यह कोड सही नहीं है। $attempts कोशिशें बाकी हैं।';
  }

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
  String get profileTitle => 'आपकी जानकारी';

  @override
  String get profileSubtitle =>
      'जब आपको काम मिलेगा, ग्राहक को आपका नाम दिखेगा।';

  @override
  String get profileNameLabel => 'आपका नाम';

  @override
  String get profileNameHint => 'रवि पवार';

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
  String get jobsTitle => 'आपके काम';

  @override
  String jobsGreeting(String name) {
    return 'नमस्ते, $name';
  }

  @override
  String jobsStats(int completed) {
    return '$completed काम पूरे';
  }

  @override
  String jobsStatsRated(int completed, String rating) {
    return '$completed काम पूरे · $rating ★';
  }

  @override
  String get jobsEmptyTitle => 'अभी कोई काम नहीं';

  @override
  String get jobsEmptyBody => 'आसपास काम आते ही यहाँ दिखेगा।';

  @override
  String get jobsYourWork => 'आपका काम';

  @override
  String get jobsSignOut => 'साइन आउट';

  @override
  String get jobsEarnings => 'कमाई';

  @override
  String get jobsOfferTaken => 'यह काम किसी और को मिल चुका है।';

  @override
  String get jobsAlreadyBusy => 'उस समय आपका पहले से एक काम है।';

  @override
  String get jobsGenericError => 'कुछ गड़बड़ हुई। नीचे खींचकर ताज़ा करें।';

  @override
  String get offerNew => 'नया काम';

  @override
  String get offerAccept => 'स्वीकार करें';

  @override
  String get offerDecline => 'मना करें';

  @override
  String offerCollectCash(String amount) {
    return '$amount नकद लेने हैं';
  }

  @override
  String get jobLoadFailed => 'यह काम नहीं खुल पाया';

  @override
  String get jobWrongCode => 'यह कोड सही नहीं है। ग्राहक से दोबारा पूछें।';

  @override
  String get jobNotYours => 'यह काम अब आपका नहीं है।';

  @override
  String get jobCallFailed =>
      'कॉल नहीं लग पाई। फिर कोशिश करें, या सपोर्ट को बताएँ।';

  @override
  String get jobMovedOn => 'इस काम की स्थिति बदल गई है। नीचे खींचकर देखें।';

  @override
  String get jobOfflineAction =>
      'इंटरनेट नहीं है। आपका आख़िरी काम दर्ज नहीं हुआ।';

  @override
  String get jobGenericError => 'कुछ गड़बड़ हुई।';

  @override
  String get jobAddressLater => 'निकलते ही पूरा पता दिख जाएगा।';

  @override
  String get jobCallCustomer => 'ग्राहक को कॉल करें';

  @override
  String jobCollectCashBefore(String amount) {
    return 'जाने से पहले $amount नकद ले लें';
  }

  @override
  String get jobDepart => 'मैं निकल रहा हूँ';

  @override
  String get jobArrive => 'मैं पहुँच गया';

  @override
  String get jobAskStartCode => 'शुरू करने का कोड पूछें';

  @override
  String get jobAskStartCodeHint => 'ग्राहक के ऐप में 6 अंकों का कोड है।';

  @override
  String get jobStart => 'वॉश शुरू करें';

  @override
  String get jobAskEndCode => 'पूरा होने का कोड पूछें';

  @override
  String get jobAskEndCodeHint => 'ग्राहक को गाड़ी दिखाएँ, फिर उनका कोड पूछें।';

  @override
  String get jobFinish => 'काम पूरा करें';

  @override
  String get jobComplete => 'काम पूरा हुआ';

  @override
  String jobStepOf(int current, int total, String label) {
    return 'चरण $current, कुल $total: $label';
  }

  @override
  String get jobSharingOn => 'ग्राहक आपको रास्ते में देख पा रहे हैं।';

  @override
  String get jobSharingOff =>
      'ग्राहक आपको नहीं देख पा रहे। इस ऐप के लिए लोकेशन चालू करें ताकि उन्हें पता रहे कि आप आ रहे हैं।';

  @override
  String jobPhotosNeeded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'पहले $count और फ़ोटो चाहिए',
      one: 'पहले 1 और फ़ोटो चाहिए',
    );
    return '$_temp0';
  }

  @override
  String jobChecklistLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'चेकलिस्ट में $count काम बाकी',
      one: 'चेकलिस्ट में 1 काम बाकी',
    );
    return '$_temp0';
  }

  @override
  String jobUploadsPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count चीज़ें अभी अपलोड होनी हैं — नेटवर्क का इंतज़ार है',
      one: '1 चीज़ अभी अपलोड होनी है — नेटवर्क का इंतज़ार है',
    );
    return '$_temp0';
  }

  @override
  String get stepTravel => 'रास्ते में';

  @override
  String get stepArrive => 'पते पर';

  @override
  String get stepStart => 'वॉश शुरू करें';

  @override
  String get stepWork => 'वॉश पूरा करें';

  @override
  String get stepDone => 'पूरा';

  @override
  String get checklistTitle => 'चेकलिस्ट';

  @override
  String get checklistOptional => 'ज़रूरी नहीं';

  @override
  String checklistProgress(int done, int total) {
    return '$total में से $done';
  }

  @override
  String get photosBefore => 'पहले की फ़ोटो';

  @override
  String get photosAfter => 'बाद की फ़ोटो';

  @override
  String photosProgress(int taken, int total) {
    return '$total में से $taken';
  }

  @override
  String get angleFront => 'आगे';

  @override
  String get angleRear => 'पीछे';

  @override
  String get angleLeft => 'बाएँ';

  @override
  String get angleRight => 'दाएँ';

  @override
  String get angleInterior => 'अंदर';

  @override
  String get angleOther => 'अन्य';

  @override
  String get washerStatusApplied => 'आवेदन किया';

  @override
  String get washerStatusUnderReview => 'जाँच जारी';

  @override
  String get washerStatusActive => 'सक्रिय';

  @override
  String get washerStatusPaused => 'रोका गया';

  @override
  String get washerStatusBlocked => 'बंद किया गया';

  @override
  String photoTake(String angle) {
    return '$angle की फ़ोटो लें';
  }

  @override
  String photoTaken(String angle) {
    return '$angle की फ़ोटो ले ली गई। दोबारा लें';
  }

  @override
  String photoWaiting(String angle) {
    return '$angle की फ़ोटो ले ली गई, अपलोड बाकी है। दोबारा लें';
  }

  @override
  String get earningsTitle => 'कमाई';

  @override
  String get earningsLoadFailed => 'आपकी कमाई नहीं आ पाई';

  @override
  String get earningsBalance => 'आपका बैलेंस';

  @override
  String get earningsUnpaid => 'अभी भुगतान नहीं हुआ';

  @override
  String get earningsCashHeld => 'आपके पास रखा नकद';

  @override
  String get earningsCashNote =>
      'आपने जो नकद लिया है वह हमारी देनदारी में से घटता है। जमा कर दें, अगला भुगतान उतना ही बढ़ जाएगा।';

  @override
  String get earningsPayouts => 'आपको किए गए भुगतान';

  @override
  String get earningsJobByJob => 'हर काम का ब्योरा';

  @override
  String get earningsEmptyTitle => 'अभी कुछ नहीं';

  @override
  String get earningsEmptyBody => 'एक काम पूरा करें, यहाँ दिख जाएगा।';

  @override
  String get earningsJobValue => 'काम का मूल्य';

  @override
  String get earningsCommission => 'प्लेटफ़ॉर्म कमीशन';

  @override
  String get earningsGstOnCommission => 'कमीशन पर जीएसटी';

  @override
  String get earningsTcs => 'टीसीएस (जीएसटी धारा 52)';

  @override
  String get earningsTds => 'टीडीएस (आयकर धारा 194-O)';

  @override
  String get earningsPaidOut => 'भुगतान हो गया';

  @override
  String earningsRef(String utr) {
    return 'रेफ़ $utr';
  }

  @override
  String get payoutQueued => 'कतार में';

  @override
  String get payoutOnItsWay => 'भेजा जा रहा है';

  @override
  String get payoutPaid => 'भुगतान हुआ';

  @override
  String get payoutReturned => 'वापस आ गया';

  @override
  String get payoutFailed => 'नहीं हो पाया';

  @override
  String outboxWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count चीज़ें अपलोड होनी बाकी हैं। नेटवर्क मिलते ही चली जाएँगी।',
      one: '1 चीज़ अपलोड होनी बाकी है। नेटवर्क मिलते ही चली जाएगी।',
    );
    return '$_temp0';
  }

  @override
  String outboxDead(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count चीज़ें अपलोड नहीं हो पाईं। अपने सुपरवाइज़र को बताएँ।',
      one: '1 चीज़ अपलोड नहीं हो पाई। अपने सुपरवाइज़र को बताएँ।',
    );
    return '$_temp0';
  }

  @override
  String get outboxRetry => 'फिर कोशिश करें';

  @override
  String get notifyPromptTitle => 'कोई काम न छूटे';

  @override
  String get notifyPromptBody =>
      'काम का ऑफ़र सिर्फ़ 45 सेकंड रहता है। सूचनाओं के बिना वह तभी दिखेगा जब ऐप पहले से खुला हो।';

  @override
  String get notifyPromptAction => 'सूचनाएँ चालू करें';

  @override
  String get languageTitle => 'भाषा';

  @override
  String get languageSystem => 'फ़ोन के हिसाब से';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageHindi => 'हिन्दी';

  @override
  String get statusTitle => 'आपका अकाउंट';

  @override
  String get statusSignOut => 'साइन आउट';

  @override
  String get statusLoadFailed => 'आपका अकाउंट लोड नहीं हो सका';

  @override
  String get statusLoadFailedBody => 'अपना कनेक्शन जाँचें और फिर कोशिश करें।';

  @override
  String get statusNotAppliedTitle => 'आपने अभी आवेदन नहीं किया है';

  @override
  String get statusNotAppliedBody =>
      'सेट-अप के लिए अपने एरिया मैनेजर से बात करें।';

  @override
  String get statusIdentityVerified => 'पहचान सत्यापित';

  @override
  String get statusApprovedToWork => 'काम के लिए मंज़ूरी';

  @override
  String get statusRefresh => 'रिफ़्रेश करें';

  @override
  String get statusAppliedTitle => 'आवेदन मिल गया';

  @override
  String get statusAppliedBody =>
      'आपकी पहचान की पुष्टि के लिए हम आपको कॉल करेंगे। मंज़ूरी मिलते ही आप काम लेना शुरू कर सकते हैं।';

  @override
  String get statusUnderReviewTitle => 'हम आपके दस्तावेज़ देख रहे हैं';

  @override
  String get statusUnderReviewBody =>
      'इसमें आम तौर पर एक कार्यदिवस लगता है। हम आपको बता देंगे।';

  @override
  String get statusPausedTitle => 'आपका अकाउंट रोका गया है';

  @override
  String get statusPausedBody =>
      'दोबारा काम शुरू करने के लिए सपोर्ट से संपर्क करें।';

  @override
  String get statusBlockedTitle => 'आपका अकाउंट ब्लॉक है';

  @override
  String get statusBlockedBody =>
      'अगर आपको लगता है कि यह ग़लती है तो सपोर्ट से संपर्क करें।';

  @override
  String get navJobs => 'काम';

  @override
  String get navEarnings => 'कमाई';

  @override
  String get navAccount => 'अकाउंट';

  @override
  String get jobNavigate => 'रास्ता देखें';

  @override
  String get jobNavigateFailed => 'कोई मैप ऐप इसे खोल नहीं सका।';

  @override
  String get jobsGreetingFallback => 'जी';

  @override
  String get commonJob => 'जॉब';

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
  String gateChecklistLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count चेकलिस्ट आइटम बाकी',
      one: '1 चेकलिस्ट आइटम बाकी',
    );
    return '$_temp0';
  }

  @override
  String gatePhotosNeeded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'पहले $count और फ़ोटो चाहिए',
      one: 'पहले 1 और फ़ोटो चाहिए',
    );
    return '$_temp0';
  }

  @override
  String gateUploadsPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count बदलाव अपलोड होने बाकी — सिग्नल का इंतज़ार',
      one: '1 बदलाव अपलोड होना बाकी — सिग्नल का इंतज़ार',
    );
    return '$_temp0';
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
  String get accountHelp => 'मदद और सहायता';

  @override
  String get accountDeleteBody =>
      'आपको काम मिलना बंद हो जाएगा और आपका नाम और जानकारी हमेशा के लिए हटा दी जाएगी। आपके किए गए काम और कमाई का रिकॉर्ड टैक्स कानून के कारण रखा जाता है। इसे वापस नहीं किया जा सकता।';

  @override
  String get applyTitle => 'WASHIT के साथ काम करने के लिए आवेदन करें';

  @override
  String get applyBody =>
      'बताएं कि आप कैसे आते-जाते हैं और कहाँ काम करना चाहते हैं। हम आपकी पहचान की पुष्टि करेंगे और मंज़ूरी मिलते ही यहीं बताएंगे।';

  @override
  String get applyVehicleLabel => 'आप किससे आते-जाते हैं';

  @override
  String get applyVehicleBike => 'बाइक';

  @override
  String get applyVehicleScooter => 'स्कूटर';

  @override
  String get applyVehicleVan => 'वैन';

  @override
  String get applyAreasLabel => 'आप किन इलाकों में काम करना चाहते हैं';

  @override
  String get applySubmit => 'आवेदन करें';

  @override
  String get applyFailed =>
      'आपका आवेदन नहीं भेजा जा सका। अपना कनेक्शन जांचें और फिर कोशिश करें।';

  @override
  String get statusCustomerNumberTitle => 'यह नंबर ग्राहक खाते का है';

  @override
  String get statusCustomerNumberBody =>
      'हर नंबर या तो ग्राहक का होता है या वॉशर का। WASHIT के साथ काम करने के लिए साइन आउट करें और दूसरा नंबर इस्तेमाल करें। यह नंबर WASHIT ऐप में चलता रहेगा।';
}
