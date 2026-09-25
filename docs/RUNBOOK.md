# Runbook

What to do to get Daddy Car Wash live, and what to do when something breaks.

Everything here assumes the local stack works first. If `./tools/verify.sh` and
`supabase test db --local` are not green, nothing below is worth attempting.

---

## Secrets, and where each one lives

The rule, stated once: **no secret appears in a Flutter bundle, a browser bundle, or the
database.** Two keys deliberately do ship in client bundles and are not secrets — the Supabase
publishable key and the Maps key — because both are defended by RLS and by platform
restrictions rather than by obscurity (D019).

| Secret | Lives in | Never in |
| --- | --- | --- |
| `RAZORPAY_KEY_SECRET` | Edge Function env | app bundle, browser, Postgres |
| `RAZORPAY_WEBHOOK_SECRET` | Edge Function env | anywhere else |
| `FCM_SERVICE_ACCOUNT` | Edge Function env | Postgres — see D067 |
| `SUPABASE_SERVICE_ROLE_KEY` | Edge Function env, ops server env | any `NEXT_PUBLIC_*` |
| `SUPABASE_JWT_SECRET` | ops server env | client |
| `push.scheduler_secret` | `app_config` | source control |
| `EXOTEL_API_TOKEN` | Edge Function env | anywhere the washer app can reach |

Set the Edge Function ones with:

```bash
supabase secrets set RAZORPAY_KEY_ID=… RAZORPAY_KEY_SECRET=… RAZORPAY_WEBHOOK_SECRET=…
```

```bash
supabase secrets set FCM_PROJECT_ID=… FCM_SERVICE_ACCOUNT="$(cat service-account.json)" SCHEDULER_SECRET="$(openssl rand -hex 32)"
```

`SCHEDULER_SECRET` must match `app_config.push.scheduler_secret`, which is set through the ops
console's configuration screen — not by hand in SQL, so the change is audited.

---

## Going live, in order

Each step is safe to stop at. Nothing after it silently half-works.

### 1. The hosted project

```bash
supabase link --project-ref <ref>
supabase db push
```

`db push` applies every migration in order. Migrations are append-only, so this is the same
sequence that has run locally hundreds of times.

Seeds are **not** pushed. `supabase/seeds/` is development data with fictional people in it.
Production catalogue data is inserted through the ops console, so it is audited.

### 2. Firebase

Enable **Phone** sign-in and **Google** sign-in in the Firebase console, then add the project
as a third-party auth provider in Supabase → Authentication → Third Party Auth.

Third-party auth is hosted-only; there is no local equivalent, which is why the apps run on
`LocalDevAuthService` and the console on its own dev token until this step is done (D025,
D041, D043, D079).

### 3. Edge Functions

```bash
supabase functions deploy razorpay-webhook create-payment-order confirm-payment \
  place-masked-call
```

`send-push` is gone from this list: push is sent by the API on Cloud Run (section 5).

`confirm-payment` takes the checkout callback from the customer's app. It is a shortcut, not a
source of truth — the webhook settles every booking whether or not it is ever called — so deploying
it late degrades the app to "spinner until the webhook lands" rather than breaking payment. It
verifies against `RAZORPAY_KEY_SECRET`, which is a *different* secret from the webhook's; see D121.

Then point Razorpay's webhook at
`https://<ref>.supabase.co/functions/v1/razorpay-webhook` and subscribe to
`payment.captured`, `payment.failed`, `order.paid` and `refund.processed`.

Verify the signature path before trusting it: send a test event from the Razorpay dashboard
and confirm a `payments` row appears. A 401 means the webhook secret does not match — the
function verifies against the **raw bytes**, so a proxy that reformats JSON will also fail it.

### 4. Storage

The `job-photos` bucket and its policies arrive with the migrations. Confirm it is **private**:

```sql
select public from storage.buckets where id = 'job-photos';
```

`true` here means every job photograph is readable by anyone who guesses a booking id, and
booking ids appear in the path.

### 5. Push

Push runs on Google now (DECISIONS.md D151, D152). The API sends what a write queued before it
answers that write, so a booking, an accept or a step of the job reaches the other phone within
seconds. `./tools/deploy-api.sh` does the rest of the server half: it lets the API's service
account send through FCM, gives the API the scheduler's secret, and creates the `dcw-push` Cloud
Scheduler job that knocks on `/internal/push` once a minute for what no write queued — an offer
the database re-made after one lapsed. The `push.function_url` config key and the pg_cron knock
it fed are left over from Supabase and stay empty; `app.dispatch_push()` does nothing while they
are.

What only a person can do, once per Apple team:

1. developer.apple.com → Certificates, IDs & Profiles → **Keys** → **+** → tick **Apple Push
   Notifications service (APNs)**. If Apple asks, choose **Sandbox & Production** and **Team
   Scoped (All Topics)**, so one key covers both apps, test builds and the App Store. Register →
   **Download** the `.p8`. Apple lets you download it exactly once; note its **Key ID**.
2. Firebase console → Project settings → **Cloud Messaging** → Apple app configuration → for each
   of Daddy Car Wash and Daddy Washer, **APNs Authentication Key → Upload**: the `.p8`, its Key
   ID, and team ID `MTASJM27KG`. One key serves both apps and both environments.

Without step 2 FCM accepts every message and Apple delivers none of them. To see a push arrive,
book something in the customer app with the washer app installed on a signed-in phone; the
`push.batch` lines in the API's logs say what each knock sent.

### 6. Confirm the schedule

```sql
select jobname, schedule from cron.job where jobname like 'dcw-%' order by jobname;
```

Ten jobs. pg_cron schedules in the **database timezone**, which is UTC — `30 18 * * *` is
midnight IST, not half past six in the evening.

---

## When something breaks

### Payments are not confirming

The webhook is the source of truth; the client callback is only a hint. Check, in order:

1. `select * from payments order by created_at desc limit 20` — is anything arriving?
2. Function logs for `webhook.signature_rejected`. A signature failure is not a Razorpay
   problem, it is a secret mismatch or a proxy reformatting the body.
3. `select * from job_queue where status = 'dead'` — reconciliation gave up on something.

A booking stuck in `pending_payment` with a real payment against it is what
`dcw-reconcile-payments` exists for; it runs every five minutes.

### Nobody is being dispatched

```sql
select * from audit_log where action = 'dispatch.exhausted' order by created_at desc limit 20;
```

Exhausted means no washer passed the filters: zone, capability, KYC, working hours, and a free
assignment window. The most common cause is the last one, and the second most common is a zone
with no washers in it — which the console's Zones screen shows in red.

### Push is not arriving

1. `select count(*) from notifications where status = 'queued'` — piling up means nothing is
   draining. `push.drain_failed` lines in the API's logs say why; if there are none, the
   `dcw-push` job in Cloud Scheduler shows whether the knock is arriving at all. Rows with
   `claimed_until` in the future are held by a drain; one that died holds them five minutes.
2. All `failed` with `404` or `UNREGISTERED` means the tokens are stale; the sender invalidates
   those itself and the apps re-register on next launch.
3. Silence with everything `sent` means the device refused permission, which the apps show on
   their own settings screen.

### A washer is holding cash

The console's **Cash reconciliation** screen lists it by washer, oldest first. The age is the
number that matters — an unreconciled collection from this morning is bookkeeping, one from
three weeks ago is a conversation.

### Everything is slow

`washer_locations` is partitioned by day and pruned to seven, and `rate_limit_hits` to one
hour. If either has grown, its cron job has stopped:

```sql
select jobname, last_run from cron.job_run_details where jobname like 'dcw-%';
```

---

### 7. Masked calling

```bash
supabase secrets set EXOTEL_SID=… EXOTEL_API_KEY=… EXOTEL_API_TOKEN=… EXOTEL_CALLER_ID=…
```

Until these are set, `place-masked-call` returns 503 and the washer app says calling is
unavailable rather than hanging. That is a real state, not a broken one — but the app ships
with a call button, so it is the last thing to configure before a pilot.

The customer's number is never sent to the washer's device. `washer_job_v` has no phone
column, the function returns nothing about who was dialled, and a widget test asserts no
number appears anywhere on the job screen.

---

## What is deliberately not automated

- **Payout execution.** `app.run_payouts()` builds the rows; sending the money is a manual
  step through the payout provider until someone has watched it work. A bug that pays the
  wrong washer is not one you find in testing.
- **Price changes.** The services screen is read-only. Changing a price needs a
  grandfathering rule for bookings already taken, and doing it badly is worse than not
  doing it.
- **Refund initiation.** The console lists refunds and their failures; raising one goes
  through Razorpay's own dashboard, where it is somebody's named action.
