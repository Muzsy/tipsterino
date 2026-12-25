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

cleanup() {
  sql "DELETE FROM auth.users WHERE id = '$USER_ID'" >/dev/null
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
     VALUES ('$USER_ID', now(), '{\"nickname\":\"$NICKNAME\",\"avatar_key\":\"default\"}')"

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

echo "Parallel checks: PASS"
