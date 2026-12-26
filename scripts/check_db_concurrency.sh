#!/usr/bin/env bash
# Sends real parallel calls to the local database, which a single-session SQL
# check cannot do. Usage: DATABASE_URL=... ./scripts/check_db_concurrency.sh
set -euo pipefail

: "${DATABASE_URL:?DATABASE_URL is required}"

USER_ID="$(python3 -c 'import uuid; print(uuid.uuid4())')"
NICKNAME="par_${USER_ID:0:8}"

sql() {
  psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -qAt -c "$1"
}

# Test matches have negative ids, real ones never do.
FIXTURE_ID="-$((RANDOM * 32768 + RANDOM + 1))"

cleanup() {
  sql "DELETE FROM auth.users WHERE id = '$USER_ID';
       DELETE FROM public.fixtures WHERE id = $FIXTURE_ID;
       DELETE FROM public.leagues WHERE id = $FIXTURE_ID;" >/dev/null
}
trap cleanup EXIT

expect() {
  if [[ "$2" != "$3" ]]; then
    echo "ERROR: $1: expected '$3', got '$2'"
    exit 1
  fi
}

# Runs the given SQL in 10 parallel sessions; failing calls are part of the test.
parallel() {
  local pids=()
  for _ in $(seq 10); do
    psql "$DATABASE_URL" -qAt -c "$1" 2>&1 &
    pids+=("$!")
  done
  for pid in "${pids[@]}"; do
    wait "$pid" || true
  done
}

sql "INSERT INTO auth.users (id, email_confirmed_at, raw_user_meta_data)
     VALUES ('$USER_ID', now(), '{\"nickname\":\"$NICKNAME\",\"avatar_key\":\"default\",\"consents\":[\"adult\",\"terms\",\"privacy\"]}')"

echo "Parallel check: 10 daily bonus claims"
ANSWERS="$(parallel "SET request.jwt.claim.sub = '$USER_ID';
  SELECT public.grant_daily_bonus_if_eligible() ->> 'reason'")"
expect "granted answers" "$(grep -cx 'granted' <<< "$ANSWERS" || true)" "1"
expect "already claimed answers" "$(grep -cx 'already_claimed_today' <<< "$ANSWERS" || true)" "9"

# A balance of 60 covers six stakes of 10, so the other four must be refused.
sql "SELECT public.post_coin_transaction('$USER_ID', 'adjustment',
       60 - tippcoins, 'parallel', 'parallel check')
     FROM public.user_stats WHERE user_id = '$USER_ID' AND tippcoins <> 60" >/dev/null

echo "Parallel check: 10 stakes against a balance for 6"
ANSWERS="$(parallel "SELECT 'posted' FROM public.post_coin_transaction(
  '$USER_ID', 'stake', -10, gen_random_uuid()::text)")"
expect "posted stakes" "$(grep -cx 'posted' <<< "$ANSWERS" || true)" "6"
expect "refused stakes" "$(grep -c 'insufficient_balance' <<< "$ANSWERS" || true)" "4"

echo "Parallel check: 10 payouts with the same reference"
parallel "SELECT public.post_coin_transaction('$USER_ID', 'payout', 25, 'ticket')" >/dev/null

expect "final balance and ledger sum" \
  "$(sql "SELECT s.tippcoins || '/' || (SELECT sum(amount) FROM public.coins_ledger WHERE user_id = s.user_id)
          FROM public.user_stats s WHERE s.user_id = '$USER_ID'")" \
  "25/25"

sql "INSERT INTO public.leagues (id, name) VALUES ($FIXTURE_ID, 'Parallel check');
     INSERT INTO public.fixtures (id, league_id, season, kickoff_at, status, home_team, away_team)
       VALUES ($FIXTURE_ID, $FIXTURE_ID, 2026, now() + interval '1 day', 'NS', 'A', 'B');
     INSERT INTO public.odds (fixture_id, bookmaker_id, home, draw, away, updated_at)
       VALUES ($FIXTURE_ID, 7, 2, 3, 4, now());
     SELECT public.post_coin_transaction('$USER_ID', 'adjustment', 50, 'tickets', 'parallel check')" >/dev/null

# Prints the answer of one submission: the ticket id or the reason of refusal.
submit_sql() {
  echo "SET request.jwt.claim.sub = '$USER_ID'; SET ROLE authenticated;
    SELECT coalesce(answer #>> '{ticket,id}', answer ->> 'reason') FROM public.submit_ticket(
      $1, 10, '[{\"fixture_id\": $FIXTURE_ID, \"outcome\": \"home\", \"odds\": 2}]') AS answer"
}

echo "Parallel check: the same ticket sent 10 times"
ANSWERS="$(parallel "$(submit_sql "'$USER_ID'")")"
expect "answers" "$(wc -l <<< "$ANSWERS")" "10"
expect "different tickets" "$(sort -u <<< "$ANSWERS" | wc -l)" "1"

echo "Parallel check: 10 tickets against a balance for 6"
sql "SELECT public.post_coin_transaction('$USER_ID', 'adjustment',
       60 - tippcoins, 'tickets 2', 'parallel check')
     FROM public.user_stats WHERE user_id = '$USER_ID' AND tippcoins <> 60" >/dev/null
ANSWERS="$(parallel "$(submit_sql "gen_random_uuid()")")"
expect "refused tickets" "$(grep -cx 'insufficient_balance' <<< "$ANSWERS" || true)" "4"
expect "tickets, stakes and balance" \
  "$(sql "SELECT (SELECT count(*) FROM public.tickets WHERE user_id = s.user_id) || '/' ||
                 (SELECT count(*) FROM public.coins_ledger l JOIN public.tickets t ON l.reference_id = t.id::text
                   WHERE l.user_id = s.user_id AND l.type = 'stake' AND l.amount = -10) || '/' || s.tippcoins
          FROM public.user_stats s WHERE s.user_id = '$USER_ID'")" \
  "7/7/0"

echo "Parallel check: 7 winning tickets settled by 10 runs"
sql "UPDATE public.fixtures SET status = 'FT', home_goals = 1, away_goals = 0,
       kickoff_at = now() - interval '3 hours', synced_at = now() WHERE id = $FIXTURE_ID;
     UPDATE public.tickets SET created_at = now() - interval '4 hours' WHERE user_id = '$USER_ID'"
parallel "SELECT public.settle_tickets()" >/dev/null
expect "payouts, notifications and balance" \
  "$(sql "SELECT (SELECT count(*) FROM public.coins_ledger l JOIN public.tickets t ON l.reference_id = t.id::text
                   WHERE l.user_id = s.user_id AND l.type = 'payout' AND l.amount = 20) || '/' ||
                 (SELECT count(*) FROM public.user_events
                   WHERE user_id = s.user_id AND type = 'ticket_settled') || '/' || s.tippcoins
          FROM public.user_stats s WHERE s.user_id = '$USER_ID'")" \
  "7/7/140"

echo "Parallel checks: PASS"
