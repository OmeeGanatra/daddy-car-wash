-- Hindi copy for every notification template.
--
-- A separate file rather than more columns in 04, so the English catalogue
-- stays readable and a translator can work on this one alone. Matched on key,
-- so a template added to 04 without Hindi is simply not updated here — which
-- is visible, rather than silently shipping an English push to a Hindi phone.
--
-- {{placeholders}} are identical in both languages. The sender substitutes
-- before it knows which language it is sending, so a renamed variable in one
-- would render as an empty gap in the other.

update notification_templates as t set title_hi = v.title_hi, body_hi = v.body_hi
from (values
-- ---- Customer: the booking itself ----------------------------------------
('booking_confirmed',
 'बुकिंग पक्की हो गई',
 'आपका {{service}} {{slot}} के लिए बुक है। कोड {{booking_code}}।'),
('washer_assigned',
 '{{washer_name}} आपके वॉशर हैं',
 'रेटिंग {{washer_rating}}। {{slot}} तक पहुँचेंगे।'),
('washer_en_route',
 '{{washer_name}} रास्ते में हैं',
 'लगभग {{eta_minutes}} मिनट दूर।'),
('washer_arriving_soon',
 '5 मिनट में पहुँच रहे हैं',
 '{{washer_name}} लगभग {{address_label}} पहुँच चुके हैं।'),
('washer_arrived',
 '{{washer_name}} आ गए हैं',
 'शुरू करने के लिए अपना कोड बताएँ।'),
('job_started',
 'वॉश शुरू हो गया',
 '{{service}} चल रहा है। लगभग {{duration}} मिनट।'),
('job_completed',
 'वॉश पूरा हो गया',
 'पूरा करने का कोड बताकर काम ख़त्म करें।'),
('photos_ready',
 'पहले और बाद की तस्वीरें',
 'देखिए {{vehicle}} कैसी लग रही है।'),
('rate_your_wash',
 'हमारा काम कैसा रहा?',
 'दो टैप में {{washer_name}} को रेटिंग दें।'),
('washer_delayed',
 'थोड़ी देर हो रही है',
 '{{washer_name}} को लगभग {{delay_minutes}} मिनट की देरी है।'),
('booking_cancelled_by_ops',
 'हमें रद्द करना पड़ा',
 'माफ़ कीजिए। {{refund_amount}} वापस आ रहे हैं, साथ में {{wallet_credit}} क्रेडिट।'),

-- ---- Customer: money ------------------------------------------------------
('payment_received', 'भुगतान मिल गया',
 'बुकिंग {{booking_code}} के लिए {{amount}}।'),
('payment_failed', 'भुगतान नहीं हो पाया',
 'समय निकलने से पहले फिर कोशिश करने के लिए टैप करें।'),
('invoice_ready', 'बिल तैयार है',
 '{{booking_code}} का जीएसटी बिल।'),
('refund_initiated', 'रिफ़ंड शुरू हो गया',
 '{{amount}} 5-7 कार्यदिवस में आपके पास पहुँच जाएँगे।'),
('refund_completed', 'रिफ़ंड पूरा हुआ',
 '{{amount}} आपके उसी माध्यम में वापस आ गए हैं।'),
('wallet_credited', 'वॉलेट में पैसे जुड़े',
 '{{amount}} जुड़े। बैलेंस {{balance}}।'),
('cod_reminder', '{{amount}} तैयार रखें',
 'काम पूरा होने पर आपका वॉशर नकद लेगा।'),
('referral_rewarded', 'रेफ़रल का इनाम',
 '{{friend_name}} ने बुक किया। {{amount}} आपके वॉलेट में जुड़े।'),

-- ---- Customer: schedule ---------------------------------------------------
('reminder_24h', 'कल वॉश है',
 '{{vehicle}} के लिए {{slot}} को {{service}}।'),
('reminder_2h', '2 घंटे में वॉश',
 'मुफ़्त रद्द करने का समय अब ख़त्म होने वाला है।'),
('reschedule_confirmed', 'समय बदल गया',
 'अब {{slot}}। दाम वही, कोड वही।'),
('reengagement_due', 'गाड़ी को धुलाई चाहिए?',
 '{{vehicle}} को धुले {{weeks}} हफ़्ते हो गए।'),
('promo_campaign', '{{title}}',
 '{{body}}'),

-- ---- Washer ---------------------------------------------------------------
('offer_new', 'नया काम — {{payout}}',
 '{{service}}, {{distance}} दूर। स्वीकार करने के लिए {{seconds}} सेकंड।'),
('offer_expired', 'काम किसी और को चला गया',
 'समय पर जवाब न मिलने पर काम अगले वॉशर को चला जाता है।'),
('job_assigned_by_ops', 'आपको काम सौंपा गया है',
 '{{slot}} को {{service}}।'),
('job_reminder_30m', '30 मिनट में काम',
 '{{area}} में {{service}}।'),
('shift_starting', 'आपकी शिफ़्ट शुरू हो रही है',
 'ऐप खोलकर तैयार रहें।'),
('job_cancelled_by_customer', 'काम रद्द हो गया',
 '{{booking_code}} अब नहीं करना है।'),
('job_rescheduled', 'काम का समय बदला',
 '{{booking_code}} अब {{slot}} को।'),
('earnings_credited', 'कमाई जुड़ गई',
 '{{booking_code}} के {{amount}}।'),
('payout_processed', 'भुगतान भेज दिया गया',
 '{{amount}} आपके खाते में। रेफ़रेंस {{utr}}।'),
('document_approved', 'दस्तावेज़ मंज़ूर',
 'आपका {{doc_type}} सत्यापित हो गया।'),
('document_rejected', 'दस्तावेज़ फिर से भेजें',
 '{{doc_type}}: {{reason}}'),
('rating_received', 'आपको {{rating}} सितारे मिले',
 '{{customer_name}} की ओर से, {{booking_code}} के लिए।'),
('performance_warning', 'खाते पर ध्यान देने की ज़रूरत है',
 '{{reason}}। सपोर्ट से बात करें।'),
('incentive_unlocked', 'बोनस खुल गया',
 'इस हफ़्ते {{jobs}} काम के {{amount}}।'),

-- ---- Admin ----------------------------------------------------------------
-- Left in English deliberately: the ops console is English, and an alert that
-- does not match the screen it sends you to is harder to act on, not easier.
('admin_unassigned_sla', null, null),
('admin_dispatch_escalation', null, null),
('admin_payment_mismatch', null, null),
('admin_cod_variance', null, null),
('admin_new_application', null, null),
('admin_ticket_escalated', null, null),
('admin_refund_failed', null, null),
('admin_webhook_failure', null, null)
) as v(key, title_hi, body_hi)
where t.key = v.key;
