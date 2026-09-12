-- Notification template catalogue.
--
-- Copy lives here rather than in the app bundle so support can fix a confusing
-- message without shipping a release to two app stores. is_transactional
-- decides whether preferences and quiet hours apply — a DPDP distinction, not
-- a courtesy.

insert into notification_templates
  (key, channel, category, is_transactional, priority, title_en, body_en, deep_link) values

-- ---- Customer: the booking itself ----------------------------------------
('booking_confirmed','push','booking',true,'normal',
 'Booking confirmed','Your {{service}} is booked for {{slot}}. Code {{booking_code}}.','/bookings/{{booking_id}}'),
('washer_assigned','push','booking',true,'normal',
 '{{washer_name}} is your washer','Rated {{washer_rating}}. Arriving {{slot}}.','/bookings/{{booking_id}}/track'),
('washer_en_route','push','booking',true,'high',
 '{{washer_name}} is on the way','About {{eta_minutes}} minutes away.','/bookings/{{booking_id}}/track'),
('washer_arriving_soon','push','booking',true,'high',
 'Arriving in 5 minutes','{{washer_name}} is nearly at {{address_label}}.','/bookings/{{booking_id}}/track'),
('washer_arrived','push','booking',true,'time_sensitive',
 '{{washer_name}} has arrived','Share your start code to begin.','/bookings/{{booking_id}}/track'),
('job_started','push','booking',true,'normal',
 'Wash started','{{service}} underway. About {{duration}} minutes.','/bookings/{{booking_id}}/track'),
('job_completed','push','booking',true,'time_sensitive',
 'Wash complete','Share your completion code to finish.','/bookings/{{booking_id}}/track'),
('photos_ready','push','booking',true,'normal',
 'Before and after photos','See how {{vehicle}} turned out.','/bookings/{{booking_id}}/photos'),
('rate_your_wash','push','booking',true,'low',
 'How did we do?','Rate {{washer_name}} in a couple of taps.','/bookings/{{booking_id}}/rate'),
('washer_delayed','push','booking',true,'high',
 'Running late','{{washer_name}} is delayed by about {{delay_minutes}} minutes.','/bookings/{{booking_id}}/track'),
('booking_cancelled_by_ops','push','booking',true,'high',
 'We had to cancel','Sorry. {{refund_amount}} is on its way back, plus {{wallet_credit}} credit.','/bookings/{{booking_id}}'),

-- ---- Customer: money ------------------------------------------------------
('payment_received','push','money',true,'normal',
 'Payment received','{{amount}} for booking {{booking_code}}.','/bookings/{{booking_id}}'),
('payment_failed','push','money',true,'high',
 'Payment did not go through','Tap to retry before the slot is released.','/bookings/{{booking_id}}/pay'),
('invoice_ready','push','money',true,'low',
 'Invoice ready','GST invoice for {{booking_code}}.','/bookings/{{booking_id}}/invoice'),
('refund_initiated','push','money',true,'normal',
 'Refund started','{{amount}} will reach you in 5-7 working days.','/bookings/{{booking_id}}'),
('refund_completed','push','money',true,'normal',
 'Refund complete','{{amount}} is back on your original payment method.','/bookings/{{booking_id}}'),
('wallet_credited','push','money',true,'normal',
 'Wallet credited','{{amount}} added. Balance {{balance}}.','/wallet'),
('cod_reminder','push','money',true,'normal',
 'Keep {{amount}} ready','Your washer collects cash on completion.','/bookings/{{booking_id}}'),
('referral_rewarded','push','money',true,'low',
 'Referral reward','{{friend_name}} booked. {{amount}} added to your wallet.','/wallet'),

-- ---- Customer: schedule ---------------------------------------------------
('reminder_24h','push','schedule',true,'low',
 'Wash tomorrow','{{service}} at {{slot}} for {{vehicle}}.','/bookings/{{booking_id}}'),
('reminder_2h','push','schedule',true,'normal',
 'Wash in 2 hours','Free cancellation closes shortly.','/bookings/{{booking_id}}'),
('reschedule_confirmed','push','schedule',true,'normal',
 'Rescheduled','Now {{slot}}. Same price, same code.','/bookings/{{booking_id}}'),

-- ---- Customer: lifecycle and marketing ------------------------------------
('reengagement_due','push','lifecycle',false,'low',
 'Time for a wash?','{{vehicle}} was last washed {{weeks}} weeks ago.','/book'),
('promo_campaign','push','marketing',false,'low',
 '{{title}}','{{body}}','/offers'),

-- ---- Washer ---------------------------------------------------------------
('offer_new','push','washer',true,'time_sensitive',
 'New job — {{payout}}','{{service}}, {{distance}} away. {{seconds}}s to accept.','/offers/{{offer_id}}'),
('offer_expired','push','washer',true,'low',
 'Offer expired','The job went to another washer.','/jobs'),
('job_assigned_by_ops','push','washer',true,'high',
 'Job assigned','{{service}} at {{slot}}.','/jobs/{{booking_id}}'),
('job_reminder_30m','push','washer',true,'high',
 'Job in 30 minutes','{{service}} at {{area}}.','/jobs/{{booking_id}}'),
('shift_starting','push','washer',true,'normal',
 'Shift starts soon','Go online to receive offers.','/shifts'),
('job_cancelled_by_customer','push','washer',true,'high',
 'Job cancelled','{{booking_code}} was cancelled by the customer.','/jobs'),
('job_rescheduled','push','washer',true,'high',
 'Job rescheduled','{{booking_code}} moved to {{slot}}.','/jobs'),
('earnings_credited','push','washer',true,'normal',
 'Earnings added','{{amount}} for {{booking_code}}.','/earnings'),
('payout_processed','push','washer',true,'normal',
 'Payout sent','{{amount}} sent. UTR {{utr}}.','/earnings/payouts'),
('document_approved','push','washer',true,'normal',
 'Document approved','Your {{doc_type}} has been verified.','/onboarding'),
('document_rejected','push','washer',true,'high',
 'Document needs attention','{{doc_type}}: {{reason}}','/onboarding'),
('rating_received','push','washer',true,'low',
 'You got {{rating}} stars','From {{customer_name}} for {{booking_code}}.','/earnings'),
('performance_warning','push','washer',true,'high',
 'Account needs attention','{{reason}}. Contact support.','/support'),
('incentive_unlocked','push','washer',false,'normal',
 'Bonus unlocked','{{amount}} for {{jobs}} jobs this week.','/earnings'),

-- ---- Admin ----------------------------------------------------------------
('admin_unassigned_sla','push','admin',true,'time_sensitive',
 'Unassigned booking','{{booking_code}} starts in {{minutes}} minutes.','/live'),
('admin_dispatch_escalation','push','admin',true,'time_sensitive',
 'Dispatch escalation','{{booking_code}} declined {{count}} times.','/live'),
('admin_payment_mismatch','push','admin',true,'high',
 'Reconciliation mismatch','{{count}} payments need review.','/money/reconciliation'),
('admin_cod_variance','push','admin',true,'high',
 'Cash variance','{{washer_name}} is {{amount}} short.','/money/cod'),
('admin_new_application','push','admin',true,'normal',
 'New washer application','{{name}} applied in {{zone}}.','/washers/applications'),
('admin_ticket_escalated','push','admin',true,'high',
 'Ticket escalated','{{subject}}','/support/{{ticket_id}}'),
('admin_refund_failed','push','admin',true,'time_sensitive',
 'Refund failed','{{booking_code}}: {{reason}}','/money/refunds'),
('admin_webhook_failure','push','admin',true,'time_sensitive',
 'Webhook failures','{{count}} events in the dead letter queue.','/config/jobs');
