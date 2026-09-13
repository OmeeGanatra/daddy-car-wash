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

Note the `API URL` and `PUBLISHABLE_KEY` it prints — the apps need them.

### 5. Run an app

```bash
cd apps/customer && flutter run --flavor dev -t lib/main_dev.dart --dart-define=DCW_SUPABASE_URL=http://127.0.0.1:54321 --dart-define=DCW_SUPABASE_PUBLISHABLE_KEY=<publishable key> --dart-define=DCW_FIREBASE_PROJECT_ID=daddy-car-wash-dev
```

Swap `customer` for `washer`, and `dev` for `staging` or `prod`, to run the other combinations.

On **iOS**, drop `--flavor dev`: the entry point selects the environment there. iOS schemes are
deferred until TestFlight distribution — see D034, which also states the consequence.

If the placeholder reports **"Build is not configured"**, a `--dart-define` is missing; it names
which one.

### 6. Run the ops console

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

`verify.sh` also typechecks and lints the ops console when `web/ops/node_modules` exists,
and skips it with a note when it does not.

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

## Repository layout

```
apps/customer      Flutter — customer app
apps/washer        Flutter — washer app, including the offline outbox
packages/dcw_core  money, state machine, failures, Result, IST helpers
packages/dcw_data  Supabase client, repositories, models, fakes, push, tracking
packages/dcw_ui    design system: tokens, theme, components
packages/dcw_lints standalone analyzer rules (no raw Color/TextStyle in apps)
web/ops            Next.js operations console
supabase/          migrations, Edge Functions, pgTAP tests, seed data
tools/             verify.sh, git hooks, the concurrency test, widgetbook
```

Domain logic shared by both apps lives in `dcw_core` and `dcw_data` rather than in a
separate package: the split was planned and did not earn itself, and a package that exists
to hold three files is a build step nobody benefits from.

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
