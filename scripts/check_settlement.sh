#!/usr/bin/env bash
# Follows tickets and challenges from submission to the end on the local stack: the
# database asks the Edge Function for sample results, then the settling jobs close
# them. Needs API_FOOTBALL_SAMPLE=true. Removes its own users at the end.
# Usage: ./scripts/check_settlement.sh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

# No default address: another project's database may be listening there.
DB_URL="$(supabase status --output json | python3 -c 'import json, sys; print(json.load(sys.stdin)["DB_URL"])')"
USER_ID="$(python3 -c 'import uuid; print(uuid.uuid4())')"
FRIEND_ID="$(python3 -c 'import uuid; print(uuid.uuid4())')"
# The 14 sample matches of the day before yesterday; see sample_source.ts.
FIRST_FIXTURE_ID="$((900000000 + ($(date +%s) / 86400 - 2) * 100))"

sql() {
  psql "$DB_URL" -v ON_ERROR_STOP=1 -qAt -c "$1"
}

cleanup() {
  sql "DELETE FROM auth.users WHERE id IN ('$USER_ID', '$FRIEND_ID')" >/dev/null
}
trap cleanup EXIT

# The matches are stored as not started, so that tickets can be submitted. Each
# match gets three tickets, one for each outcome.
sql "INSERT INTO auth.users (id, email_confirmed_at, raw_user_meta_data)
       VALUES ('$USER_ID', now(), '{\"nickname\":\"set_${USER_ID:0:8}\",\"avatar_key\":\"default\",\"consents\":[\"adult\",\"terms\",\"privacy\"]}');
     SELECT public.post_coin_transaction('$USER_ID', 'adjustment', 420, 'settlement', 'settlement check');
     INSERT INTO public.fixtures (id, league_id, season, kickoff_at, status, home_team, away_team)
       SELECT $FIRST_FIXTURE_ID + i, 39, 2026, now() + interval '1 hour', 'NS', 'Home', 'Away'
         FROM generate_series(0, 13) AS i
       ON CONFLICT (id) DO UPDATE SET kickoff_at = excluded.kickoff_at, status = 'NS',
         league_id = 39, home_goals = NULL, away_goals = NULL;
     INSERT INTO public.odds (fixture_id, bookmaker_id, home, draw, away, updated_at)
       SELECT $FIRST_FIXTURE_ID + i, 7, 2, 2, 2, now() FROM generate_series(0, 13) AS i
       ON CONFLICT (fixture_id) DO UPDATE SET home = 2, draw = 2, away = 2, updated_at = now(), synced_at = now();" >/dev/null

ANSWERS="$(sql "SET request.jwt.claim.sub = '$USER_ID'; SET ROLE authenticated;
  SELECT public.submit_ticket(gen_random_uuid(), 10, jsonb_build_array(jsonb_build_object(
           'fixture_id', $FIRST_FIXTURE_ID + i, 'outcome', outcome, 'odds', 2))) ->> 'status'
    FROM generate_series(0, 13) AS i, unnest(ARRAY['home', 'draw', 'away']) AS outcome")"
if [[ "$(grep -cx accepted <<< "$ANSWERS")" != 42 ]]; then
  echo "ERROR: not every ticket was accepted: $ANSWERS" >&2
  exit 1
fi

# Four challenges of three matches each: one side tips home, the other away.
sql "INSERT INTO auth.users (id, email_confirmed_at, raw_user_meta_data)
       VALUES ('$FRIEND_ID', now(), '{\"nickname\":\"set_${FRIEND_ID:0:8}\",\"avatar_key\":\"default\",\"consents\":[\"adult\",\"terms\",\"privacy\"]}');
     INSERT INTO public.friends (user_id, friend_id, status) VALUES ('$USER_ID', '$FRIEND_ID', 'accepted')"
challenge_tips() {
  echo "(SELECT jsonb_agg(jsonb_build_object('fixture_id', $FIRST_FIXTURE_ID + $1 * 3 + i, 'outcome', '$2')) FROM generate_series(0, 2) AS i)"
}
for n in 0 1 2 3; do
  CHALLENGE_ID="$(sql "SET request.jwt.claim.sub = '$USER_ID'; SET ROLE authenticated;
    SELECT public.create_challenge(gen_random_uuid(), '$FRIEND_ID', $(challenge_tips "$n" home)) #>> '{challenge,id}'")"
  ANSWER="$(sql "SET request.jwt.claim.sub = '$FRIEND_ID'; SET ROLE authenticated;
    SELECT public.submit_challenge_tips('$CHALLENGE_ID', $(challenge_tips "$n" away)) #>> '{challenge,status}'")"
  if [[ "$ANSWER" != accepted ]]; then
    echo "ERROR: challenge $n was not accepted: $ANSWER" >&2
    exit 1
  fi
  # Started days ago, so the daily limit has room for the next one.
  sql "UPDATE public.challenges SET created_at = now() - interval '7 days' WHERE id = '$CHALLENGE_ID'"
done

# Kickoff passes. From here everything is done by the scheduled commands.
sql "UPDATE public.fixtures SET kickoff_at = now() - interval '3 hours',
       synced_at = now() - interval '1 day', result_requested_at = NULL
      WHERE id BETWEEN $FIRST_FIXTURE_ID AND $((FIRST_FIXTURE_ID + 13));
     UPDATE public.tickets SET created_at = now() - interval '7 days' WHERE user_id = '$USER_ID';
     UPDATE public.challenge_tips SET submitted_at = now() - interval '7 days' WHERE user_id IN ('$USER_ID', '$FRIEND_ID')"
./scripts/sync_fixtures.sh results
sql "$(sql "SELECT command FROM cron.job WHERE jobname = 'settle-tickets'")"
sql "$(sql "SELECT command FROM cron.job WHERE jobname = 'settle-challenges'")"

RESULTS="$(sql "
  SELECT f.id, f.status, string_agg(t.status || ' ' || coalesce(t.payout, 0), ',' ORDER BY t.status, t.id)
    FROM public.tickets t
    JOIN public.ticket_tips p ON p.ticket_id = t.id
    JOIN public.fixtures f ON f.id = p.fixture_id
   WHERE t.user_id = '$USER_ID'
   GROUP BY f.id ORDER BY f.id")"
echo "$RESULTS"

FINISHED=0
while IFS='|' read -r id status tickets; do
  case "$status" in
    FT | AET) expected="lost 0,lost 0,won 20"; FINISHED=$((FINISHED + 1)) ;;
    CANC) expected="refunded 10,refunded 10,refunded 10" ;;
    PST) expected="open 0,open 0,open 0" ;;
    *) expected="a known status" ;;
  esac
  if [[ "$tickets" != "$expected" ]]; then
    echo "ERROR: match $id ($status): expected '$expected', got '$tickets'" >&2
    exit 1
  fi
done <<< "$RESULTS"
if [[ "$FINISHED" == 0 ]]; then
  echo "ERROR: no sample match was finished" >&2
  exit 1
fi

BALANCE="$(sql "SELECT s.tippcoins = (SELECT sum(payout) FROM public.tickets WHERE user_id = s.user_id)
                  FROM public.user_stats s WHERE s.user_id = '$USER_ID'")"
if [[ "$BALANCE" != t ]]; then
  echo "ERROR: the balance is not the sum of the payouts" >&2
  exit 1
fi

# Finished exactly when no match of the challenge was postponed, and the side with
# more hits won: every tip is worth 2 points.
CHALLENGES="$(sql "
  SELECT c.status = CASE WHEN bool_or(f.status = 'PST') THEN 'accepted' ELSE 'finished' END
     AND coalesce(c.winner_side, 0) = CASE
           WHEN bool_or(f.status = 'PST') THEN 0
           ELSE (CASE sign(sum(sign(coalesce(f.home_goals - f.away_goals, 0)))) WHEN 1 THEN 1 WHEN -1 THEN 2 ELSE 0 END) END
     AND (SELECT count(*) FROM public.xp_ledger WHERE source = 'challenge' AND reference_id = c.id::text)
         = (c.winner_side IS NOT NULL)::integer,
         c.status
    FROM public.challenges c
    JOIN public.challenge_fixtures cf ON cf.challenge_id = c.id
    JOIN public.fixtures f ON f.id = cf.fixture_id
   WHERE c.created_by = '$USER_ID'
   GROUP BY c.id")"
echo "$CHALLENGES"
if [[ "$(grep -c '^t|' <<< "$CHALLENGES")" != 4 ]] || ! grep -q '|finished' <<< "$CHALLENGES"; then
  echo "ERROR: a challenge did not end as expected" >&2
  exit 1
fi

echo "Settlement check: PASS"
