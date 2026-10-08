# Architecture Decisions

Every architectural choice, with the reason and the date it was taken.
Append only — supersede an entry with a new one rather than editing history.

---

## 2026-09-12 — Foundation

### D001 — Firebase owns identity; Supabase Auth is disabled
**Decision.** Phone OTP, admin SSO and push all run on Firebase. Supabase Auth is switched off.
**Reason.** Firebase sends OTP over Google's own SMS routes, which removes the TRAI **DLT
registration** dependency (entity + sender-ID + template registration, multi-week lead time)
that would otherwise have blocked M1 acceptance. It also brings Play Integrity on Android and
reCAPTCHA on iOS for free — better abuse protection than we would have hand-rolled.
**Superseded.** MSG91 is removed from the stack entirely.

### D002 — Postgres (Supabase) remains the system of record
**Decision.** All application data stays in Postgres. Firebase is identity + messaging only.
**Reason.** Four things Firestore cannot do that this product requires:
1. **Polygon containment.** `zones` are polygons and the funnel must answer "is this pin
   serviceable?" server-side. PostGIS does it in an indexed query; Firestore has only geohash
   proximity, which would mean shipping zone boundaries to the client and trusting it.
2. **Declarative double-booking prevention.** `EXCLUDE USING gist` makes overlapping jobs on one
   washer structurally impossible. Firestore offers transactions but no constraints.
3. **The admin console.** Arbitrary filters, joins, aggregates, cohort analysis, GST reports and
   COD reconciliation over 100k+ bookings are `GROUP BY` and `JOIN`. Firestore would require a
   parallel BigQuery pipeline and reconciliation numbers that lag reality.
4. **Ledgers.** Immutable snapshots, FKs, CHECK constraints and multi-table transactions.

### D003 — Identity bridge: Supabase Third-Party Auth with Firebase
**Decision.** Postgres validates the Firebase JWT directly; `auth.jwt()` works inside RLS.
**Risk + fallback.** Unverified as of this entry — it is the day-one M0 spike. If it misbehaves,
the fallback is a token-exchange Edge Function that verifies the Firebase ID token and mints a
Supabase JWT. Same architecture, more moving parts, always works.

### D004 — `profiles.id` stays `uuid`; Firebase UID is a separate column
**Decision.** `profiles` keeps a `uuid` PK plus `firebase_uid text UNIQUE NOT NULL`. RLS resolves
the caller through a `STABLE` helper, `app.current_user_id()`, mapping the JWT `sub` to the UUID.
**Reason.** Firebase UIDs are 28-char strings. Using them as the PK would widen every foreign key
in the schema to `text`. The helper is evaluated once per statement, every FK stays `uuid`, and
leaving Firebase later has a blast radius of one function.

### D005 — Three roles: `customer`, `washer`, `admin`
**Decision.** The spec's separate `ops` role is dropped. One admin role sees and controls
everything. An `admin_permissions` field defaults to full access.
**Reason.** Owner's call. The permissions field costs nothing now and means adding a support agent
who cannot issue refunds is a checkbox later rather than a schema change.

### D006 — One phone number maps to exactly one role
**Decision.** Enforced by a unique constraint on phone and at sign-up in both apps, with an
explicit error rather than a silent failure.
**Reason.** Owner's call. Simplifies auth guards and RLS predicates.

### D007 — Money rounding
**Decision.** Line items round **half-up** to whole paise. GST rounds half-up on the subtotal. The
invoice total rounds **up** to the whole rupee with a visible "Round Off" line. Controlled by
`app_config.invoice_rounding`.
**Reason.** Owner asked for round-up. Banker's rounding (original spec) is not Indian invoicing
convention. Subtotal is defined as the sum of already-rounded lines and is never re-rounded, so
`total == sum(lines)` holds by construction rather than by luck.
**Open.** CGST §170 prescribes rounding tax to the *nearest* rupee, not ceiling — a ≤99 paise
per-invoice difference in the company's favour. Flagged for the CA; one config flip if they object.

### D008 — Reschedule is a first-class transition
**Decision.** Keeps `booking_code` and the immutable price snapshot, moves `slot_id` and
`scheduled_start/end`, releases any assigned washer, returns status to `confirmed`, writes a
`booking_events` row. One free reschedule, ≥2h before the slot, and **only into a slot with the
same-or-lower surge multiplier**.
**Reason.** Cancel-and-rebook loses the code, the price snapshot and the coupon. The surge clause
closes an arbitrage hole: otherwise a customer books a cheap off-peak slot and reschedules into a
1.5× Sunday morning for free. Second reschedule, or inside 2h, falls through to cancellation policy.

### D009 — Coupon redemption released before dispatch, consumed after
**Decision.** Released if cancelled before the washer is `en_route`, or on any ops/washer-caused
cancellation. Consumed once `en_route`. Implemented as `voided_at` on `coupon_redemptions`.
**Reason.** `en_route` is the point where real cost is incurred. Voiding rather than deleting keeps
redemption analytics honest and preserves the append-only discipline.

### D010 — Dual supply model: employee **and** partner washers
**Decision.** `washer_profiles.supply_model enum('employee','partner')`. Each booking snapshots
`supplier_of_record`, `gst_treatment`, `gst_rate_bps` and `sac_code` at creation.
**Reason.** Owner operates both. Employee → DCW is supplier of record, 18% on full value on DCW's
GSTIN. Partner → DCW is an e-commerce operator invoicing commission, with TCS §52 and TDS §194-O.
Snapshotting is mandatory: a washer converting from partner to employee must not retroactively
change prior invoices.
**Open (CA).** Whether doorstep car washing falls under §9(5) "housekeeping". If not, partner
washers need their own GST registration to supply through the platform at all.
**Open (CA).** Employee washers create PF/ESI exposure above headcount thresholds.

### D011 — Invoice numbering is gapless, cancellations produce credit notes
**Decision.** Invoice numbers come from a Postgres sequence per series per financial year,
allocated inside the issuing transaction. A cancelled booking with an issued invoice gets a
**credit note** — never a deleted or renumbered document.
**Reason.** CGST Rule 46 requires a consecutive serial per series per FY. Gaps are an audit finding.
Cheap now, painful to retrofit.

### D012 — OTPs live in `booking_secrets`, not on `bookings`
**Decision.** Hashed start/complete codes plus attempt counters in a table with **zero** grants to
`authenticated`. Customer reads via `get_my_booking_code()`; washer submits via
`verify_booking_code()`. Both SECURITY DEFINER, both rate-limited.
**Reason.** Postgres RLS filters rows, not columns. With the codes on `bookings`, the assigned
washer — who has row access — could read `start_otp` from the network response and start a job
without ever speaking to the customer. The original spec's OTP was decorative.

### D013 — Washer address access goes through a view, not an RLS policy
**Decision.** The washer app never selects from `addresses`. It reads `washer_job_v`, which
projects redacted (landmark + pincode) or full fields depending on `bookings.status`.
**Reason.** Same root cause as D012 — "redact the address before assignment" is not expressible
row-level.

### D014 — Location: continuous updates, not significant-change
**Decision.** iOS — continuous updates with `allowsBackgroundLocationUpdates`,
`showBackgroundLocationIndicator`, `pauseLocationUpdatesAutomatically: false`, `UIBackgroundModes:
location`, under **When-In-Use**. Android — foreground service via geolocator's
`ForegroundNotificationConfig`, `foregroundServiceType="location"`, started while visible.
**Reason.** Significant-change fires roughly every 500m / 5 minutes and cannot deliver the 15s
pings the tracking screen needs. When-In-Use avoids the "Always" permission and its App Store
scrutiny; starting the FGS while visible avoids `ACCESS_BACKGROUND_LOCATION` and Play's multi-week
background-location review. `geolocator` supports both natively — no paid plugin.

### D015 — Live location rides Realtime Broadcast, not `postgres_changes`
**Decision.** Washer broadcasts to a private per-booking channel. A downsampled track (1 point/60s)
is persisted to `washer_locations` for dispute evidence.
**Reason.** Logical replication on a partitioned table needs `publish_via_partition_root`, and
`postgres_changes` evaluates RLS per change per subscriber on the highest-write table in the
system. Broadcast cuts writes 4× and removes that path entirely.

### D016 — Double-booking is prevented by a constraint, not only a lock
**Decision.** `btree_gist` plus a generated `assignment_window tstzrange` column (scheduled window
± a literal travel buffer, kept immutable) with
`EXCLUDE USING gist (washer_id WITH =, assignment_window WITH &&)` over live statuses. The row
lock stays.
**Reason.** `SELECT ... FOR UPDATE` protects only the read-modify-write you remembered to wrap.
The constraint makes the invariant structural. Changing the buffer requires a migration — accepted.

### D017 — Offer expiry is lazy; the sweeper only advances
**Decision.** Offers carry `expires_at`. `accept_offer()` rejects expired offers atomically. Cron
advances the chain but correctness never depends on its punctuality.
**Reason.** A 45-second window driven by a 60-second cron is a 105-second worst case. pg_cron 1.6
does sub-minute intervals, but latency should be the only thing at stake, not correctness.

### D018 — Certificate pinning dropped
**Decision.** No cert pinning on the washer app. Effort goes to root/jailbreak detection and
attestation instead.
**Reason.** Pinning a Supabase endpoint whose certificates rotate outside our control is a
self-inflicted outage. Revisit only behind a custom domain we control, with a backup pin and a
remote kill switch.

### D019 — Public keys in the bundle are not secrets
**Decision.** The Supabase publishable key and the Maps key ship in the app by design; Maps is
defended by bundle-ID/SHA and API restriction. The rule is: no `service_role`, no Razorpay
`key_secret`, no FCM server key.
**Reason.** The original spec's absolutism would have someone "fixing" a non-bug later.

### D020 — Unsigned iOS builds on PRs
**Decision.** PRs run `flutter build ios --no-codesign`. Signed builds run on `main` and tags only.
**Reason.** Signed IPAs on every PR mean macOS runners (~10× minutes) and signing credentials
exposed to fork PRs. Same green/red signal, a fraction of the cost and risk.

### D021 — Riverpod 3.x
**Decision.** Riverpod 3 over the spec's 2.x.
**Reason.** 2.x is in maintenance. 3's offline persistence is directly useful for the washer outbox.

### D022 — One Firebase project for now
**Decision.** `daddy-car-wash-dev` created. Staging and prod deferred until M3.
**Reason.** No reason to have production cloud resources idle for two months. One command each when
needed; flavors are already designed for three.

### D023 — Git conventions
**Decision.** `SkyKraft/daddy-car-wash`, private. `main` protected: PR required, CI green required,
linear history, stale approvals dismissed. Squash merge only. Conventional commits enforced by hook
and CI. Secrets in GitHub Environments (dev/staging/prod), not repo-level, so production keys are
unreadable from a fork PR. `gitleaks` pre-commit as a second net.

### D024 — Local Docker sized defensively
**Decision.** colima at 4 CPU / 6 GB / 15 GB disk.
**Reason.** The host has 10 cores and 16 GB RAM but only **20 GB free disk**. Capping the VM disk
below host headroom means a runaway container fails inside the VM instead of wedging the Mac.
**Watch.** Total projected consumption (Supabase images ~6 GB, pub cache ~2 GB, node_modules
~0.5 GB, build artifacts ~4 GB) is most of the remaining headroom. Freeing ~30 GB is recommended
before M2.

### D025 — D003 spike result: third-party auth is **hosted-only**
**Verified 2026-09-12.** Two halves, two outcomes.

*Works.* The D004 identity bridge is confirmed against local Postgres. With
`request.jwt.claims` carrying a Firebase-shaped `sub`, `app.current_user_id()` resolves it to the
internal uuid and RLS isolates rows correctly. Critically it **fails closed**: an unknown Firebase
UID makes the helper return `NULL`, the predicate `customer_id = NULL` evaluates to NULL rather
than true, and the row is denied. Verified with three cases — two users seeing only their own
booking, and a stranger seeing nothing.

*Does not work locally.* The local stack cannot validate Firebase-issued RS256 tokens. Local
PostgREST is configured with a symmetric `PGRST_JWT_SECRET` and no JWKS endpoint, and
`supabase config push` confirms `[auth.third_party.firebase]` is a property of a **linked hosted
project**, not of the local containers.

**Consequence.** RLS *policy logic* is fully testable locally, so pgTAP and CI need no cloud
dependency and no secrets — which is better for CI than the original plan. But running the Flutter
apps end-to-end against authenticated endpoints requires a **hosted Supabase dev project**. That is
an M1 need, not an M0 blocker.

**Considered and rejected.** A token-exchange Edge Function would work identically local and
hosted, giving a fully offline dev loop. Rejected because it means owning security-critical JWT
minting — JWKS caching, key rotation, expiry, and a second refresh path in the client — to avoid a
free hosted project. Revisit only if the hosted dependency becomes painful.

### D026 — Postgres 17.6, not 15
**Decision.** The Supabase CLI provisions Postgres 17.6.1. The spec said 15; we take 17.
**Reason.** Newer is strictly better here — improved partitioning (relevant to `washer_locations`)
and no downside for anything we need. Extensions verified present: postgis 3.3.7, btree_gist 1.7,
pgtap 1.3.3, pg_cron 1.6.4, pg_net 0.20.4, pgcrypto 1.3. pg_cron at 1.6 confirms the sub-minute
scheduling assumption in D017.

### D027 — Test strategy follows from D025
**Decision.** RLS correctness is proven by pgTAP against the local stack with claims injected
directly. End-to-end token validation is proven once, in M1, against a hosted dev project.
**Reason.** Separates *our* logic (policies — tested exhaustively, offline, every PR) from
*Supabase's* logic (token validation — verified once, not re-tested per commit).

## 2026-09-12 — M0 build

### D028 — Surge applies to base + addons + travel (spec contradiction, resolved)
**Found while writing the money tests.** §4.3 states the rule as:

> `surge = zone.surge_multiplier applied to (base + addons)` — **NOT** to travel or GST

But §4.2's worked example reaches its ₹139 surge line by surging
`base + addons + travel` (₹697 × 0.2 = ₹139.40). Surging only `base + addons` gives
₹648 × 0.2 = **₹129.60**. The two cannot both be right.

**Resolved 2026-09-12 — owner's call: follow the worked example.** Surge applies to
`base + addons + travel`. The recommendation was the rule text (travel is cost recovery for
reaching the door, not service margin, so surging it charges twice for the same scarcity); the
owner chose the example. It earns ~₹10.61 more per surged booking and matches the ₹809 the spec
prints, which is what customers were shown.

**Implemented.** `paise_test.dart` reproduces §4.2 end to end: surge ₹139.40, subtotal ₹686.40,
GST ₹123.55, total ₹809.95, rounding up to ₹810 with a ₹0.05 round-off line per D007. The §4.3
rule text is now wrong and must be corrected when the spec is next revised.

### D029 — `Paise` is an extension type over `int`, with rates in basis points
**Decision.** Money is `extension type Paise(int)`. Every rate — GST, surge, percentage coupons —
is an integer in basis points. No price calculation touches floating point at any step.
**Reason.** `49900 * 1.2` is `59880.000000000007` in IEEE-754. A total assembled from values like
that will not reconcile against its own line items, which is precisely the invariant the spec
demands. Basis points also match `gst_rate_bps` on the booking snapshot (D010). The extension type
costs nothing at runtime while making paise-vs-rupees a compile-time error.
**Rounding.** Half-up via integer floor division. `floorDiv` is exposed for test because Dart's
`~/` truncates toward zero, which rounds negative amounts — discount lines — the wrong way.

### D030 — Melos config lives in `pubspec.yaml`, not `melos.yaml`
**Decision.** The spec calls for a `melos.yaml`. Melos 8 no longer reads one — configuration moved
into a `melos:` block in the workspace root `pubspec.yaml`, and the script schema changed so that
per-package commands nest under `exec.command` rather than sitting in `run`.
**Reason.** Not a choice; the tool requires it. Caught by CI on the first run, which is the CI
pipeline earning its keep before a single feature was built.
**Also.** `analyze` and `format` run once from the workspace root rather than fanning out per
package — both commands already walk the whole workspace, so the fan-out was pure overhead. Only
`test` genuinely needs to execute inside each package.

### D031 — Melos is a global CLI, not a workspace dependency
**Decision.** `melos` is installed with `dart pub global activate` and is deliberately absent from
the root `dev_dependencies`.
**Reason.** A pub workspace has one shared resolution. `custom_lint` pins `cli_util ^0.4.2`; Melos 8
requires `>=0.5.0`. The two cannot coexist in one lockfile, and the design-system lint the spec
demands matters more than having the task runner version-pinned. Melos reads its config from
`pubspec.yaml` regardless of whether it is a dependency.

### D032 — Design-system enforcement is a real analyzer plugin
**Decision.** `packages/dcw_lints` implements `dcw_no_raw_color` and `dcw_no_raw_text_style` as
`custom_lint` rules at ERROR severity, exempting `packages/dcw_ui`, tests and generated files.
**Reason.** The spec requires "a lint rule to enforce it" and none exists off the shelf. A CI grep
would have caught violations after the fact; an analyzer plugin catches them as you type, which is
where the cost of the mistake is lowest. Runs again in CI so it cannot be ignored.

### D033 — Sentry is wired at the seam, not yet connected
**Decision.** `bootstrap()` routes both `FlutterError.onError` and `runZonedGuarded` into one place,
but no DSN is configured yet.
**Reason.** The two error channels reach different destinations by default, and retrofitting that
seam later means auditing every call site. The DSN is a five-line change at a single point once the
Sentry projects exist. Deferred, not forgotten.

### D034 — iOS flavors ship as entry points now, Xcode schemes later
**Decision.** Android has three real product flavors with distinct application IDs, so all three
environments install side by side on one device. iOS selects its environment through the entry
point and `--dart-define` only; there are no per-flavor Xcode schemes or bundle IDs yet.
**Reason.** iOS flavors require editing `project.pbxproj`, which is not safely scriptable and is a
common source of corrupted projects. The dart-define path gives correct runtime behaviour today,
and schemes become necessary only when TestFlight distribution starts (M3). Doing it then, by hand,
in Xcode, is both safer and better timed.
**Consequence, stated plainly.** Until then a tester cannot hold two iOS environments on one device.
Android testers can.

### D035 — Release signing uses debug keys until store distribution
**Decision.** `buildTypes.release` signs with the debug keystore.
**Reason.** So `flutter run --release` works for performance profiling now. Real keystores and
Play/App Store credentials land with M8, held in GitHub Environments rather than the repo.

### D036 — Next.js 16 and React 19, not the spec's Next 15
**Decision.** The ops console runs Next 16.3 / React 19.2.
**Reason.** `create-next-app` provisions current stable, and nothing in the console's requirements
argues for pinning a year back. Same reasoning as taking Postgres 17 over the spec's 15 (D026).

### D037 — The service_role boundary is enforced in code, not by convention
**Decision.** `createAdminClient()` throws at import time if it is ever pulled into a browser
bundle, and reads a variable deliberately *not* prefixed `NEXT_PUBLIC_`.
**Reason.** "Never expose service_role to the browser" is the kind of rule that holds until someone
adds an import to a shared module at 6pm. A thrown error at the boundary is cheaper than a leaked
key. Note that even service_role cannot rewrite the append-only tables — that is a GRANT, not RLS.

### D038 — Melos is off the critical path; `tools/verify.sh` replaces it
**Decision.** CI and the documented local workflow both run `./tools/verify.sh`, which calls plain
`dart`/`flutter` commands. The `melos:` config stays in `pubspec.yaml` for anyone who prefers it,
but nothing depends on it.
**Reason.** Melos was already forced out of the dependency tree by a real constraint conflict with
`custom_lint` (D031). Once it is not a dependency, its workspace detection relies on a resolved
`.dart_tool` that CI does not reliably have — reproduced in isolation, and the cause of three
separate red builds that had nothing to do with the commits that surfaced them. Pinning the version
did not fix it.
**Trade-off, stated.** This deviates from the spec, which mandates Melos. The spec's actual
requirement — one command that formats, analyzes and tests every package — is met, and now the same
script runs in both places, so a green local run means a green CI run.

### D039 — Branch protection is unavailable on this plan ⚠️ NEEDS A CALL
**Blocked 2026-09-12.** Both the branch-protection API and the rulesets API return
`403 Upgrade to GitHub Pro or make this repository public`. `SkyKraft/daddy-car-wash` is private on
a free plan, where neither feature is available.

**What this costs.** D023's protections — PR required, green CI required, linear history, no force
push to `main` — cannot be enforced. CI still runs on every push and every PR, so a failure is
*visible*; it is simply not *blocking*. The spec's "red CI blocks merge" is therefore currently
"red CI is obvious but ignorable".

**Mitigation in place.** `tools/install-hooks.sh` points git at a version-controlled `pre-push`
hook running format and analyze. That is a weaker guarantee: it protects only machines that ran the
installer, and `--no-verify` skips it.

**The options, for the owner:**
1. **GitHub Pro**, around $4/month, which enables protection on private repositories. Recommended —
   it is the cheapest line item in this project and it buys back a stated requirement.
2. Make the repository public. Not appropriate for a commercial product before launch.
3. Accept convention plus the local hook, and revisit before more than one person has push access.

Nothing else in the build depends on this, so it is not blocking — but it should not be forgotten,
because its cost rises the moment a second developer joins.

### D040 — Design-system rules moved off `custom_lint` to a standalone checker
**Decision.** `packages/dcw_lints` is now a plain Dart executable using `analyzer` directly.
`dart run dcw_lints` runs in `tools/verify.sh`, in CI and on pre-push. `custom_lint` is gone.
**Reason.** `custom_lint` pins `analyzer ^8`. That blocked `melos` (D031/D038) and then blocked
`freezed`, which the spec mandates for every model — an unwinnable trade, since the model layer is
load-bearing and IDE-time lint feedback is a convenience.
**What was kept and what was lost.** The detection is the same AST inspection at the same precision,
so the guarantee is unchanged and it is now unit-tested (19 tests) in a way the plugin never was.
What is lost is the squiggle as you type; violations now surface at pre-push and in CI instead.
**A bug this surfaced.** A *syntactic* parse cannot distinguish `Color(0xFF…)` from a function
call, so implicit-const constructor invocations arrive as `MethodInvocation` rather than
`InstanceCreationExpression`. The first implementation only handled the latter and silently missed
the most common way anyone writes a colour. Both shapes are now handled, and both are tested.

### D041 — The apps run against `FakeAuthService` until Firebase Auth is enabled
**Decision.** `bootstrap()` wires `FakeAuthService`. Swapping in the Firebase implementation is one
line, at one place.
**Reason.** Firebase Auth cannot be initialised until someone opens the console once (D039's
sibling blocker), and waiting on that would have stalled every screen behind it. The fake behaves
identically from the app's point of view — codes expire, wrong codes fail, a signed-out user has no
token — so routing, rate limiting, error rendering and the profile flow are all exercised for real
rather than mocked around.
**Risk, stated.** What is *not* exercised is Firebase's own behaviour: reCAPTCHA on iOS, Play
Integrity on Android, and real SMS delivery in India. Those are verified once, on a device, when
the console is enabled — which is also when D025's hosted-Supabase dependency gets settled.

### D042 — Riverpod 3 removed `StateProvider` and `AsyncValue.valueOrNull`
**Decision.** Typed `Notifier` subclasses replace `StateProvider`; `.value` replaces
`.valueOrNull`.
**Reason.** Not a choice — the API changed. Recorded because both produce confusing errors
(`AsyncValue<InvalidType>` rather than "this getter is gone"), and the next person to hit them
should not have to re-derive the cause.

### D043 — A dev-only auth service that mints a local Supabase JWT
**Decision.** `LocalDevAuthService` signs the dev build in as a seeded profile and mints an HS256
token the local stack accepts. Wired through `DcwBackend.initialize(accessToken:)` — the same hook
Firebase will use.
**Reason.** Without a token the client is `anon`, RLS hides everything, and every screen renders its
empty state. That tells you nothing about whether a screen works, and it made the whole booking
funnel unexercisable before Firebase Auth exists.
**Why it is not a hole.** The token is signed with Supabase's well-known *local development*
secret, which no deployed environment uses, so a token minted here is worthless anywhere else. The
constructor throws outside the dev flavor regardless.

### D044 — iOS needs `NSAllowsLocalNetworking` to reach a local Supabase
**Decision.** Both apps' `Info.plist` declare `NSAllowsLocalNetworking`.
**Reason.** iOS blocks cleartext HTTP by default and does so *silently* — the request simply never
completes, with no error in the log, which reads exactly like a hung future. The key permits
local-network connections only; it does not open arbitrary cleartext to the internet.

### D045 — `.order()` in supabase_dart defaults to DESCENDING
**Decision.** Every `.order()` call passes `ascending:` explicitly.
**Reason.** The default is descending, not ascending. It listed a day's booking slots backwards —
3pm first, 8am last — which looked like a sorting bug in our code and was not. Recorded because the
next person will hit it too.

### D046 — Razorpay orders use auto-capture
**Decision.** `payment_capture: 1` on every order, and `payment_status = 'authorized'` exists in
the enum but is never a resting state.
**Reason.** Manual capture means an authorized-but-uncaptured state, which is a second
reconciliation problem — a second cron, a second failure mode, a second way for money to sit in
limbo — for no benefit at this size. Revisit only if fraud review ever needs a hold.

### D047 — The booking id travels in the Razorpay order's `notes`
**Decision.** Orders carry `notes.booking_id`, and the webhook matches on that rather than on our
own `payments` row.
**Reason.** The webhook must work even when our order row was never written — the client can die
between our order call succeeding and our own insert, and the payment is real either way. Matching
on something Razorpay echoes back removes that dependency entirely.

### D048 — `create-payment-order` runs as the CALLER, not service_role
**Decision.** It forwards the user's Authorization header so RLS decides whether the booking is
theirs, and reads the amount from the booking row rather than the request.
**Reason.** service_role would let any signed-in user start a payment against anyone's booking, and
a client-supplied amount would let someone pay one rupee for a full detail. Both are one line away
from being wrong, so both are stated here.

### D049 — Dispatch is a ranked exclusive chain, not a broadcast — 2026-09-13
**Decision.** One washer at a time holds a live offer for a booking. Decline or lapse passes it to
the next rank. `app.eligible_washers()` applies hard filters only (zone, capability, KYC, working
hours, a free assignment window) and orders survivors by acceptance rate, then rating, then fewest
jobs that day.
**Reason.** A broadcast is faster to build and produces the race every "first tap wins" marketplace
has: several washers commit, all but one is told no afterwards, and acceptance rate becomes a
lottery rather than a signal. Ordering by acceptance rate before rating is deliberate — a washer who
says yes is worth more to a waiting customer than one who is marginally better and usually declines.
The freedom check mirrors the exclusion constraint exactly rather than approximating it, so a washer
the constraint would reject is never offered the job in the first place.

### D050 — A `RAISE` rolls back the function's own writes, so expire-on-refuse is dead code — 2026-09-13
**Decision.** `accept_offer` refuses a lapsed offer without marking it expired. Retirement happens in
`app.offer_next`, which does not raise.
**Reason.** Found by a test that asserted the refused offer became `expired` and watched it stay
`offered`. `RAISE EXCEPTION` aborts the function's subtransaction, so any write on a raising path is
rolled back with it. Such a write reads as bookkeeping and does nothing — exactly the placeholder
logic this project forbids. The same reasoning removed a `superseded` write on the already-assigned
path; the winner's own transaction had already done it.

### D051 — Milestone timestamps are a view over `booking_events`, not columns on `bookings` — 2026-09-13
**Decision.** `booking_timeline_v` pivots the event log into `confirmed_at`, `assigned_at`,
`en_route_at`, `arrived_at`, `started_at`, `completed_at`. No new columns were added to `bookings`.
**Reason.** Denormalised timestamps are a second source of truth that can silently disagree with the
log, and the log is what an ops dispute is actually settled from. The view costs a `group by` on an
indexed foreign key; a disagreement between `bookings.arrived_at` and the event that says otherwise
costs a refund argument. `assigned_at` predates this decision and stays where it is.

### D052 — Completion is gated on OTP *and* checklist *and* photographs — 2026-09-13
**Decision.** `complete_job` requires every mandatory checklist item done, the configured number of
`after` photos, and the customer's completion code — in that order, failing on the first. `start_job`
likewise requires the `before` photos before it will even look at the start code.
**Reason.** The photo count is checked before the code because a "before" photo taken after the wash
began proves nothing, and arrival is the only moment that can be enforced. Checking the checklist
before the code means a washer standing with the customer is told what is actually missing rather
than being sent to ask for a code that will not help. This is the gate earnings depend on, so it is
deliberately the strictest function in the system.

### D053 — A cash job writes a `payments` row, not just a status flag — 2026-09-13
**Decision.** Completing a COD booking inserts `payments(provider='cash', collected_by=<washer>)`
keyed on `idempotency_key = 'cod:<booking_id>'`, then marks the booking paid.
**Reason.** Cash exists in a washer's pocket until someone confirms it reached the company. Flipping
`payment_status` alone would record that the customer paid while leaving nothing for ops to
reconcile against, and no way to answer "who is holding today's takings".

### D054 — The job screen renders the server's step, and keeps no progress of its own — 2026-09-13
**Decision.** `WasherJob.step` is derived from `status`. The screen holds no local notion of how far
along the job is, and every action refetches rather than assuming it succeeded.
**Reason.** A washer's phone dies mid-wash more often than anyone would like, and a job continued on
a second device must resume where it *stands*, not where the first device last remembered. It also
removes a whole class of bug: there is no local state that can disagree with the server, because
there is no local state.

### D055 — Gates are computed once and drive both the button and its explanation — 2026-09-13
**Decision.** `_blockReason()` returns the single reason the next step cannot be taken, or null. The
button's `onPressed` and the text beneath it both come from that one call.
**Reason.** The first draft had a gate widget and a parallel provider each working it out. That is
two implementations of one rule, and the failure mode is the worst kind of screen: a disabled button
whose stated reason is no longer true. The checklist is named before the photos because it is what
the washer is standing there doing.

### D056 — The camera is an interface, not a direct ImagePicker call — 2026-09-13
**Decision.** `CameraSource` has one method and is injected through a provider.
**Reason.** The part that can be wrong is the gate logic — how many photos count, whether backing out
of the camera counts as one — and none of that is testable against a real camera. A test now asserts
that cancelling the camera four times still leaves four photos outstanding, which is a real bug this
shape catches.

### D057 — Vehicle class labels moved into dcw_ui — 2026-09-13
**Decision.** `DcwVehicleClassDisplay` carries the label and icon for each class; `DcwVehicleCard`
uses it rather than its own private copy.
**Reason.** The washer's job card needed the same spelling. A class called "Two wheeler" in one app
and "Bike" in the other is two products, and the second copy is always the one that drifts.

### D058 — The outbox queues work, not decisions — 2026-09-13
**Decision.** Checklist ticks, photographs, `depart` and `arrive` go through a durable queue.
`start_job` and `complete_job` never do.
**Reason.** Both OTP steps hinge on a code the customer reads aloud while standing there. A queued
code that turns out to be wrong fails an hour later, when the one thing that would fix it — asking
again — has driven away. The queued actions are exactly the ones whose failure the washer does not
need to be present for.

### D059 — Queued work is shown as done; the gate still counts only what the server has — 2026-09-13
**Decision.** A photograph or tick waiting to upload renders as captured, and the completion gate
reports "N changes still to upload" rather than "take more photos".
**Reason.** These are two different numbers and conflating them gives the worst screen in the app.
Showing an empty tile has the washer photograph the same panel twice; letting queued work satisfy
the gate produces a button that looks ready and is refused by the server, which counts rows and not
intentions. Saying both things plainly is the only honest option.

### D060 — Queue first, then send — 2026-09-13
**Decision.** Every queued action is written to the store before the request is attempted, not
enqueued on failure.
**Reason.** Send-then-queue-on-failure loses the work if the app dies between the two, and the
washer has no way to tell which happened. Writing first costs one local write on the common path.

### D061 — No connectivity plugin — 2026-09-13
**Decision.** The outbox retries on a timer while anything is queued, and immediately when the app
returns to the foreground. Nothing asks the platform whether there is a connection.
**Reason.** A washer in a basement car park is not "offline" in a way any platform API reports
reliably — the radio is up and the packets go nowhere. A flush that simply fails costs one request
and gives a truthful answer. Coming back to the foreground is the signal that actually correlates
with walking outside.

### D062 — A refresh that fails keeps what is already on screen — 2026-09-13
**Decision.** `DcwAsyncView` is given `hasError: x.hasError && x.value == null`, so only a first load
with nothing to show becomes an error state.
**Reason.** Found by a test. A washer who lost signal mid-wash had the address, checklist and photo
tiles replaced by "could not load this job" — throwing away the only copy of it they had. The
failure belongs in the snackbar, not in place of the work.

### D063 — Riverpod 3 retries failed providers on its own — 2026-09-13
**Decision.** Left on. Noted here because it is not obvious and it shows up in tests as a pending
timer after any provider error.
**Reason.** It is the behaviour we want on a phone with patchy signal, and turning it off to make a
test tidy would be optimising the wrong thing. Tests that deliberately fail a provider let the retry
succeed before they finish.

### D064 — Confirmation dispatches immediately; the cron is the safety net — 2026-09-13
**Decision.** An AFTER UPDATE trigger on `bookings` calls `app.offer_next()` when a booking becomes
`confirmed`. `dcw-dispatch-pending` stays, every two minutes.
**Reason.** Without the trigger a customer who has just paid waits up to two minutes before any
washer is even asked. The trigger swallows its own failures: it fires inside the transaction that
recorded the payment, and losing a payment to make an offer prompt would be an extraordinarily bad
trade. AFTER rather than BEFORE, because `offer_next` reads the booking's status itself and a BEFORE
trigger would hand it a row that still says `pending_payment`.

### D065 — `booking_events` holds transitions only — 2026-09-13
**Decision.** Dispatch notes ("chain exhausted", "immediate dispatch failed") go to `audit_log` via
`app.note_dispatch()`. They were briefly written to `booking_events` with `from_status = to_status`.
**Reason.** A test caught it: `02_transitions_test` asserts exactly one event per transition, and it
is right to. `booking_events` is what a customer's timeline and an ops dispute are read from, so a
row that is not a transition either corrupts the ordering or has to be filtered out at every read —
and "the dispatcher could not find anybody" is not something a customer's history should carry.
Fixed by replacing both functions in a new migration, since the originals had already run.

### D066 — Notifications hang off the status change, not off each RPC — 2026-09-13
**Decision.** One `after update of status` trigger decides what every transition tells the customer
and the washer. `app.notify()` is the only way a row reaches the queue.
**Reason.** A booking's status is the single fact all these messages describe. Hanging them off the
transition means a status change can never happen without the people involved being told — including
the ones ops makes by hand, which no RPC would have covered. `app.notify()` returns null rather than
raising for an unknown or suppressed template, so a typo in a trigger cannot roll back the transition
it was describing.

### D067 — Postgres knocks; the Edge Function reads the queue — 2026-09-13
**Decision.** `app.dispatch_push()` posts an empty body to `send-push`, which then queries
`notifications` itself with the service role.
**Reason.** The alternative is Postgres holding the Firebase service account and calling FCM per
row. A database that can send push notifications is a database whose compromise sends push
notifications — to every user, with any content. The knock carries a shared secret that grants
nothing except "drain the queue you were going to drain anyway".

### D068 — Transactional categories cannot be turned off — 2026-09-13
**Decision.** `set_notification_preference` accepts only `marketing`. Everything else raises.
**Reason.** DPDP makes the marketing/transactional split a consent question rather than a courtesy,
and it cuts both ways: marketing must be refusable, and "your washer has arrived" must not be. A
crafted request that could silence arrival notices is a request that could silence them and then
dispute the visit.

### D069 — The live position is broadcast; the stored track is downsampled server-side — 2026-09-13
**Decision.** `record_location` keeps at most one point per 15 seconds per booking, and only while
the booking is `washer_en_route`, `washer_arrived` or `in_progress`.
**Reason.** The client is not trusted to throttle itself — a buggy build at 1Hz would fill a
partition a day — and the status check is what stops a stuck timer logging where a washer went on
their evening off. The customer's live view comes from Realtime Broadcast (D015); this is the record
kept for disputes.

### D070 — Tracking is visible for the length of one job and no longer — 2026-09-13
**Decision.** `booking_washer_position_v` returns the single most recent point, to the booking's
customer, its washer, or an admin, and only while the job is live.
**Reason.** "Most recent row" is not a row-level predicate, so this cannot be an RLS policy — the
same reason `washer_job_v` exists (D013). Ending visibility at completion is deliberate: that is the
moment a washer's location stops being the customer's business.

### D071 — A test that counts queue rows must empty the queue first — 2026-09-13
**Decision.** `12_jobs_test` deletes `job_queue` inside its transaction before asserting.
**Reason.** pg_cron fills that table on a real schedule against the seeded bookings, so the test
passed only while the database was young enough. It failed the first time a reset was followed by
more than five minutes of work — the kind of failure that looks like a flake and is not.

### D072 — Distance is computed in PostGIS, not twice — 2026-09-13
**Decision.** `booking_washer_position_v` returns `distance_metres`. The Dart haversine that briefly
existed alongside it was deleted, along with its tests.
**Reason.** The client has the washer's coordinates and not the customer's, so computing distance
there would have meant shipping the door's location to the phone and reimplementing a formula
PostGIS already has. Two implementations of one measurement is one that drifts. The client keeps
`etaFrom()`, which turns the server's metres into minutes and is genuinely a presentation choice.

### D073 — No map, for now — 2026-09-13
**Decision.** The tracking screen shows distance, ETA and a step timeline. It does not embed a map.
**Reason.** A Google Maps widget with no API key is a grey rectangle, which is worse than the
information it replaces. What a customer actually asks is "how long" and "has anything gone wrong",
and both are answered without a tile server. **This needs the owner's Maps API key to finish** — the
screen is built so the map drops into the space above the headline without the rest changing.

### D074 — The GPS runs only while a job is live, enforced on the device too — 2026-09-13
**Decision.** `locationBroadcastProvider` is a family generator scoped to one booking, and yields
nothing unless the booking is `washer_en_route`, `washer_arrived` or `in_progress`.
**Reason.** The server already refuses writes outside those statuses, but refusing after the fact
still costs the washer their battery for the whole wait — and battery is the thing most likely to
make someone turn the app off. Scoping to the provider means there is no global "track the washer"
switch that could be left on, because there is nothing for one to be attached to.

### D075 — A dropped position is never retried — 2026-09-13
**Decision.** `publish` failures are discarded. Positions do not go through the outbox.
**Reason.** The next fix supersedes the last one completely. A queue of stale positions would replay
a journey that already happened, which is the one thing a live map must not do — the customer would
watch their washer drive a route they finished ten minutes ago.

### D076 — Location refusal is told to the washer — 2026-09-13
**Decision.** The job screen says "the customer cannot see you" when permission was refused, and
confirms sharing while it works.
**Reason.** The person harmed by a silent refusal is the customer, who is staring at a screen that
will never update with no way of knowing why. The washer is the only one who can fix it and the only
one who will never otherwise find out.

### D077 — Permission is asked for with a card first, at a moment that makes sense — 2026-09-13
**Decision.** Both apps show an explaining card before triggering the system dialog. The washer sees
it as soon as they are active; the customer only once they have a booking.
**Reason.** The platform grants exactly one prompt and a refusal is permanent, so it is worth a
sentence before spending it. "Can we send you notifications" on first launch is a question about
nothing, and the answer is no. "Offers last 45 seconds" and "we will tell you when your washer
arrives" are questions about something that just happened.

### D078 — The deep link from a tapped notification is handled at the app root — 2026-09-13
**Decision.** `CustomerApp` and `WasherApp` listen to the registrar and route the pending link.
**Reason.** A tap can arrive while any screen is on top, including none at all during a cold start.
A handler owned by a screen misses both. Read-and-clear, so a rebuild does not navigate to the same
notification twice.

### D079 — The console mints its own dev session, and `??` was the wrong operator — 2026-09-13
**Decision.** `mintDevToken` uses `process.env.SUPABASE_JWT_SECRET || LOCAL_JWT_SECRET`.
**Reason.** An env var that is present but blank is an empty string, not undefined, so `??` never
fell back and every token was signed with `""`. Postgres rejected them with "no suitable key or
wrong key type", which reads like a misconfiguration somewhere else entirely and cost real time to
find. Worth recording because the same operator appears wherever env vars have defaults.

### D080 — The console disables Next's fetch cache — 2026-09-13
**Decision.** The Supabase client passes `cache: "no-store"` on every request.
**Reason.** Next's App Router caches `fetch` by default. A cached query in an operations console is
a wrong answer served confidently, and worse, it can serve one admin's result to another. Found
because a failed first request was cached and every retry returned the same failure.

### D081 — Ops actions are Postgres functions, not console UPDATEs — 2026-09-13
**Decision.** Assignment, blocking, document review and configuration all go through SECURITY
DEFINER functions that audit themselves.
**Reason.** The spec's rule — logic touching money, assignment or state transitions lives in
Postgres — plus the observation that an audit trail depending on the caller remembering to write one
has gaps exactly where it matters. Each function calls `app.require_admin()` first, because these
run as definer and bypass RLS entirely: without that check SECURITY DEFINER is SECURITY DISABLED.

### D082 — Some ops actions refuse rather than warn — 2026-09-13
**Decision.** A washer with live jobs cannot be blocked. An unassignment needs a reason. A document
rejection needs a reason. `ops_set_config` refuses an unknown key rather than inserting it.
**Reason.** Each is a mistake that is invisible at the moment it is made and expensive later: a
customer left with a half-washed car, a dispute with no explanation on the row, a washer told "no"
with nothing to act on, and a policy setting that looks saved and is read by nothing.

### D083 — Clock reads happen behind an await — 2026-09-13
**Decision.** `requestNow()`, `todayIst()` and `isoDaysAgo()` in `web/ops/src/lib/now.ts` are async.
**Reason.** React 19's purity lint refuses `Date.now()` during render, and it is right: a component
that reads the clock in three branches gets three slightly different answers. An async boundary says
"captured once, per request" and makes the lint's point structurally rather than by suppression.

### D084 — Every console query was run against the real schema before being trusted — 2026-09-13
**Decision.** A sweep script fetches all eighteen routes and reports which ones render a query
failure.
**Reason.** Six pages were querying columns that do not exist — `zones.is_active` (it is
`is_serviceable`), `coupons.coupon_type` (`type`), `refunds.processed_at` (absent),
`washer_earnings.amount_paise` (`net_paise`) — and three more embedded a relationship PostgREST
cannot resolve, because `washer_shifts`, `washer_earnings` and `booking_offers` all reference
`washer_profiles` rather than `profiles` directly. TypeScript cannot catch any of this: the queries
are strings. Only running them can.

### D085 — The console's home page counts work, not achievements — 2026-09-13
**Decision.** Six cards, each a count of things waiting on a person, each linking to the queue.
**Reason.** A dashboard of revenue and booking totals answers "how are we doing", which nobody opens
an operations console to ask at nine in the morning. "Two bookings need a washer in the next two
hours" is the thing that needs someone.

### D086 — Every tax rate is configuration, never a literal — 2026-09-13
**Decision.** `washer_commission_bps`, `washer_tcs_bps`, `washer_tds_194o_bps` and
`washer_employee_rate_bps` live in `app_config`.
**Reason.** TCS under CGST §52 has already moved from 1% to 0.5%, and TDS under §194-O from 1% to
0.1%. A rate compiled into a function is a rate that needs a migration and a deploy to obey a
notification that took effect last week — and the change is always retroactive to a date that has
passed.

### D087 — The washer is paid out of the taxable value, never the total — 2026-09-13
**Decision.** `record_earning` computes from `subtotal_paise`, not `total_paise`.
**Reason.** The GST on a booking is collected for the government. Paying a washer a share of the
total would be paying them out of tax, and would overstate every commission and withholding
calculation downstream. Asserted directly.

### D088 — Cash collected is a ledger debit, not a deduction from the earning — 2026-09-13
**Decision.** A COD job books the full earning and separately debits the washer for the cash they
took, including its GST, because that is what is physically in their pocket.
**Reason.** Netting the cash off the earning would make `washer_earnings` a record of what was paid
rather than what the job was worth, and the two need to be different rows for any later dispute or
tax return to be answerable.

### D089 — A payout settles a period against that period's cash — 2026-09-13
**Decision.** `build_payout` subtracts only cash collected on jobs within the same IST date range.
**Reason.** The first version subtracted every outstanding collection, which let a job in a later
period reduce this payout and then reduce the later one as well — the same rupee withheld twice. A
test that should have produced ₹699 produced nothing, which is how it was found. The period is
explicitly IST, because a range computed in the server's timezone silently misses every job after
6:30pm.

### D090 — Rate limiting lives in Postgres, not in the function — 2026-09-13
**Decision.** `app.check_rate_limit()` records the hit and then counts it, keyed per user and per IP.
**Reason.** Deno isolates do not share memory: an in-process counter limits one instance while the
platform runs twenty, and resets on every cold start. Recording before counting is deliberate —
counting first lets two concurrent requests both see room and both proceed, which is exactly the
burst a limiter exists to stop. A caller with no identifier is keyed as `unknown` rather than waved
through, because otherwise omitting the header the limiter keys on makes it optional.

### D091 — The webhook is rate limited after signature verification, not before — 2026-09-13
**Decision.** `razorpay-webhook` verifies the HMAC first, then checks the limit.
**Reason.** Verification is a hash with no I/O and is the cheaper way to shed junk; the rate limit
costs two database round trips and exists to protect the writes below it. The ceiling is far above
anything Razorpay sends, and a 429 is safe because Razorpay retries any non-2xx — it delays a
payment confirmation rather than losing one.

### D092 — The limiter fails open, loudly — 2026-09-13
**Decision.** If the rate-limit store cannot be reached, the request proceeds and an error is logged.
**Reason.** A limiter that fails closed takes the whole endpoint down with it. An outage is a worse
outcome than a burst, and the log is what makes the trade visible rather than silent.

### D093 — A wash is rated once — 2026-09-13
**Decision.** `rate_booking` refuses a second rating on the same booking.
**Reason.** A rating that can be changed after the washer has seen it is a lever, and the argument
that follows is not one support can settle. The washer's average is written through rather than
recomputed, because recomputing means scanning every job they have ever done on every rating.

### D094 — D008's surge clause is live, but not for the reason D008 gave — 2026-09-13
**Decision.** `reschedule_booking` compares the zone's *current* surge against the multiplier
snapshotted on the booking.
**Reason.** Surge is a zone property, not a slot one, so two slots in one zone cannot differ and the
"book off-peak, move to peak" arbitrage D008 described is not expressible today. The comparison is
still live: ops raising a zone's surge would otherwise let anyone already holding a booking there
move within it at the old price. When surge becomes time-varying, the same comparison closes the
original hole without changing.

### D095 — A ticket and its first message are one transaction — 2026-09-13
**Decision.** `open_ticket` inserts both, or neither.
**Reason.** A ticket row with no message in it is something nobody can answer and nobody can
close — it sits in the queue looking like work. Two round trips from a client is exactly how one
gets created.

### D096 — A customer replying reopens a resolved ticket — 2026-09-13
**Decision.** `reply_to_ticket` sets the status back to `open` and clears `resolved_at`.
**Reason.** Leaving it resolved because somebody clicked resolve first is how a complaint gets
lost. The `resolved_at` clearing was found by the table's own check constraint, which is what that
constraint is for — a reopened ticket that still carried a resolution date would have counted as
resolved in every report.

### D097 — A ticket about a live job is urgent without anyone triaging it — 2026-09-13
**Decision.** `open_ticket` sets `urgent` when the booking is `washer_en_route`, `washer_arrived`
or `in_progress`.
**Reason.** Somebody is standing next to a car, waiting. Triage by hand loses the hour that
matters, and it is the one case where the right priority is derivable rather than a judgement.

### D098 — Closing a ticket is separate from resolving it, and confirmed — 2026-09-13
**Decision.** The console offers both, and closing asks first.
**Reason.** A closed ticket cannot be replied to, so the customer's only way back is to open a new
one and explain themselves again. That is occasionally right and never something to do by
misclicking.

### D099 — The customer's view of their washer is a projection, like the washer's of them — 2026-09-13
**Decision.** `booking_washer_v` gives the customer their washer's first name, rating, jobs
completed and vehicle type. Never a phone number. The booking query fills names from it rather than
embedding `profiles`.
**Reason.** `profiles` is self-only under RLS, which is correct — and it meant a customer embedding
their washer's row got null back, so "Ravi is on the way" rendered as "null is on the way" and
"Ravi will see this" on the rating sheet was a lie about nobody. **No test caught this**: the fake
repositories return whatever they are seeded with and do not model RLS, so every widget test passed.
It was found by querying the database as a seeded customer.

A first name only, because the surname is somebody's and recognising a stranger at your gate does
not need it. Deliberately not symmetric with `washer_job_v`, which gives the washer no customer name
at all — only the customer has to recognise someone.

### D100 — Masked calling returns nothing about who was called — 2026-09-13
**Decision.** `place-masked-call` reads both numbers with the service role, hands them to the
provider, and responds `{placed: true}`.
**Reason.** A number the app never receives is one it cannot cache, display, or leak in a
screenshot — and the washer's job view has no phone column for the same reason. Calling is offered
only between arrival and completion: before that the washer has nothing to say, and afterwards it is
contact with a stranger the customer never agreed to. An unconfigured provider returns 503 and the
app says so, because a spinner that never resolves is worse than a plain no.

### D101 — Each app carries its own catalogue; the design system carries a third — 2026-09-13
**Decision.** `apps/customer`, `apps/washer` and `packages/dcw_ui` each have `app_en.arb` /
`app_hi.arb` pairs.
**Reason.** Not duplication: a customer and a washer are different audiences, and the same failure
means different things to each. The design system needs its own because a vehicle class spelled
inside `DcwVehicleCard` cannot be translated by the app rendering it — which is why
`VehicleClass.label` now takes a `BuildContext`. A getter returning English would have looked
correct at every call site.

### D102 — A static const cannot know what language it is in — 2026-09-13
**Decision.** The support categories, the tracking timeline's steps and the onboarding slides all
became methods taking the catalogue. The onboarding page *count* stayed a constant.
**Reason.** Anything holding a sentence has to be built per locale. Anything holding a number does
not, and making it a method would have meant the paging logic needed a catalogue to know where the
end is.

### D103 — Times are formatted by intl, not by hand — 2026-09-13
**Decision.** `context.timeOf()` in `dcw_ui` wraps `DateFormat.jm` with the reader's locale and IST.
**Reason.** Five screens hand-rolled `'$hour12:$minute ${hour < 12 ? 'AM' : 'PM'}'`. That is correct
in English and wrong everywhere else — Hindi writes पूर्वाह्न and अपराह्न, and the order of the
parts is not guaranteed either. intl already knows this per locale.

### D104 — Push language is a property of the device, not the account — 2026-09-13
**Decision.** `device_tokens.locale`, re-sent on every registration.
**Reason.** A household where one phone is Hindi and another English should get each in its own
language, and a washer handed a company phone should not have somebody else's choice follow them
onto it. Because it is re-sent on every token, changing the language in the app changes the language
of the next notification with nothing else happening.

### D105 — Both languages must use identical placeholders, and a test asserts it — 2026-09-13
**Decision.** A pgTAP test compares the `{{variable}}` sets of `title_en || body_en` against
`title_hi || body_hi` across every template.
**Reason.** The sender substitutes before it knows which language it is sending. The first draft of
the Hindi copy invented its own variables in ten templates — `{{address_label}}` where the English
said `{{distance}}` — which would have shipped Hindi notifications with blanks where the amount
should be. The first version of the test checked only the title and passed while eight bodies were
still wrong; it now checks both.

### D106 — Mapbox, not Google Maps — 2026-09-13
**Decision.** `mapbox_maps_flutter` on the customer's tracking screen, with the public token in the
build config and the map behind a swappable builder.
**Reason.** The owner's call. It also settles D073: a token-less build renders no map at all rather
than a grey rectangle, because `trackingMapBuilderProvider` returns null and the screen keeps its
distance-and-ETA layout — which is what a customer actually asks. The builder seam is what makes the
map's behaviour testable, since a widget test has no GL renderer.

### D107 — Mapbox needs two tokens and only one of them is public — 2026-09-13
**Decision.** `pk.…` ships in the bundle via `--dart-define`. `sk.…` lives in `~/.netrc` and
`~/.gradle/gradle.properties` on the build machine and appears nowhere in this repository.
**Reason.** The public token is scoped and URL-restricted, exactly like the Supabase publishable key
(D019). The download token grants account access and exists only so the native SDK can be fetched at
build time. Confusing the two is the usual way this goes wrong, so the README tabulates them.

### D108 — A stale fix is not drawn on the map — 2026-09-13
**Decision.** The map is omitted when the last position is more than two minutes old; the headline
says "last seen N min ago" instead.
**Reason.** A dot that has not moved in five minutes reads as a washer who has stopped, which is a
support call. The same reasoning as D-none-before-first-fix: an empty map frame looks like a broken
app rather than like a washer who has not set out.

### D109 — Riverpod's manual family API is not autoDispose by default — 2026-09-13
**Decision.** Every family provider in `dcw_data` and the washer's location broadcaster declares
`.autoDispose.family` explicitly.
**Reason.** Two comments in this repository asserted these providers tore down with their last
listener. They did not: `StreamProvider.family` sets `isAutoDispose = false`
(`riverpod-3.4.3/lib/src/providers/stream_provider.dart:96`), the opposite of the code-generated
API's default. The consequences were real and graded — a Realtime channel held open for a finished
job, a re-opened tracking screen served the cached first position instead of the current one, and,
worst, the washer's GPS kept running after they left the job screen, which contradicts the privacy
claim in D074. Found by watching a fix that was already in the database fail to appear on a
simulator.

### D110 — The broadcaster is an explicit subscription, not an `async*` generator — 2026-09-13
**Decision.** `locationBroadcastProvider` owns a `StreamController` and a `StreamSubscription` and
cancels both from `ref.onDispose`, rather than being an `async*` function around `await for`.
**Reason.** An `async*` generator can only observe cancellation at a `yield`. One suspended inside
`await for`, waiting on the next GPS fix, never reaches a `yield` and so never stops — autoDispose
or not. A test now leaves the job screen and asserts the location source has no listener; it failed
before the rewrite.

### D111 — The Mapbox token is handed to the SDK, not merely held — 2026-09-13
**Decision.** `trackingMapBuilderProvider` calls `MapboxOptions.setAccessToken` before returning the
builder, and a test asserts the token crosses the SDK's platform channel.
**Reason.** The token reached `DcwConfig` and stopped there. The map surface mounted, the style
request went out unauthenticated, Mapbox answered 401, and the customer got a black rectangle with a
Mapbox logo on it. Nothing in the widget tree was wrong, so no widget test could have caught it. The
SDK reads the token when it constructs a map and never again, and this provider is the only route to
that construction, so it is the one place early enough to be correct.

### D112 — The map pins are ours, not the style's sprite — 2026-09-13
**Decision.** `MapPin` paints both markers at runtime from Material icons and brand roles, and
passes PNG bytes to `PointAnnotationOptions.image`.
**Reason.** The first version asked the sprite for `car-15` and `marker-15`. Those are v8-era names;
light-v11 carries 119 icons under different ones, and its `marker` is a grey dot rather than a pin.
An icon name a sprite has not got draws nothing and raises nothing, so the map came up correct and
empty — the same silent-failure shape as D111, one layer up. Mapbox revises its styles on its own
schedule; two images we paint cannot disappear underneath us, and they carry the app's own colours
instead of Mapbox's grey.

### D113 — A design-system rule can be waived, but only with an argument — 2026-09-13
**Decision.** `// dcw-lint-ignore: <rule> — <reason>` above the offending line waives that one rule.
The reason is mandatory, the rule must be named, and the waiver must sit in the comment block
directly above.
**Reason.** `dcw_no_raw_text_style` fired on a `TextStyle` that paints an icon-font glyph onto a
canvas — every property there is geometry or the font the `IconData` names, and there is no
typography token to inherit. A rule with no escape hatch does not get obeyed; it gets worked around,
and the workaround is worse than what the rule forbade. Requiring a named rule stops one waiver
quietly covering a second problem that lands on the same line later, and requiring a reason of real
length means a waiver has to be argued rather than pasted.

### D114 — Onboarding is remembered in storage, read before the first frame — 2026-09-13
**Decision.** `HasSeenOnboarding` takes a `SharedPreferences` and reads its flag synchronously in
`build()`; `bootstrap` opens storage before `runApp` and overrides the provider with it.
**Reason.** The flag was in memory only, so the carousel came back on every cold start — hit three
times in a row while demonstrating the app, which is not an onboarding, it is a wall. Loading it
asynchronously would have fixed the persistence and introduced a flicker: the router redirects on
whatever it can read now, so a returning customer would be shown the carousel for a frame and then
bounced off it. Same reasoning as the `resolving` session stage. No storage is a supported state —
the app runs and the carousel repeats, which is annoying rather than broken.

### D115 — The tracking stream polls behind the broadcasts — 2026-09-13
**Decision.** `SupabaseTrackingRepository.watch` re-reads the stored track every thirty seconds
alongside the Realtime subscription. A stored read is emitted only if it is strictly newer than
what has already gone out; a broadcast is never held to that test.
**Reason.** A missed broadcast or a socket that dropped without saying so froze the screen until the
customer left and came back — found while demonstrating, when a row written straight to the database
never appeared. One indexed row every thirty seconds per open tracking screen is a cheap backstop,
and autoDispose (D109) is what bounds it. Broadcasts are exempt from the ordering test on purpose:
they carry the washer's phone clock, and a phone running slow must not be able to silence the live
path.

### D116 — Copy lives in the app, never on a shared model — 2026-09-13
**Decision.** `WasherProfile.blockedHeadline`/`blockedDetail` and `JobStep.label` are gone. The
washer app maps status and step to strings through its own catalogue.
**Reason.** `dcw_data` is shared by both apps and the ops console and cannot reach a Flutter string
catalogue, so a sentence on a model there can only ever be English. Both apps had full Hindi
catalogues for these screens and used none of it — the tracking screen had fourteen English
literals sitting beside their own translated keys. A screen can hold a complete catalogue and ignore
it, and nothing but rendering it in the other language will say so, which is why the localisation
tests now pump the tracking and account screens in Hindi rather than only the two screens that
happened to be checked.

### D117 — A lint finds user-facing copy in shared code — 2026-09-13
**Decision.** `dcw_no_copy_in_shared_code` flags a member in `dcw_core` or `dcw_data` that returns a
`String` built out of literal text. The test is structural, not a word list: a member returning a
key, a wire value, or pure interpolation is left alone, and `toString` is exempt because only a
debugger reads it.
**Reason.** D116 was fixed twice and still missed nine places. Copy on a shared model is invisible
by construction — a `statusLabel` getter looks like part of the model, and nothing goes wrong until
somebody switches the app to Hindi, by which point it is on six screens. A rule that reads the AST
finds all of it in one pass and keeps finding it. Two shapes needed catching specially: a unit set
off from its value by a space (`'$minutes min'` — `min` is `मिनट`), and a sentence smuggled out in
a record, which is how the cancellation copy escaped the first sweep.

### D118 — The cancellation quote returns a code; the app writes the sentence — 2026-09-13
**Decision.** `quote_cancellation` returns `reason_code` alongside its English `reason`;
`CancellationPolicy` returns a `CancellationReason` enum whose wire names match. The customer app
maps the code to its catalogue. `reason` stays for the refunds record and the ops console.
**Reason.** The sentence was computed in two places — Postgres and `dcw_core` — and neither can
reach a string catalogue, so the cancel sheet showed English whatever the app's language. An
unknown code parses to null and gets a vaguer sentence rather than a wrong one; the refund and fee
beside it are the server's own and stay correct either way. One wording was fixed on the way past:
"half the amount is refunded" was hardcoded next to a rate `app_config` can change, so setting
`cancellation_refund_en_route_bps` to 6000 made the sentence a lie. A pgTAP test now asserts no
sentence states a rate.

### D119 — `LedgerEntry.label` deleted rather than translated — 2026-09-13
**Decision.** Removed. The earnings screen reads the ledger only to compute a balance and the cash
held; no line of it is ever rendered.
**Reason.** Nine strings, in two languages, for a getter nothing calls. The spec forbids dead code,
and translating it would have made it look load-bearing. If the ledger is listed later, the labels
belong in the washer's catalogue like every other status.

### D120 — Orders are recorded before they are paid — 2026-09-13
**Decision.** `payment_orders` holds every Razorpay order we create, written by the Edge Function
under service_role and readable only by the booking's owner. `create-payment-order` fails the
request if it cannot write the row.
**Reason.** The link between an order and a booking lived only inside Razorpay's `notes`, which
made the client callback impossible to build: a checkout signature attests that Razorpay produced
an order and a payment together, and says nothing about whose booking they were for. Without a row
of our own, "this payment is for that booking" is the client's word. It also closes a reconciliation
gap — an order created and abandoned used to leave no trace at all, so `app.abandoned_payment_orders`
is the sibling of the stuck-booking sweep from the other side. Failing the request when the row
cannot be written is deliberate: the order exists at Razorpay whatever we do next, and sending a
customer to a checkout we cannot confirm leaves them watching a spinner until the webhook lands.

### D121 — The client may report a payment; the webhook still decides — 2026-09-13
**Decision.** `confirm-payment` takes the checkout callback, proves three things, and records the
payment through the same `app.record_payment` the webhook uses.
**Reason.** The webhook is authoritative and slow — seconds usually, minutes sometimes — and a
customer who has just paid should not watch a spinner for either. `record_payment` was already
idempotent on the provider's payment id and already refused to move a booking backwards; its own
comment anticipated "the client callback racing the webhook". So this endpoint changes nothing the
webhook would not have changed anyway, and whichever arrives second is a no-op. What it proves,
in order: the caller owns the booking (RLS, on their own token), the order belongs to that booking
(`payment_orders`, also RLS), and Razorpay produced the pair (HMAC against the API key secret).
The amount comes from the order row — a caller who could name their own would pay one rupee for a
full detail.

### D122 — A build with no checkout is a cash-only build — 2026-09-13
**Decision.** `checkoutLauncherProvider` returns null by default. With no launcher the funnel offers
cash only and books for cash whatever the draft says; a booking that already needs an online
payment explains itself instead of showing a button that cannot work.
**Reason.** Same seam as the map in D106, and the same reasoning: a missing integration should shape
the product honestly rather than break it. The failure it prevents is specific — before this, the
funnel offered "Pay online", created the booking in `pending_payment`, and left the customer with a
wash booked and no way to finish paying for it. Hiding the toggle alone would not have been enough,
because the draft defaults to online; the effective mode is computed where the booking is created.
The concrete launcher is a single override, and is the one part of this flow that cannot be
verified without the provider's test keys.

### D123 — Reconciliation reads the order id from `payment_orders` — 2026-09-13
**Decision.** `app.stale_pending_payments` prefers a `payments` row's order id and falls back to the
most recent `payment_orders` row. `app.abandoned_payment_orders`, added one migration earlier, is
dropped.
**Reason.** The sweep took the order id from `payments` alone, and a booking stuck awaiting payment
is precisely one with no payments row — so the column was null for every booking the function
exists to find, and `enqueue_payment_reconciliation` queued a provider check with nothing to check.
`payment_orders` (D120) has the id from the moment the checkout starts, which is exactly the window
this covers. The separate abandoned-orders report went with it: reconciliation answers that question
now, and an admin-only function nobody calls is dead code with a grant on it.

### D124 — An address or a car can be removed, unless something needs it — 2026-09-13
**Decision.** Both lists get a remove action behind a confirmation sheet. The server refuses the
removal with `55006` while a non-terminal booking references the row; the app maps that to
`ConflictFailure.inUse` and says what to do about it.
**Reason.** `softDelete` was implemented on both repositories and called by nothing, so the lists
could be added to and never pruned — they filled with sold cars and old flats that the booking
funnel then made you scroll past. The guard is a trigger rather than a function the client calls,
because `authenticated` holds UPDATE on both tables and would otherwise go straight around it. It
allows terminal bookings: removal is soft, the row survives, and a customer who has moved should not
have to keep last year's flat on their list forever. Not a swipe-to-delete — a swipe that deletes is
a swipe somebody makes by accident while scrolling.

### D125 — A notification that arrives in the foreground re-reads its booking — 2026-09-13
**Decision.** `PushRegistrar` subscribes to `onMessage` and invalidates the booking-keyed providers
for whatever `booking_id` the message carries. A message without one is ignored.
**Reason.** `onMessage` was on the interface, implemented by the fake, and subscribed by nothing —
only `onMessageOpened` was wired, which handles a *tapped* notification. iOS does not display a
notification that arrives while the app is in front of the user at all, so a customer watching their
own booking saw nothing happen when their washer set out. The tracking screen has its own live feed
and does not need this; the lists and the detail screens have none, and this is the only thing that
moves them. Ignoring a message with no booking id matters: a marketing push must not set every list
in the app re-fetching.

### D126 — Three tabs, and everything else pushed over them — 2026-09-14
**Decision.** The customer app is a `StatefulShellRoute.indexedStack` with Home, Bookings and
Account. Cars, addresses, language, notifications, help and the booking funnel are root-level routes
that cover the bar. `DcwNavBar` is the design system's own rather than Material's `NavigationBar`.
**Reason.** Home was a column of nine buttons whose own comment said "M1 scope". A bottom bar is a
promise that an app has a small number of top-level things in it, and this one genuinely does: book
a wash, see your washes, change your details. The rest are errands somebody does a handful of times
a year and they belong one tap down. The funnel is pushed over the bar deliberately — a funnel with
a tab bar under it invites somebody to wander off halfway through and lose the draft. Material's bar
was not used because it brings its own colours, indicator and 80dp height, none of which come from
these tokens and none of which the raw-colour lint can see inside.

### D127 — Home leads with the next wash, on a map when there is one — 2026-09-14
**Decision.** Home shows the soonest booking that has not happened yet, with the washer's live
position underneath it when a washer is assigned and the fix is fresh.
**Reason.** One question — when is my car being washed — and one action when the answer is "it is
not". The map reuses the tracking screen's builder and its two-minute staleness rule, so a dot that
has not moved is not shown here either. Watching a position from Home means holding a Realtime
channel open, which is bounded by the same autoDispose as the tracking screen (D109) and only ever
for one booking. The greeting also stopped being an inline English literal sitting beside the
`homeGreeting` key that had been translated for weeks.

### D128 — The address is a pin on a map, not a pincode centroid — 2026-09-14
**Decision.** `locationPickerProvider` opens a full-screen Mapbox picker: the map moves under a
fixed pin, serviceability is checked wherever the pin settles, and the point it returns is what gets
saved. With a map available, setting the pin is required. The pincode table survives only as the
fallback for a build with no token.
**Reason.** The old code named its own placeholder — "a stand-in until map selection lands" — and
mapped nine Mumbai pincodes onto three coordinates. Every address in a pincode got the same point,
which decides the zone adequately and tells a washer nothing about which gate to stand at. It also
meant the tracking screen's distance and ETA were measured to a fiction. The pin is fixed and the
map moves because dragging a pin puts your thumb over the thing you are aiming at. A point outside
every zone is still accepted — somebody may be saving the office they move into next month, and the
funnel is where serviceability actually bites.

### D129 — `LocationSource` is shared, and answers "where am I" as well — 2026-09-14
**Decision.** Moved from the washer app to `dcw_data`, with a `current()` that returns one fix and
never prompts. `geolocator` moved with it; `FakeLocationSource` moved into the shared fakes.
**Reason.** Its own doc said the permission dance should live in one place rather than be repeated
at every call site, and a second call site arrived: the customer's map picker opens on where you are
standing. `current()` swallows everything, permission check included — `checkPermission` throws on a
platform where the plugin is not registered, and a caller asking roughly where somebody is should
never have to handle that. Asking for permission stays the caller's decision, because the washer
asks when a job is in hand and the customer asks when they tap "go to my location", and neither
moment belongs to this class.

### D130 — The washer app gets the same three-tab shell — 2026-09-14
**Decision.** Jobs, Earnings and Account, sharing `DcwNavBar` with the customer app. A job is a
child of the Jobs branch. The status gate stays outside the shell.
**Reason.** Earnings, language and sign-out were three icons in the jobs screen's app bar, which put
"sign out" one mis-tap from the button a washer presses all day. The job lives inside its tab rather
than over the bar because a washer mid-job who checks their earnings and comes back should find the
job where they left it, photographs and all. The gate stays outside because a bottom bar there would
offer three tabs the washer is not allowed into. The verification checklist appears on both the gate
and Account: a washer whose account is paused mid-shift finds out from the job list going quiet, and
Account is where they look first.

### D131 — The washer gets directions, not a map — 2026-09-14
**Decision.** A "Directions" button on the job screen hands the door's coordinates to the phone's
own maps app: Apple Maps on iOS, a `geo:` URL on Android. Shown only while there is still travelling
to do. `mapsLauncherProvider` is the seam so tests open nothing.
**Reason.** A washer crossing Mumbai needs turn-by-turn, which we are not building. A map drawn in
the job card would be a picture of the thing they actually need, on a phone that is mounted on a
handlebar. Two URLs rather than one web link for the same reason: a `https://` maps link opens a
browser. `geo:` is claimed by whichever maps app the washer already uses, which is the one they
know. The launcher returns false silently on a phone with nothing registered for the URL, so that
case is said out loud rather than looking like a dead button.

### D132 — The ops console gets a test suite — 2026-09-14
**Decision.** Vitest in `web/ops`, node environment, run by `verify.sh` and CI. Covers the session
and token minting, the middleware guard and its matcher, money and IST formatting, and the request
clock.
**Reason.** It was the only surface here with no tests at all — 414 pgTAP assertions, 31 Deno, some
three hundred Flutter, and zero for the screens that cancel bookings, issue refunds and change
config. The RPC wrappers are deliberately left alone: they are one line each and the rules they
call live in Postgres, where `18_ops_actions_test.sql` already exercises them. What was untested and
worth testing is everything around them — that dev sign-in cannot appear outside the dev flavour,
that an expired cookie is no session, that the middleware admits every page and skips every static
asset, and that "today" means the operator's today, which for five and a half hours each evening is
not UTC's.

A node environment rather than a browser one: everything here is server-side or renders to a string.
`server-only` is aliased to an empty module for the runner — the guard it provides is a build-time
check that `next build` still performs in CI.

### D133 — Seeded cars are the class they actually are — 2026-09-14
**Decision.** The vehicle class is picked from the same index as the model, and the service for each
booking is chosen by `md5(service_id || i)` rather than by concatenating them.
**Reason.** Both were meant to vary and neither did. The class used a modulo of its own, so a Maruti
Swift came out as an SUV and a Toyota Innova as a sedan — and `service_prices` is keyed on class, so
every price on screen was for a car that was not there and nobody could eyeball whether the pricing
worked. The service pick looked like it rotated and could not: every service id shares the prefix
`30000000-0000-4000-8000-00000000000`, so the sort was decided by the id and the index only broke
ties. All 120 bookings were Express Wash, leaving five services and every price above ₹399
unexercised. Bikes stay out of the seed deliberately: only two seeded washers handle them, and a
fleet of unassignable bike bookings would read as a dispatch bug.

### D134 — The catalogue owns the symbol, not just the sentence — 2026-09-14
**Decision.** `BasisPoints.asPercent`/`asMultiplier` in `dcw_core` render a rate as `"18"` and a
multiplier as `"1.5"`, and the ARB entries `gstAt` and the new `surgeAtPeak` carry the `%`, the `x`
and the word `peak`. `Quote.gstLabel`/`surgeLabel`, which returned `"18%"` and `"1.5x"`, are gone.
The tests assert the finished string rather than the two halves.
**Reason.** D116 and D117 moved sentences out of shared models and stopped there, so a symbol looked
like formatting rather than copy and stayed. The result was on the last screen before payment: the
template says `GST @{rate}%` and the model handed it `18%`, so the customer read **GST @18%%**. The
booking detail screen passed a bare rate and rendered correctly, which is the tell — one catalogue
key rendering two ways means the key does not own its own punctuation. `dcw_no_copy_in_shared_code`
does not catch this and should not be stretched to: `'$x%'` is indistinguishable from legitimate
interpolation at the AST level. The guard is the test asserting the composed output, because each
half was individually defensible.

The formatting sits in `dcw_core` beside `scaleBps` and `surgeUplift` rather than on the models
because `Quote` and `Booking` hold the same two `_bps` fields and render the same two lines, and
putting a getter on each would have duplicated the arithmetic and the mistake. Confirming a booking
on device is what showed why: the review step said `1.5x peak` and the detail screen for the very
same booking said `1.5x`, because each had built its own caption. The surge caption is also where
`peak` had been an English word compiled into a screen, unreachable from the Hindi catalogue.

### D135 — A lint finds untranslated copy in screens, not just in packages — 2026-09-14
**Decision.** `dcw_no_copy_in_screens` scans `apps/*/lib/` and `packages/dcw_ui/lib/` for string
literals that read as copy. The generated catalogues, the entry points and `bootstrap.dart` are
exempt; everything else argues its case through a `dcw-lint-ignore` reason. It found 74 on its first
run, and all 74 were fixed in the same commit.
**Reason.** D117 guarded the shared packages on the reasoning that they cannot reach a Flutter
catalogue. That left the apps, where the catalogue *is* reachable — and reaching it is optional,
which turns out to be the harder problem. Both apps carried complete Hindi translations their own
screens walked straight past:

- all five booking step titles, sitting in `app_hi.arb` while `BookingStepX.title` returned English,
  so every header in the funnel asked its question in English;
- all six photo angles and all three photo sentences in the washer app, translated and unused;
- `dcw_ui`'s own catalogue, almost entirely unused — including a slot chip whose hardcoded hints
  *disagreed* with its keys, so a sighted user read "Gone" and a screen-reader user "This time has
  passed", and a hand-rolled "2 left" beside a `slotPlacesLeft` plural that already handled it;
- a `DcwVehicleCard` Semantics label that interpolated `$vehicleClass` and then read the characters
  ".label(context)" aloud;
- `bookings_screen` building a clock out of `hour % 12` and a literal "AM", three lines below a
  Semantics label that already asked the catalogue for the same card's service name, and with
  `DcwTimeFormatting` — written for exactly this, and documented with exactly this argument —
  sitting unused one package away;
- `service_step` showing the customer `vehicleClass.wireName`, so the sentence read "we do not
  currently wash a suv".

Screen-reader copy is over-represented in that list, which is the point: nobody looking at the
screen sees it, so it stays English longest.

The rule examines every literal and exempts the contexts that legitimately hold English, rather than
looking for a particular shape the way the shared check does — in a package copy hides in a `String`
getter, in a screen it is any literal at all. Two things needed care. `parseFile` gives an
unresolved AST, so `Key('x')` and `DateFormat('EEE d MMM')` arrive as method invocations rather than
constructors and the exemption has to cover both. And the waiver has to sit on the line directly
above the literal, not above the widget that holds it — three of the first waivers written here
silently did nothing until that was noticed.

### D136 — The catalogue is translated too, and falls back to English — 2026-09-14
**Decision.** `services`, `addons`, `service_categories` and `zones` carry a nullable `name_hi` (and
`description_hi` where there is a description). `public.quote_booking` attaches `service_name_hi`,
`zone_name_hi` and a `label_hi` per add-on line. `CatalogueLanguage` in `dcw_data` picks between
them once, in the repository, so `Quote` and `ServiceOffering` stay single-valued and no screen
knows there was a choice.
**Reason.** D135 left the app in a state where every word the *app* owned was Hindi and every word
the *database* owned was English: the Hindi funnel asked "किस तरह का वॉश?" and then offered "Foam
Wash · Snow foam, hand wash, tyre dressing and dry." This is the same shape as `notification_templates`,
which has carried `title_hi`/`body_hi` since the start — so the pattern was already decided here,
and the catalogue simply never got it.

Nullable rather than not-null: a service added next week has no translation, and what a Hindi phone
must show then is the English name — visible and obviously untranslated — rather than a blank row,
which reads as a loading bug. Every read falls back, and the pgTAP and Dart suites both test the
untranslated case rather than only the happy one.

Only `public.quote_booking` changed, not `app.quote_booking`. That one is the pricing implementation
and `create_booking` calls it inside the insert transaction (D027); what somebody is charged cannot
depend on what language they read, and putting a display concern inside the function that must not
drift would be the wrong kind of coupling. The wrapper exists precisely because it is the client
boundary, so the names are attached there — and a test asserts the two totals are identical whether
the name is translated or not.

The resolved language, not the stored preference: `localeProvider` holds null for "match my phone",
which is a preference rather than a language, and a repository given null would quietly serve
English to a Hindi phone. Each app resolves it the way `MaterialApp` resolves `supportedLocales` —
an explicit choice, else the phone, else English — and overrides `contentLanguageProvider` with the
answer. Service *descriptions* are translated along with names, because a name a customer half
recognises above a sentence they cannot read is worse than either.

### D137 — A partition is a table, and gets RLS when it is created — 2026-09-15
**Decision.** `app.ensure_location_partition` enables and forces RLS on each partition it creates,
and a migration repairs the ones already made. `01_security_invariants_test` now creates a partition
90 days out and asserts both flags, rather than reading today's.
**Reason.** `20260912120019_rls_policies.sql` turns RLS on by looping over `pg_tables` — once, at
migration time. `dcw-roll-location-partitions` then creates a new table every night at midnight IST,
long after that loop has finished, so every partition after the bootstrap window came up with
`relrowsecurity = false` on a table of live GPS traces.

Nothing was actually readable: reaching a partition directly needs a grant the partition also never
got, and a query through the parent is filtered by the parent's policies. So the hole was held shut
by a second accident rather than by a decision. Grants are still deliberately not copied onto
partitions — the parent is the interface, and direct access to a partition should stay denied.

The test is the part worth keeping. Reading today's partitions passes on the day you deploy and
every day until the calendar leaves the seeded window, which is exactly how this survived: it was
found by running the suite on 15 September against a database seeded on the 12th, and the only
partition that had ever been wrong was tomorrow's. Creating one and asserting on that is the same
check without the dependence on what day it is.

### D138 — An ops action that did nothing says so — 2026-09-15
**Decision.** `ActionResult`'s success shape gains an optional `note`, rendered in amber instead of
a green "Done". `ops_dispatch_booking` is the one RPC whose return carries an outcome rather than an
echo of its input, and `describeDispatch` turns `{offer_id: null}` into a sentence.
**Reason.** Pressing "Offer now" on the dispatch screen said **Done** whether or not anybody had been
offered the job. `app.offer_next` returns null when the chain has nobody left to ask — audited as
`dispatch.exhausted`, no error raised — and the console's `call()` discarded the return value and
reported success on the strength of `error` being null. The operator clears the row off their screen
and nobody is coming. `app.offer_next`'s own comment says exactly this: "Silently failing here would
be worse: a customer has paid and nobody is coming." The backend had been careful; the console threw
the care away one layer up.

Three states rather than two, because neither existing one is true here: nothing went wrong, so red
is wrong, and the operator's intent was not achieved, so green is wrong. `describeDispatch` reports
rather than assumes when handed a shape it does not recognise — a server action's return crosses a
serialisation boundary, and treating an unreadable answer as success is the exact failure this
replaces.

`Failure` also now falls back when handed an empty message. Found the same way: a red box appeared on
the dashboard with no text in it, on the first request after `db reset` restarted the containers. It
did not reproduce and the cause is unconfirmed, but an error an operator cannot read is one they
cannot report either.

### D139 — The customer can actually see their verification code — 2026-09-15
**Decision.** `public.booking_verification_code` wraps `app.rotate_and_get_booking_code`, the
customer app shows the code on the tracking screen at `washer_arrived` and `in_progress`, and
`trackInProgressBody` now says to share the finish code instead of promising we will get in touch.
**Reason.** The washer cannot start or finish a job without hearing six digits from the customer.
`app.rotate_and_get_booking_code` had existed since 20260912120021, commented "The customer reads
their own code", granted to `authenticated`, and covered by `14_job_flow_test` — with no caller
outside that file. PostgREST only exposes `public` and nobody had written the wrapper, so there was
no way to reach it from either app. Meanwhile the customer app said "Share your start code to begin"
and the washer app said "the customer's app has a 6-digit code". Neither app had ever shown one. The
job could not be started.

Found by walking the app rather than by reading it: every test passed, both apps' copy was correct,
and the SQL was correct. Only tapping through to a washer standing at the door made it obvious that
the screen telling you to share a code does not contain one.

Fetched only at those two statuses and held rather than refetched. Every call mints a new code and
rewrites the hash — deliberately, so a code misheard across a driveway can be asked for again — which
means a screen that refetched on rebuild would change the number under someone mid-sentence and
invalidate the one the washer was just told. "Show another code" is that rotation made explicit.

The digits are large, monospaced and widely spaced, and the Semantics label spells them out
character by character: a screen reader saying "four hundred and eighty-two thousand" is not
something anybody can repeat aloud.

Which statuses show a code is now `verificationCodePhaseFor`, and `WasherJob.step`'s switch is now
also the free function `jobStepFor`, so a test can hold the two against each other. They live in
places that cannot see one another — one in the customer app, one in `dcw_data` — and they have to
agree exactly: a booking where the washer's screen asks for a code the customer's screen is not
showing is a job that stops with two people standing beside a car. Verified the test fails when
either arm is dropped.

### D140 — The washer's job list returns a point the app can read — 2026-09-15
**Decision.** `washer_job_v.location` is `st_asgeojson(a.location::geometry)::jsonb`, like every other
point this API returns. `03_rls_isolation_test` now asserts the column's shape as well as its
redaction.
**Reason.** The column was the raw `geography`, which PostgREST serialises as WKB hex —
`0101000020E6100000DBF9…`. `LatLng.fromGeoJson` expects an object, so `WasherJob.fromJson` threw on
every row where the address had been revealed, which is every job a washer is actually on. A
cancelled booking has a null location and parsed fine, so the list came back holding only the jobs
nobody could do, and the screen sat on its loading skeleton. A washer could not open a job, start
one, or finish one. The washer app did not work.

`20260912120023_geojson_views.sql` states the reason two migrations later — "PostgREST returns a
PostGIS geography column as WKB hex, which a Flutter client would have to decode by hand" — and its
own comment begins "unlike washer_job_v". The view was in mind at the time and did not get the
treatment.

Nothing caught it because `FakeWasherJobRepository` builds `WasherJob` objects directly: no test had
ever fed the model a row shaped the way the server shapes one, in either app. That is the real gap,
and it is wider than this bug — a fake that constructs domain objects can only ever test the code
above it. The assertion added here is in pgTAP rather than Dart, because the contract that broke is
the view's output shape and that is where it should be pinned; it fails against the old view.

Found by signing into the washer app and watching a skeleton never resolve, then reading Kong's log:
the request was returning 200 with 4791 bytes every six seconds. The data was arriving the whole
time.

### D141 — The app icon is painted from the palette, not pasted in — 2026-09-25
**Decision.** `DcwMark` in `dcw_ui` draws the icon with `dart:ui`; `tools/generate-icons.sh` writes
all 46 files both apps ship — iOS asset catalogue, Android legacy and adaptive layers, launch
images, SVG — and a test that runs on every verify fails if a committed icon stops matching what the
mark paints.
**Reason.** Both apps were still shipping the identical stock Flutter icon, so the two would have
been indistinguishable on a phone that has both, which is every phone in the office and every
TestFlight build. Drawing rather than importing a bitmap means the icon cannot drift from
`DcwPalette`: a palette change that leaves the home screen on the old brand is exactly the class of
"designed but never wired" this repo keeps finding, and there is no way to notice it by looking at
an app that is already installed.

The mark is a droplet with one glint. One silhouette and one cut, because the size it has to survive
is 40 logical pixels, where a third element turns to mush. No car in it: at 40px a car is a smudge,
and the name is sitting underneath the icon anyway. The first glint was a fat crescent that read as
a bite taken out of the droplet — a highlight has to be thin enough that the eye reads light rather
than a hole.

Customer is cyan on navy, washer is the inversion. Same mark, so they are obviously one product;
opposite colours, so nobody taps the wrong one.

The generator is a test because rasterising a path needs a Flutter engine for `dart:ui` and
`flutter test` is the only host that supplies one without booting a device. It is gated on
`DCW_WRITE_ICONS` so `verify.sh` does not rewrite binaries on every run; the comparison next to it
is not gated.

### D142 — A TestFlight build is staging against a hosted backend — 2026-09-25
**Decision.** `tools/testflight.sh <app>` builds `main_staging.dart` with the defines in
`.env.staging`, stamps the build number from `git rev-list --count HEAD`, and uploads with an App
Store Connect API key. It refuses to run if `DCW_SUPABASE_URL` contains `localhost` or `127.0.0.1`.
**Reason.** The failure this exists to prevent is a build that installs, opens, and does nothing: the
dev flavour points at a Supabase on the developer's own Mac, which no phone can reach. That produces
an app that looks broken rather than misconfigured, and the person who finds out is a tester. A
build refused on the ground beats a TestFlight build nobody can use.

Build number from commit count rather than a counter in a file: App Store Connect rejects a build
number it has seen before, a file in the repo is a merge conflict waiting to happen, and a commit
count ties a TestFlight build back to a commit for free.

An API key rather than an Apple ID and password, because a key is scoped, revocable, and does not
stop to ask for a two-factor code halfway through a script. `signingStyle` stays automatic so the
App Store provisioning profile is fetched at export time — a checked-in profile expires in a year
and is a credential; a team id is neither.

The iOS deployment target moved 14.0 → 15.0 in the same change. It had to: Xcode 26 refuses to build
for a device below 15.0, so every release build failed. Debug simulator builds never touched that
path, which is why it had gone unnoticed.

### D143 — Postgres moves to Cloud SQL in the DCWash project; Firebase does the rest — 2026-09-25
**Decision.** The database stays Postgres and moves from Supabase to Cloud SQL for PostgreSQL 17,
inside the Google Cloud project behind the DCWash Firebase project. PostgREST runs on Cloud Run in
front of it. Firebase takes login (real SMS OTP), push (already), file storage and the live washer
location. This supersedes D002's *host*, not its reasoning — the four things D002 says Firestore
cannot do are still why the data is in Postgres — and supersedes D003, since Postgres now sees
Firebase tokens through PostgREST instead of through Supabase's Third-Party Auth.
**Reason.** The owner asked for Firebase and not Supabase, and chose this over a Firestore rewrite
when shown the cost of each: one Google account and one bill, on the ₹28,000 of Blaze trial credit
already provisioned, while keeping 54 schema files, 100 server functions and 436 tests.

`infra/` is a local backend with the production shape — plain Postgres 17 with PostGIS, pg_cron and
pgTAP, PostgREST beside it, no Supabase — and `tools/db.sh` drives it. What it established:

- **All 54 migrations and all six seeds apply unedited.** The one adaptation is a single deleted
  line, `create extension if not exists pg_net`, because Cloud SQL does not ship pg_net. Its only
  use is a once-a-minute knock on the push sender, which Cloud Scheduler does on Google, and the
  function that makes it already returns early when no sender URL is configured.
- **Everything else Supabase provided is small and now explicit** in `infra/postgres/bootstrap.sql`:
  the anon / authenticated / service_role / authenticator roles, the `extensions` schema and its
  place on the search path, `auth.jwt()`, and two stub `storage` tables so 20260912120032 has
  somewhere to land. The migrations assumed nothing else — no hard-coded `postgres` role, no event
  triggers, no reliance on Supabase's default grants.
- **All 436 tests pass**, run as a deliberately non-superuser owner so the rig cannot pass a test
  Cloud SQL would fail, and the 50-way double-booking race still lets exactly one through.

And one thing to settle before production. The 63 SECURITY DEFINER functions only work if their owner
bypasses row-level security: `app.is_admin()` reads `profiles`, whose own policy calls
`app.is_admin()`, and without a bypass that recurses until the stack runs out — migration 028 is
where it first shows. On Supabase the owner has BYPASSRLS. Google's documentation does not say
whether Cloud SQL's `postgres` can have it. The rig proves the alternative: an owner without
BYPASSRLS, on tables that do not FORCE row-level security, bypasses by ownership instead, and
434 of 436 tests pass — the two that fail assert the FORCE flag itself, not any behaviour. Which
one production uses is decided by testing BYPASSRLS on the real instance, not by guessing.

The apps did not have to change. `supabase_flutter` is a dependency of exactly one package, already
sends the Firebase ID token on every request through its `accessToken` hook, and addresses PostgREST
at `{url}/rest/v1`. A four-line Caddy gateway (`infra/gateway/Caddyfile`) serves PostgREST at that
prefix, and the unmodified customer app — pointed at it — signed in, priced a Foam Wash at the same
₹1,236 to the paisa, and created booking DCW-QSXGCT in the new database with nothing written to the
old one. The ninety `.from()`/`.rpc()` call sites stay as they are; only the six realtime and one
storage call site move, to Firestore and Cloud Storage.

Worth recording while it is in view: `01_security_invariants_test` describes FORCE as meaning "the
owner is not exempt". On Supabase that has never been true — BYPASSRLS overrides FORCE, and the
design requires the owner to be exempt. The flag is set; the property its test names does not hold.

### D144 — The API is PostgREST behind a gateway that verifies Firebase sign-ins — 2026-09-25
**Decision.** `infra/api` is what the apps call: one Cloud Run container, `dcw-api` in Mumbai,
holding PostgREST and a small Deno gateway in front of it. The gateway verifies every Firebase ID
token itself — signature against Google's published keys, issuer and audience against DCWash,
expiry — and hands PostgREST a token of its own: the same claims plus `role: authenticated`, signed
with a secret generated when the container starts and known to nothing outside it. PostgREST
listens on loopback only. Staging and prod builds sign in with Firebase phone OTP
(`FirebaseAuthService`); dev still signs in as a seeded profile against the local stack.
`tools/deploy-api.sh` builds and deploys it.
**Reason.** PostgREST cannot take a Firebase token as it comes. The token has no `role` claim,
which PostgREST needs to choose a database role; Google rotates its signing keys, which PostgREST
would learn about only on restart; and PostgREST never checks who issued a token — which matters
here, because Google signs every Firebase project's tokens with the same keys, so without an
audience and issuer check the users of any Firebase app could sign in to this one. A custom claim
set by an Identity Platform blocking function would have fixed the first of those and none of the
others, and moved the project onto Identity Platform's billing. This is D003's fallback — verify
the Firebase token, mint one Postgres trusts — done per request instead of at an exchange
endpoint, so the apps' ninety call sites and their token hook are untouched. Its 33 tests include a
genuine token from another Firebase project, a key Google never published, `alg: none`, the HS256
algorithm-confusion attack, an anonymous Firebase user, and a Firebase custom claim trying to make
someone `service_role`.

Two answers from the real instance close D143. Cloud SQL lets `postgres` hold BYPASSRLS, so
production keeps exactly the security model the tests were written against; the no-FORCE fallback
was never needed. And Cloud SQL ships pgTAP, so `DCW_DB_TARGET=cloudsql ./tools/db.sh test` runs
the whole suite against the database production uses.

The Firebase iOS API key reaches the build through `.env.staging` like every other public key the
apps carry (D019), rather than being committed, where a secret scanner would flag it. Until APNs is
configured — which needs the paid Apple account — Firebase proves a sign-in request comes from the
real app with a reCAPTCHA page, which hands back through the URL scheme now in each Info.plist.

### D145 — Sign-up reads the phone number from the token — 2026-09-25
**Decision.** `public.create_my_profile(full_name, role, email)` creates the caller's profile,
taking `firebase_uid` from the token's `sub` and `phone` from its verified `phone_number`. It
accepts `customer` or `washer`, never `admin`, and hands back the existing profile when there
already is one. Both apps call it instead of inserting into `profiles`.
**Reason.** The insert both apps made was never permitted: `authenticated` holds no INSERT on
`profiles` and no policy would admit one. Nobody saw it because every run signed in as a seeded
profile, so a first sign-in was never exercised; the first real phone number would have been told
"could not save" on the first screen after its OTP. Granting the insert would have been worse than
the bug — the client would then name its own phone number and its own role, and `role` is the one
column the schema says no client may write. A washer who signs up this way gets a profile and
nothing else: the `washer_profiles` row that lets them work is still made by ops, which is the state
the washer app has always described as "speak to your area manager".

### D146 — service_role on Cloud SQL is what Supabase made it — 2026-09-25
**Decision.** The bootstrap gives service_role BYPASSRLS and, through default privileges set before
the first migration, every privilege on what the owner creates in `public`. It also sets
Supabase's statement timeouts: 3 s for anon, 8 s for authenticated. `25_service_role_test` pins
both the grants and the append-only revokes that land on top of them.
**Reason.** The migrations were written on top of Supabase's defaults without ever stating them:
20260912120020 says "RLS does not apply to service_role at all", and revokes UPDATE and DELETE on
the append-only tables from service_role one by one, which only means something if it held them.
The rig ran without those defaults and every test still passed, because no test acted as
service_role; what that hid was a backend whose webhooks and push sender could read and write
nothing. The DCWash instance had already been migrated when this was found, and default privileges
reach only objects created after them, so its grants were brought level additively: service_role
was granted exactly what it holds on a rig rebuilt from scratch, then every privilege of every API
role was diffed between the two — identical, bar two schema USAGE grants the instance holds
explicitly and the rig holds through PUBLIC. Dropping and rebuilding the schema would have been
simpler; on a shared instance, grants that can be diffed were the change that could be checked.

Found in passing: `record_payment` lives in `app`, which PostgREST does not expose, and the webhook
and `confirm-payment` both call it with `.schema('app').rpc(...)`. Neither can ever have recorded a
payment, on Supabase or here. It is fixed where those functions move off Supabase.

### D147 — Slots open themselves, two weeks ahead — 2026-09-25
**Decision.** `app.ensure_slots()` opens the missing one-hour windows for the next
`slot_days_ahead` days (14) in every serviceable zone, from `slot_first_hour` to
`slot_last_hour` (08:00–15:00 starts) at `slot_capacity` (4) each — all four in `app_config`, so
ops can change them from the console. `dcw-ensure-slots` runs it nightly at 00:05 IST, the
migration runs it once, and `01_catalog` runs it after creating the zones.
**Reason.** A booking is made against a row in `slots`, and the only thing that had ever created
one was `02_users`, the seed that also invents twenty customers. The hosted database takes the
reference seeds and not the fake people, so it had zones, a catalogue, and nothing anyone could
book; and since nothing made more as days passed, even a seeded database ran dry a week after it
was seeded. The function only ever adds — an existing window, booked or resized by hand, is left
exactly as it is — and it works in IST dates, because at 02:00 in Mumbai it is still yesterday in
UTC.

Found beside it: nothing in the product creates a `washer_profiles` row. A washer can sign up
(D145), and `ops_set_washer_status` can change a status, but only for a row that already exists,
and neither the console nor any function makes one. Until onboarding gets its own path, a washer
is made able to work by hand, as the database owner.

### D148 — An address or a car belongs to whoever adds it — 2026-09-25
**Decision.** `addresses.user_id` and `vehicles.user_id` default to `app.current_user_id()`.
**Reason.** Both apps add them with a plain insert that names no owner, the column was NOT NULL
with no default, and so the ownership policy compared NULL to the caller and refused the row with
a 403. Nobody had ever added a car or an address: every run signed in as a seeded customer who
already had both, and every test inserted them as the owner with the id spelled out. It is D145's
bug again — a path only a brand-new person takes, never exercised — and it was found the same way,
by the first real phone number. `27_owner_defaults_test` inserts exactly the columns the
repositories send, as the signed-in customer, which is the test that would have caught it.

### D149 — Job photographs go through the API into Cloud Storage — 2026-09-25
**Decision.** The gateway answers `POST /storage/v1/object/job-photos/<path>`, the request the
washer app's storage client has always made, and stores the file in the Firebase Storage bucket
under its own service account, which may create objects there and do nothing else. Before any
bytes move it calls `authorize_photo_upload(path)` as the washer: a SECURITY INVOKER insert into
`storage.objects`, so 20260912120032's policy decides exactly as it did on Supabase — the
assigned washer, into their own booking's folder, only while the job is under way. Objects are
created with `ifGenerationMatch=0`, so evidence is never replaced.
**Reason.** A washer cannot start a job without four "before" photographs, and those uploaded to
Supabase Storage, which the hosted API does not serve — so on the new host no job could start.
Serving the same request kept the app unchanged, as `/rest/v1` did for PostgREST. Uploading
straight from the app with Firebase's SDK would have needed Storage rules that can see which
washer is assigned to which booking, and they cannot: that answer lives in Postgres. Asking
Postgres as the washer keeps the rule in one place, and `29_photo_upload_approval_test` exercises
it — the first test to, since on Supabase the upload itself did. Dart's multipart request names
its file part `""`, which Deno's form parser drops without a word, so the gateway reads the one
file part itself.

### D150 — The service area is Greater Mumbai, priced from a base in Malad — 2026-09-25
**Decision.** `07_mumbai_service_area` makes all of Greater Mumbai serviceable as three nested
zones around a base in Malad West: **Malad & nearby** (within 5 km — Goregaon to Borivali,
₹0 travel), **Mumbai suburbs** (within 15 km — Andheri, Powai, Bandra, Mulund, Dahisar, ₹49) and
**Mumbai** (the rest of the city — Dadar, Chembur, Colaba, ₹99), all at 1.0x surge. The three
development rectangles from `01_catalog` are retired, not deleted, and every washer who worked one
works all three tiers. Thane, Navi Mumbai and Mira-Bhayandar stay outside.
**Reason.** The owner asked for the whole city with Malad as the base. The schema has no notion
of a base, but it does price an address by the smallest serviceable zone containing it, so
distance from the base becomes nested rings with a fee each — no schema change, and the ops
console can move a ring or a fee later. The rectangles were development fixtures: they left Malad
itself unserved, and South Bombay's 1.5x surge was never a pricing decision. The city outline is
hand-drawn — generous at the coast, careful on the land borders — and covers 596 km² against
Greater Mumbai's roughly 603; it can be sharpened when a real boundary matters.

### D151 — Push is sent by the API, knocked by Cloud Scheduler — 2026-09-26
**Decision.** The `send-push` Edge Function is ported into the API gateway as `POST /internal/push`.
Cloud Scheduler's `dcw-push` job calls it every minute with a secret from Secret Manager; it reads
the queued `notifications` through PostgREST as service_role, renders each in the device's
language, sends through FCM's v1 API, settles each row and retires dead tokens — the same rules the
function had, and the same tests, moved with it. It authenticates to FCM with the API's own service
account through the metadata server, so there is no Firebase key anywhere. The apps implement the
existing `PushService` with Firebase Messaging in every build but dev, and carry the push
entitlement and the remote-notification background mode.
**Reason.** On Supabase, pg_cron woke the function with pg_net every minute; Cloud SQL has no pg_net
and nothing hosts Edge Functions any more, so nothing sent anything. Cloud Scheduler is the knock
the original design already described (D067), and the API already holds the one credential that
matters — its service account — so putting the sender beside it adds a route rather than a
service. One drain runs at a time per instance, so a slow batch overlapping the next knock cannot
send a notification twice.

Two things this does not fix. An offer lapses in 45 seconds and the knock comes once a minute, so a
washer whose app is in the background can be told about an offer after it has gone — as was true
on Supabase; the washer app polls while it is open. Sending within seconds needs something always
listening, a minimum-instance Cloud Run service on `LISTEN`, which costs money whether or not a
job comes in, and is a decision for when there are washers to wait on. And iPhones receive nothing
until an APNs key is uploaded to Firebase, which only the Apple account holder can do
(docs/RUNBOOK.md, section 5).

### D152 — A write's push goes out before the write is answered — 2026-09-26
**Decision.** Amends D151. The API drains the push queue after every successful write a signed-in
caller makes through `/rest/v1`, and answers the write once that drain finishes or two seconds
have passed, whichever is first. The scheduler's knock stays, for what no write queued: offers the
database re-makes after one lapses, which `dcw-expire-offers` does once a minute. A drain claims
its rows through `claim_push_batch` — `FOR UPDATE SKIP LOCKED`, and a five-minute lease in
`notifications.claimed_until` — instead of reading `status = 'queued'`. Each instance runs one
pass at a time, and whoever asks while one is running is served by one more pass after it.
**Reason.** An offer lapses in 45 seconds and the knock comes once a minute, so under D151 a washer
could hear of an offer after it had gone. Every event a booking turns on — the customer booking,
a washer accepting or declining, each step of the job — is a write through the API whose
triggers queue the notifications, and PostgREST has committed by the time it answers, so the rows
are there to be sent. Waiting before answering is deliberate: Cloud Run throttles an instance's
CPU once it has answered, so work left for afterwards may not run for minutes. Two seconds bounds
what a slow FCM can cost someone's booking; the pass carries on past it. Once any write can drain,
drains on several instances overlap, and a read of the queue would hand each of them the same
rows; the claim gives each row to one drain, and the lease returns the rows of a drain that died
before settling them. An always-listening instance, D151's alternative, would have cost money
around the clock to do the same. The price here is one claim per write — a few milliseconds when
nothing is queued. Ten simultaneous claims on a hundred queued rows took each exactly once.

What is left: a re-offer after a lapse still waits for the next knock, or for the next write on
any instance, up to a minute; and a push whose drain dies after sending but before settling goes
out a second time when its lease runs out.

### D153 — Android APKs: the production identity on the hosted API, signed with a debug key — 2026-10-04
**Decision.** Both apps are registered in Firebase for Android under their production packages,
`com.daddycarwash.customer` and `com.daddycarwash.washer` — the identity the iPhone apps already
use — with this Mac's debug-certificate fingerprints. `tools/build-apk.sh` builds `--flavor prod`
from the staging entry point with `.env.staging`, which now carries Android's own Firebase API key,
and `DcwFirebase.start` picks the app id and key for the platform it runs on. The release manifests
declare internet, location and notifications, and the customer app's root build script gives
mapbox_maps_flutter the Kotlin plugin that `android.builtInKotlin=false` otherwise leaves it
without.
**Reason.** APKs were asked for, to install by hand ahead of any Play listing. The hosted backend
is the only one and the iPhone builds already go out under the production bundle ids, so Android
matches: one name per app, in Firebase and on the phone. A debug key is enough to install by hand
and for Firebase to recognise the app at sign-in; Play needs an upload key, which comes with the
store listing (D034). The internet permission is the one no debug run would have caught: Flutter's
debug manifest adds it, so only a release APK cannot reach the API without it.
**Not yet.** The apps say STAGING in the corner on Android as on the iPhone. The fingerprints are
this Mac's, so an APK built elsewhere cannot sign in until that machine's are added with
`firebase apps:android:sha:create`. Both APKs install and reach phone sign-in on an emulator;
sign-in itself was not exercised there.

### D154 — The product is WASHIT — 2026-10-04
**Decision.** Everything a person reads says WASHIT: the customer app is "WASHIT" and the washer app
"WASHIT Partner" — under the icon, in the permission prompts, on the splash, in the app's own copy
in English and Hindi — and so do the ops console and the coming-soon page at www.washit.me, a
static page in `web/landing` served by Firebase Hosting from the `daddy-car-wash-dev` project.
Identifiers stay as they are: the `com.daddycarwash.*` bundle ids and packages, the Firebase and
App Store Connect registrations, the Cloud resources, and the `dcw` prefix in code.
**Reason.** The product launches as WASHIT on washit.me. An identifier is fixed once a store or
Firebase knows it — a new bundle id is a new App Store record and a new set of Firebase apps — and
nobody ever sees one.
**Not changed.** Invoices print the legal entity, `app_config.legal_name`, still "Daddy Car Wash
Private Limited" until the company's registered name says otherwise. The names App Store Connect
shows, which are also what TestFlight shows, are changed in App Store Connect.

### D155 — People delete their own account, in the app — 2026-10-08
**Decision.** Account → Delete account, in both apps, calls `delete_my_account`. It cancels the
customer's upcoming bookings through `cancel_booking` (slot released, refund opened), stops a
washer being dispatched to, deletes push tokens, preferences, and the cars and addresses no booking
used, soft-deletes the rest, and blanks the profile's name, email and photo. It refuses while a
wash is under way. When that call succeeds through the API, the gateway deletes the caller's
Firebase sign-in with the service account (`roles/firebaseauth.admin`), so the app makes one call.
**Reason.** App Store guideline 5.1.1(v) and the DPDP Act both require it, and the schema already
had the soft delete nothing used. Bookings, payments and invoices stay with the phone number that
ties them together, because GST law requires them; the privacy policy says so.

### D156 — Store builds use the production entry point — 2026-10-08
**Decision.** `testflight.sh`, `build-apk.sh` and `run-on-phone.sh --staging` build `main_prod.dart`
against `.env.staging`, the one hosted environment. The staging entry point remains for a separate
environment should one exist.
**Reason.** The only difference was the STAGING ribbon, which App Review and every customer would
have seen on every screen.

### D157 — Washers apply in the app; ops approve in one step — 2026-10-08
**Decision.** A washer who has no application sees a form: the vehicle they travel on and the areas
they want. `apply_as_washer` records it as applied, in those areas (or all served areas), available
every day 07:00–21:00. In the console, "Verify and approve" calls `ops_approve_washer`: active,
identity verified by the approving admin (on the audit log), with areas and hours if they had none.
**Reason.** The app told new washers to speak to an area manager, and nothing could create the
application; every washer was made by hand in SQL. The console's old Approve only set the status,
while dispatch also needs verified identity, areas and hours, so an approved washer was never
offered a job. The pgTAP test ends on exactly that: applied, approved, offered.

### D158 — The ops console signs in by phone, against the live API — 2026-10-08
**Decision.** The console's login is Firebase phone sign-in from the "WASHIT Ops" web app in the
DCWash project, the same sign-in the apps use. The ID token becomes the session cookie for as long
as it is valid, the server action admits only profiles with the admin role, and an open tab swaps
in each hourly refresh. `tools/make-admin.sh` gives a number an admin profile, refusing one that is
already a customer or washer. `.env.production.local` points a production build at the live API.
**Reason.** The disabled "Continue with Google" was the only way in to the live data, and Google
sign-in is not enabled for the project; phone sign-in is, for localhost and the project's web.app
domain already. Admin rights stay a database fact that the API checks on every query.

### D159 — Admins can sign in to the console with email and password — 2026-10-08
**Decision.** The console's login offers Email (the default) or Phone. Email is Firebase
email/password on the same Firebase account as the admin's phone: `tools/make-admin.sh … --email`
prompts for a password without echoing it and adds both to that account. Customers and washers
still sign in by phone only.
**Reason.** Asked for, to save admins waiting for a code at a desk. Customers stay on phone sign-in
because the number is the identity the whole service hangs on (D006): one number, one profile, and
the number washers and invoices are tied to. Email sign-in must be enabled in the Firebase console
(Authentication → Sign-in method).

### D160 — The ops console runs on Cloud Run behind dcwash-4013f.web.app — 2026-10-08
**Decision.** `tools/deploy-ops.sh` builds `web/ops` as a standalone Next.js server on Cloud Build,
runs it as `dcw-ops` on Cloud Run under its own account with no Google Cloud permissions, and
points Firebase Hosting's default DCWash site at it. The session cookie is `__session`, the one
cookie Firebase Hosting forwards; server actions allow the Hosting origins and share an encryption
key from Secret Manager.
**Reason.** That domain is already authorized for Firebase sign-in, so the console works online
without touching Firebase settings, and everything the console does still goes through the API as
the signed-in admin.

### D161 — Customers can book on the web at www.washit.me/book — 2026-10-08
**Decision.** The customer app's Flutter web build is served at `/book` on the washit.me site, from
the "WASHIT Web" Firebase app. On the web it sends the sign-in code with `signInWithPhoneNumber`
(an invisible reCAPTCHA) and checks it as the phones do, has no push, and has no map: the address
form falls back to the pincode and tracking to distance and time, as they always could without a
Mapbox token (D106). In a desktop browser it is a phone-width column. `tools/deploy-web.sh` builds
and publishes it with the site; `/book` is never cached, so a deploy reaches people at once.
**Reason.** Asked for; the app already ran without a map, so a web build was the shortest path to
the whole booking flow. Firebase allows phone sign-in in a browser only on authorized domains, so
`www.washit.me` and `washit.me` must be added to DCWash's authorized domains.

### D162 — Play builds are signed with an upload key kept off the repo — 2026-10-08
**Decision.** An upload key (`~/.washit-signing/upload-keystore.jks`, alias `upload`) signs release
builds of both apps; `apps/*/android/key.properties` names it and holds its random password and is
git-ignored. Without that file release builds fall back to the debug key. `tools/build-aab.sh`
builds App Bundles numbered by commit count. The upload key's fingerprints are registered on both
Android apps in Firebase beside the debug key's.
**Reason.** Play refuses a debug-signed bundle, and its version codes must only go up. With Play App
Signing, Google re-signs what people download with its own key, whose SHA-1 and SHA-256 (Play
Console → Test and release → App integrity) must also be added in Firebase, or phone sign-in fails
for every install from Play. Lose the upload key and Play support can reset it, slowly; back it up.
