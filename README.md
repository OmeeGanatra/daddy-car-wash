# Daddy Car Wash

On-demand, doorstep car wash marketplace for India. Customers book a wash at their own address;
a vetted washer is dispatched with kit and water; the job is tracked live, verified with
before/after photos, paid online or in cash, and rated.

| Surface | Audience | Stack |
| --- | --- | --- |
| `apps/customer` | Car owners | Flutter (iOS + Android) |
| `apps/washer` | Field washers | Flutter (iOS + Android) |
| `web/ops` | Internal admin | Next.js (App Router) |
| `supabase/` | Backend | Postgres 15 + PostGIS, Realtime, Storage, Edge Functions |

Identity and push run on **Firebase** (phone OTP, Google SSO for admin, FCM).
Market: India · Currency: INR, stored in **paise as `bigint`** · Timezone: `Asia/Kolkata`.

> **Status: M0 (Foundation) in progress.** Sections below marked _(M0)_ are not yet runnable.
> See [DECISIONS.md](./DECISIONS.md) for every architectural choice and its reason.

---

## Prerequisites

Versions below are the ones this repo is developed and verified against.

| Tool | Version | Install |
| --- | --- | --- |
| Flutter | 3.44.7 (stable) | `fvm use` — pinned in `.fvmrc` |
| Dart | 3.12.2 | bundled with Flutter |
| Melos | 8.7.0 | `dart pub global activate melos` |
| Supabase CLI | 2.117.0 | `brew install supabase/tap/supabase` |
| Deno | 2.9.6 | `brew install deno` — Edge Functions |
| Node | 22.x | for `web/ops` |
| pnpm | 11.x | `corepack enable` |
| Docker | via colima | `colima start --cpu 4 --memory 6 --disk 15` |
| Xcode | 26.6 | iOS builds |
| Android SDK | 36 | Android builds |

`dart pub global activate` installs into `~/.pub-cache/bin`. If `melos` is not found, add it:

```bash
echo 'export PATH="$PATH:$HOME/.pub-cache/bin"' >> ~/.zshrc && source ~/.zshrc
```

### Disk

The local Supabase stack, pub cache, `node_modules` and build artifacts total roughly **12–15 GB**.
Check headroom before starting:

```bash
df -h /
```

---

## First-time setup _(M0)_

Bootstrap script, environment files, Supabase local start, migrations and seed are landing as part
of M0. This section is intentionally empty rather than aspirational — it will be filled in with
commands that actually run, and M0 is not complete until a new dev can follow it end to end.

---

## Repository layout

```
apps/customer      Flutter — customer app
apps/washer        Flutter — washer app
packages/dcw_core  models, failures, Result types, money, state machine
packages/dcw_data  Supabase client, repositories, DTOs, drift cache + outbox
packages/dcw_ui    design system: tokens, theme, components, widgetbook
packages/dcw_booking  booking domain logic shared by both apps
packages/dcw_lints    custom lint rules (e.g. no raw Color/TextStyle in app layers)
packages/dcw_test_utils  fixtures, fakes, golden harness
web/ops            Next.js admin console
supabase/          migrations, Edge Functions, pgTAP tests, seed data
tools/             bootstrap and codegen scripts
docs/              architecture, runbook, threat model
```

---

## Conventions

- **Migrations are append-only.** Never edit a migration that has run.
- **Money is `bigint` paise.** Never float, never rupees. Formatted only at the UI edge.
- **No business logic touching money, assignment or state transitions in the client.** It lives in
  Postgres functions or Edge Functions.
- **RLS on every table.** A table without a policy is a bug, and every policy has a pgTAP test.
- **Tests ship in the same commit as the feature.**
- Conventional commits; squash merge; `main` is protected and requires green CI.
