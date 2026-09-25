# Daddy Car Wash

On-demand, doorstep car wash marketplace for India. Customers book a wash at their own address;
a vetted washer is dispatched with kit and water; the job is tracked live, verified with
before/after photos, paid online or in cash, and rated.

| Surface | Audience | Stack |
| --- | --- | --- |
| `apps/customer` | Car owners | Flutter (iOS + Android) |
| `apps/washer` | Field washers | Flutter (iOS + Android) |
| `web/ops` | Internal admin | Next.js (App Router) |
| `supabase/` | Backend | Postgres 17 + PostGIS, Realtime, Storage, Edge Functions |

Identity and push run on **Firebase** (phone OTP, Google SSO for admin, FCM).
Market: India · Currency: INR, stored in **paise as `bigint`** · Timezone: `Asia/Kolkata`.

> See [DECISIONS.md](./DECISIONS.md) for every architectural choice, its reason, and the
> deferrals that were taken deliberately rather than overlooked.

---

## Prerequisites

Versions below are the ones this repo is developed and verified against.

| Tool | Version | Install |
| --- | --- | --- |
| Flutter | 3.44.7 (stable) | `fvm use` — pinned in `.fvmrc` |
| Dart | 3.12.2 | bundled with Flutter |
| Supabase CLI | 2.117.0 | `brew install supabase/tap/supabase` |
| Deno | 2.9.6 | `brew install deno` — Edge Functions |
| Node | 22.x | for `web/ops` |
| pnpm | 11.x | `corepack enable` |
| Docker | via colima | `colima start --cpu 4 --memory 6 --disk 15` |
| Next.js | 16.3 | ops console |
| Xcode | 26.6 | iOS builds |
| Android SDK | 36 | Android builds |

There is deliberately no Melos. Its `cli_util` constraint conflicts irreconcilably with
`custom_lint` inside a shared workspace resolution, so `tools/verify.sh` drives plain
`dart` and `flutter` instead. See [DECISIONS.md](./DECISIONS.md) D031 and D038.

### Disk

The local Supabase stack, pub cache, `node_modules` and build artifacts total roughly **12–15 GB**.
Check headroom before starting:

```bash
df -h /
```

---

## First-time setup

Every command below runs from the repository root unless stated otherwise.

### 1. Toolchain

```bash
brew install deno supabase/tap/supabase && brew tap leoafarias/fvm && brew install fvm
```

Melos is optional. It is deliberately **not** a workspace dependency — its `cli_util` constraint
conflicts with `custom_lint`'s — and nothing in the build depends on it. See D031 and D038.

### 2. Install the git hooks

```bash
./tools/install-hooks.sh
```

Runs format, analyze and the design-system checks before a push. Branch protection is unavailable on the current GitHub plan
(D039), so this is the only pre-merge gate that exists today.

### 3. Resolve the workspace

```bash
flutter pub get
```

One lockfile covers every package; there is no per-package `pub get`.

### 4. Start the backend

Local Supabase needs a container runtime. On colima:

```bash
colima start --cpu 4 --memory 6 --disk 15
```

```bash
supabase start
```

```bash
supabase db reset
```

`db reset` applies all migrations to an empty database and then seeds it: 3 Mumbai zones, 6
services across 5 vehicle classes, 10 washers with 14 days of shifts, 20 customers, and 120
bookings spread across all 15 statuses.

Each seeded car is the class it really is — a Swift is a hatchback, a Creta an SUV — because
`service_prices` is keyed on class, and a Swift priced as an SUV makes every figure on screen
impossible to sanity-check. The bookings cover every service but the bike one; no seeded customer
owns a bike, since only two seeded washers handle them.

Note the `API URL` and `PUBLISHABLE_KEY` it prints — the apps need them.

### 4a. The production-shaped database

Production runs on Cloud SQL for PostgreSQL in the DCWash Google Cloud project,
not on Supabase (DECISIONS.md D143). `infra/` is a local copy of that shape —
plain Postgres 17 with PostGIS and pg_cron, PostgREST beside it — and it is the
one to trust before a deploy:

```bash
./tools/db.sh reset && ./tools/db.sh test
```

It applies the same unedited migration files, seeds, and runs the pgTAP suite
as a non-superuser owner, so it cannot pass a test Cloud SQL would fail. To race
the double-booking guard against it:

```bash
DB_CONTAINER=dcw_db DB_USER=dcw_owner ./tools/concurrency_test.sh
```

The same script works on the real instance, `dcw-db` in Mumbai, through
Google's Auth Proxy with your own gcloud login — no authorised networks, no key
file. Cloud SQL ships pgTAP, so the whole suite runs there too:

```bash
DCW_DB_TARGET=cloudsql ./tools/db.sh migrate   # apply anything new
DCW_DB_TARGET=cloudsql ./tools/db.sh test      # the suite, on production's database
DCW_DB_TARGET=cloudsql ./tools/db.sh psql      # a shell, as postgres
```

`reset` refuses to run there, and `seed` applies reference data only — zones,
catalogue, coupons and notification copy, never the fake people. The database
password lives only in Secret Manager as `dcw-db-postgres-password`.

### 5. Run an app

Put the four keys in a `.env.local` at the repository root — it is gitignored, and the runner reads
it so the defines do not have to be retyped:

```bash
cat > .env.local <<'KEYS'
DCW_SUPABASE_URL=http://127.0.0.1:54321
DCW_SUPABASE_PUBLISHABLE_KEY=<publishable key from supabase status>
DCW_FIREBASE_PROJECT_ID=daddy-car-wash-dev
DCW_MAPBOX_PUBLIC_TOKEN=<pk token>
KEYS
```

```bash
./tools/run-app.sh customer
```

Swap `customer` for `washer`. Anything after the app name is passed through to `flutter run`, so
`./tools/run-app.sh customer -d <device>` picks a device.

The runner deliberately omits `--flavor`: `main_dev.dart` selects the environment itself, and on
iOS there is no matching Xcode scheme, so passing it fails with an error that names schemes rather
than the flag — see D034. To run staging or prod, use the matching entry point:

```bash
cd apps/customer && flutter run -t lib/main_staging.dart --dart-define=...
```

If the app shows **"Build is not configured"**, a define is missing and the screen names which one.
A missing `DCW_MAPBOX_PUBLIC_TOKEN` is not one of them: tracking simply renders without a map
(D106).

### 6. Put it on a phone

**Against the hosted API, signing in by SMS.** No Apple Developer Program
needed, and it works wherever the phone has signal. Fill in `.env.staging` from
`.env.staging.example`, then:

```bash
./tools/run-on-phone.sh customer --staging
```

**Against this Mac, on the same Wi-Fi.** The dev build: it signs in as a
seeded profile and talks to the Supabase running here.

```bash
./tools/run-on-phone.sh customer
```

Either way the app is signed with the Apple Development certificate already in
the keychain and stays installed for as long as that certificate is valid —
seven days on a free Apple account, a year on a paid one. Rerun the script to
renew it.

**Deploying the API.** The hosted builds talk to `dcw-api` on Cloud Run: PostgREST
behind a gateway that verifies every Firebase sign-in (DECISIONS.md D144).

```bash
./tools/deploy-api.sh
```

It builds on Cloud Build, deploys a new revision and checks it answers. It is
safe to rerun; the first run also creates the image repository and the API's own
service account, which can reach the database, read one secret, and create —
never replace — job photographs in the Firebase Storage bucket.

**On TestFlight.** Needs three things this repo cannot create for you:

1. **A paid Apple Developer Program membership** on team `MTASJM27KG`, with an
   app record for `com.daddycarwash.customer` and `com.daddycarwash.washer`.
   TestFlight is not available on a free account. Xcode issues the
   distribution certificate itself the first time it archives against a paid
   team, so there is nothing to generate by hand.
2. **The hosted API**, deployed as above. A TestFlight build runs on a phone
   that is not this Mac, so `127.0.0.1` will install, open, and do nothing;
   `tools/testflight.sh` refuses to build rather than let that ship.
3. **An App Store Connect API key**, so the upload does not stop to ask for a
   two-factor code. App Store Connect → Users and Access → Integrations →
   App Store Connect API. Download the `.p8` once into
   `~/.appstoreconnect/private_keys/`.

Then fill in `.env.staging` from `.env.staging.example` and:

```bash
./tools/testflight.sh customer
```

Or, without an API key, upload from Xcode under the Apple ID it is signed in
with: `--xcode` builds the same archive and opens it in the Organizer, where
**Distribute App → App Store Connect → Upload** finishes the job. Each app needs
its record in App Store Connect first (My Apps → + → New App, with bundle ID
`com.daddycarwash.customer` or `com.daddycarwash.washer`).

```bash
./tools/testflight.sh customer --xcode
```

It stamps the build number from the commit count, validates the archive before
uploading, and refuses a config pointing at this machine. Apple takes 5–15
minutes to process. See DECISIONS.md D142.

### 7. Run the ops console

```bash
cd web/ops && cp .env.example .env.local && pnpm install && pnpm dev
```

Fill `.env.local` from what `supabase status` prints. `SUPABASE_SERVICE_ROLE_KEY` is server-only
and must never gain a `NEXT_PUBLIC_` prefix.

Leave `SUPABASE_JWT_SECRET` **absent**, not blank — an env var that is set and empty is an
empty string, not undefined, and the console will sign its tokens with `""` and be refused by
Postgres with a message that names something else entirely (D079).

With `NEXT_PUBLIC_DCW_FLAVOR=dev` the sign-in page offers **Continue as local admin**, which
mints a token for the seeded ops account against the local stack. That button is compiled out
of any build whose flavour is not `dev`. Google Workspace SSO is the production path.

---

## Tests

```bash
./tools/verify.sh
```

Format check, analysis, every Dart and Flutter test, and the design-system checks. CI runs this
exact script, so a green local run is a green CI run.

`verify.sh` also typechecks, lints and tests the ops console when `web/ops/node_modules` exists,
and skips it with a note when it does not. Those tests are Vitest and run on their own with:

```bash
pnpm --dir web/ops test
```

Then the database suites, which need Supabase running:

```bash
supabase test db --local && ./tools/concurrency_test.sh
```

`supabase test db` runs the pgTAP suite: RLS policies, every legal and illegal status transition,
the money arithmetic's parity with `dcw_core`, and the structural security invariants.
`concurrency_test.sh` fires 50 simultaneous connections at one washer and asserts exactly one
assignment wins — pgTAP runs in a single session and cannot produce real contention.

CI runs all of it on every pull request.

---

## Maps

The customer's tracking screen draws a Mapbox map when a token is configured,
and falls back to distance and an ETA when it is not. Both are supported
states; a build with no token is a working app with a simpler screen.

Mapbox needs **two different tokens**, and confusing them is the usual way
this goes wrong:

| Token | Looks like | Where it goes | Secret? |
| --- | --- | --- | --- |
| Public access token | `pk.…` | `--dart-define=DCW_MAPBOX_PUBLIC_TOKEN`, ships in the bundle | No — scoped and URL-restricted |
| Secret download token | `sk.…` | `~/.netrc` and `~/.gradle/gradle.properties` on the build machine | **Yes** — never in this repository |

The download token exists only so the native SDK can be fetched at build time.
Create one in the Mapbox dashboard with the `DOWNLOADS:READ` scope, then:

```bash
printf 'machine api.mapbox.com\n  login mapbox\n  password sk.YOUR_TOKEN\n' >> ~/.netrc && chmod 600 ~/.netrc
```

```bash
echo 'MAPBOX_DOWNLOADS_TOKEN=sk.YOUR_TOKEN' >> ~/.gradle/gradle.properties
```

Android also needs the location permissions Mapbox declares, which the plugin
merges in; nothing further is required in the manifest.

---

## Repository layout

```
apps/customer      Flutter — customer app
apps/washer        Flutter — washer app, including the offline outbox
packages/dcw_core  money, state machine, failures, Result, IST helpers
packages/dcw_data  Supabase client, repositories, models, fakes, push, tracking
packages/dcw_ui    design system: tokens, theme, components
packages/dcw_lints standalone analyzer rules: no raw Color/TextStyle, no
                   untranslated copy in a screen or a shared package
web/ops            Next.js operations console
supabase/          migrations, Edge Functions, pgTAP tests, seed data
tools/             verify.sh, git hooks, the concurrency test, widgetbook
```

Domain logic shared by both apps lives in `dcw_core` and `dcw_data` rather than in a
separate package: the split was planned and did not earn itself, and a package that exists
to hold three files is a build step nobody benefits from.

---

## Languages

English and Hindi, everywhere a customer or washer reads. The catalogues are
`lib/l10n/app_{en,hi}.arb` in each app and in `packages/dcw_ui`. After editing
one:

```bash
cd apps/customer && flutter gen-l10n
```

Copy that lives in the database rather than the bundle is translated the same
way, in a file of its own matched on key: notification templates in
`supabase/seeds/04` and `05`, the service catalogue in `01` and `06`. Support
can fix a confusing message without a release, and a translator can work on one
file without reading the English beside it. The `_hi` columns are nullable and
every read falls back, so a service added before its translation shows an
English name rather than a blank one. A pgTAP test asserts both languages use
identical `{{placeholders}}`, because the sender substitutes before it knows
which language it is sending — and that translating a name changes nothing
about what is charged.

Three rules keep it that way. `dcw_no_copy_in_shared_code` stops a sentence
being written where no catalogue can reach it; `dcw_no_copy_in_screens` stops
one being written where a catalogue *could* have been reached and was not; and
the label tests assert the two languages actually differ, which is the only
thing that catches a complete catalogue sitting unused beside a screenful of
English.

The ops console is English only, deliberately: an alert that does not match
the screen it sends you to is harder to act on, not easier.

---

## Conventions

- **Migrations are append-only.** Never edit a migration that has run.
- **Money is `bigint` paise.** Never float, never rupees. Formatted only at the UI edge.
- **No business logic touching money, assignment or state transitions in the client.** It lives in
  Postgres functions or Edge Functions.
- **RLS on every table.** A table without a policy is a bug, and every policy has a pgTAP test.
- **Tests ship in the same commit as the feature.**
- Conventional commits; squash merge.
- **`main` is not branch-protected.** GitHub refuses rulesets on a free private repository
  (D039). The protection that exists instead is a version-controlled pre-push hook that runs
  `tools/verify.sh` — installed by `tools/install-hooks.sh`, and the reason step 2 of setup is
  not optional.
