# DB checks guide (Supabase local + CI)

## Prerequisites
- Docker is running (Supabase local stack depends on containers).
- Supabase CLI installed and in `PATH` (`supabase --version`).
- `psql` client installed (e.g., `postgresql-client` on Ubuntu).

## Local execution
1. Start the Supabase stack:
   ```bash
   supabase start
   ```
2. Reset the local database (apply migrations without seed):
   ```bash
   supabase db reset --local --no-seed
   ```
   This is intentional: contract checks run seedless for deterministic results, and
   the repository seed file is a no-op placeholder by policy. See: `docs/qa/seed_policy.md`.
3. Run the SQL checks:
   ```bash
   ./scripts/check_db.sh
   ```
   The script will verify that the stack is running, discover the `DATABASE_URL`, and execute every `supabase/sql_checks/*.sql` file.
   Retention contract coverage includes:
   - `supabase/sql_checks/bonus_system_rpc_rate_limit_retention_checks.sql`
     (cleanup function presence, security-definer hardening, execute privileges, smoke invocation).
   Important cross-user RLS contract coverage includes:
   - `supabase/sql_checks/bonus_system_rls_cross_user_enforcement_checks.sql`
     (authenticated user1 must not read/update user2 rows in `profiles`, `reward_grants`, `user_stats`, `user_events`).
   TippCoin ledger and settings coverage:
   - `supabase/sql_checks/coins_ledger_checks.sql`, `supabase/sql_checks/app_settings_checks.sql`
     (clients cannot write, invalid values fail, every balance equals the sum of its movements).
   - `scripts/check_db_concurrency.sh`, called by `check_db.sh`
     (10 parallel claims, stakes, payouts, ticket submissions and settlements; it creates and removes its own data).
   New objects stay closed to clients:
   - `supabase/sql_checks/default_privileges_checks.sql`
     (a new table or sequence needs an explicit grant, as on the self-hosted server).
   Match list coverage:
   - `supabase/sql_checks/fixtures_and_odds_checks.sql`
     (clients cannot reach the tables, the list applies the betting settings, the sync job is scheduled).
   Ticket coverage:
   - `supabase/sql_checks/tickets_checks.sql`
     (forged odds, results and users fail, every refusal keeps the balance, users only see their own tickets).
   Settlement coverage:
   - `supabase/sql_checks/ticket_settlement_checks.sql`
     (every match status, won, lost, partly and fully void tickets; repeats pay once, a failing ticket stops nothing).
   - `scripts/check_settlement.sh`, run separately, needs the Edge Function with sample data
     (tickets from submission to payout through the scheduled commands).
   Account deletion coverage:
   - `supabase/sql_checks/account_deletion_checks.sql`
     (wrong passwords delete nothing and are limited, no table keeps a row of the deleted user, the nickname is free again).
   Blocking and reporting coverage:
   - `supabase/sql_checks/blocks_and_reports_checks.sql`
     (blocked pairs see and reach each other nowhere, only received messages can be reported, clients cannot read reports).
   Profile and statistics coverage:
   - `supabase/sql_checks/profile_stats_checks.sql`
     (the formulas, a private profile hides its statistics from the API too, blocked users get no profile).
   Match feed coverage:
   - `supabase/sql_checks/match_feed_checks.sql`
     (off by default, no tip of others before the kickoff or from before it was switched on, the switch, reactions, the minimum for percentages).
   Leaderboard coverage:
   - `supabase/sql_checks/leaderboard_checks.sql`
     (order, ties, Hungarian week and month limits, private and blocked users, the own row outside the first 100).
   XP and task coverage:
   - `supabase/sql_checks/xp_and_tasks_checks.sql`
     (clients cannot write XP, what counts as progress, rounds, one credit and one notice per round, level privacy).
   Challenge coverage:
   - `supabase/sql_checks/challenges_checks.sql`
     (no answer gives away the other tips before the kickoff, points, draws, void matches, expiry, blocks, deleted accounts).
   - `scripts/check_settlement.sh` also follows challenges to the end through the scheduled commands.
   Invite coverage:
   - `supabase/sql_checks/invites_checks.sql`
     (one request at the confirmation, a wrong code or a failure never stops a registration, blocks, limited guessing).
   Team coverage:
   - `supabase/sql_checks/teams_checks.sql`
     (off by default, one team per user, the captain's rights, removed and blocked users stay out, succession, deleted accounts).
   - `supabase/sql_checks/team_invitations_checks.sql`
     (friends and players found by name, daily limit, refusals are not told, blocks, answers, expiry).
   - `supabase/sql_checks/team_matches_checks.sql`
     (opening times, pairing, no answer gives away the other tips before the kickoff, averages, teams without a pair, changing teams, XP once).
   - `supabase/sql_checks/team_challenges_checks.sql`
     (what a stranger team may see, any member challenges and answers, one agreement per team, limit, pairing at the round).
   - `supabase/sql_checks/team_chat_checks.sql`
     (the table only signals, messages since joining, blocked pairs, unread count, the captain's deletion, reports, closed teams).
   Player search coverage:
   - `supabase/sql_checks/player_search_checks.sql`
     (nobody can read the list of all users, order and limit of the results, blocks, the hourly limit).
   Friends and chat permission coverage:
   - `supabase/sql_checks/friends_chat_permissions_checks.sql`
     (every forbidden `friends`/`messages` operation must fail, realtime publication must contain both tables).
4. On error, inspect `supabase start` logs, verify the port (`54322`) is listening, and ensure Supabase CLI + `psql` are installed.

## Rate-limit retention operation note
- DB retention helper:
  - `public.cleanup_bonus_rpc_rate_limit_state(interval, integer)`
- Manual fallback run (admin/scheduler context):
  ```sql
  select public.cleanup_bonus_rpc_rate_limit_state(interval '7 days', 10000);
  ```
- Scheduler recommendation: run periodically (e.g. every hour) with conservative
  retention to avoid unbounded `rpc_rate_limit_state` growth.

## CI behaviour
- Workflow: `.github/workflows/ci_db.yml` triggers on `pull_request`, `push`, and `workflow_dispatch`.
- Runner: `ubuntu-24.04`, with pinned toolchain setup and `postgresql-client` installed.
- Pinned versions:
  - `actions/checkout@v6.0.2`
  - `subosito/flutter-action@v2.23.0` + `flutter-version: 3.41.5`
  - `supabase/setup-cli@v2.0.0` + `version: 2.65.5`
- Steps: checkout → install Supabase CLI → install `psql` → `supabase start` → `supabase db reset --local --no-seed` → `./scripts/check_db.sh` → `./scripts/sync_fixtures.sh` with sample matches → `live-supabase` tagged Flutter tests (bonus RPCs, friends + chat RLS and realtime, wallet, match list) → `./scripts/check_settlement.sh`.
- On failure, the job stops and surfaces the relevant error (missing CLI, DB port, or SQL errors).

### CI pin matrix (canonical)
| Workflow | Runner pin | Flutter action pin | Supabase action pin | Toolchain pin |
| -------- | ---------- | ------------------ | ------------------- | ------------- |
| `ci.yml` | `ubuntu-24.04` | `subosito/flutter-action@v2.23.0` | n/a | `flutter-version: 3.41.5`, `deno-version: 2.9.10` (`denoland/setup-deno@v2.0.5`) |
| `ci_db.yml` | `ubuntu-24.04` | `subosito/flutter-action@v2.23.0` | `supabase/setup-cli@v2.0.0` | `flutter-version: 3.41.5`, `supabase-cli: 2.65.5` |

### Upgrade policy (CI pins)
- Never use floating `latest` for CI runners or toolchains (`Flutter`, `Supabase CLI`) and avoid major-only action tags.
- Upgrade pins in a dedicated PR by:
  1. changing workflow version pins,
  2. running local gate: `./scripts/check.sh` and `./scripts/check_db.sh`,
  3. running report gate: `./scripts/verify.sh --report codex/reports/<area>/<task>.md`.
- Keep upgrades small and explicit (single-version bump per tool when possible) so rollback stays low-risk.

## Rollback linkage
- Migration incident dontesi fa es rollback runbook:
  - `docs/qa/migration_rollback_strategy.md`
- Local rollback utan kotelezo verifikacio:
  - `./scripts/check_db.sh`
  - `./scripts/verify.sh --report codex/reports/<area>/<task>.md`

## Troubleshooting
- `supabase: command not found`: install Supabase CLI (`npm install -g supabase` or follow https://supabase.com/docs/guides/cli).
- `psql: command not found`: install `postgresql-client` (e.g., `sudo apt-get install -y postgresql-client`).
- `supabase status failed`: make sure the local stack is running, check `supabase start` logs, restart stack.
- `no SQL check files found`: add `.sql` files under `supabase/sql_checks/` before running the script.
