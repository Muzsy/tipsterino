#!/usr/bin/env bash
# Follows a notification on the local stack: a message starts the Edge Function,
# which sends it encrypted to a pretended browser. Needs Node and the keys of
# push_keys.sh. Removes its own users at the end.
# Usage: ./scripts/check_push.sh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

value() { sed -n "s/^$1=//p" supabase/functions/.env; }
SECRET="$(value SEND_PUSH_SECRET)"
[[ -n "$SECRET" ]] || { echo "ERROR: run ./scripts/push_keys.sh supabase/functions/.env, then restart the stack" >&2; exit 1; }

# No default address: another project's database may be listening there.
DB_URL="$(supabase status --output json | python3 -c 'import json, sys; print(json.load(sys.stdin)["DB_URL"])')"
# The address of this machine for the containers.
HOST_IP="$(docker network inspect supabase_network_tipsterino --format '{{(index .IPAM.Config 0).Gateway}}')"
PORT="${PORT:-18099}"
SENDER="$(python3 -c 'import uuid; print(uuid.uuid4())')"
READER="$(python3 -c 'import uuid; print(uuid.uuid4())')"

sql() { psql "$DB_URL" -v ON_ERROR_STOP=1 -qAt "$@"; }

OUTPUT="$(mktemp)"
node scripts/push_receiver.mjs "$PORT" > "$OUTPUT" &
RECEIVER=$!
WAS_ENABLED="$(sql -c "select value from public.app_settings where key = 'push_enabled'")"
cleanup() {
  kill "$RECEIVER" || true
  rm -f "$OUTPUT"
  sql -c "delete from auth.users where id in ('$SENDER', '$READER')" \
      -c "update public.app_settings set value = $WAS_ENABLED where key = 'push_enabled'"
}
trap cleanup EXIT

# Waits for the given number of lines and prints the last one.
received() {
  for _ in $(seq 40); do
    if [[ "$(wc -l < "$OUTPUT")" -ge "$1" ]]; then
      sed -n "$1p" "$OUTPUT"
      return
    fi
    sleep 0.5
  done
  echo "ERROR: nothing arrived in 20 seconds" >&2
  sql -c "select 'answer: ' || coalesce(status_code::text, '') || ' ' || coalesce(content, error_msg, '')
            from net._http_response order by id desc limit 3" >&2
  exit 1
}

KEYS="$(received 1)"
sql -v secret="$SECRET" -v public_key="$(value PUSH_PUBLIC_KEY)" -v keys="$KEYS" \
  -v sender="$SENDER" -v reader="$READER" -v url="http://$HOST_IP:$PORT" >/dev/null <<'SQL'
begin;
delete from vault.secrets where name in ('send_push_url', 'send_push_secret', 'push_public_key');
select vault.create_secret('http://kong:8000/functions/v1/send-push', 'send_push_url');
select vault.create_secret(:'secret', 'send_push_secret');
select vault.create_secret(:'public_key', 'push_public_key');
update public.app_settings set value = 1 where key = 'push_enabled';
insert into auth.users (id, email_confirmed_at, raw_user_meta_data)
  select id, now(), jsonb_build_object('nickname', 'push_' || left(id::text, 8), 'avatar_key', 'default',
                                       'consents', '["adult","terms","privacy"]'::jsonb)
    from unnest(array[:'sender', :'reader']::uuid[]) as id;
-- Straight into the table: users can only give addresses of the browser makers.
insert into public.push_subscriptions (endpoint, user_id, p256dh, auth, locale)
  select :'url' || path, :'reader', :'keys'::jsonb ->> 'p256dh', :'keys'::jsonb ->> 'auth', 'hu'
    from unnest(array['/browser', '/gone']) as path;
commit;
SQL

sql -c "insert into public.messages (sender_id, receiver_id, content) values ('$SENDER', '$READER', 'secret words')"
ANSWER="$(received 2)"
EXPECTED="{\"signed\":true,\"title\":\"Új üzenet\",\"body\":\"push_${SENDER:0:8} üzenetet küldött.\",\"path\":\"/chat/$SENDER\",\"tag\":\"/chat/$SENDER\"}"
if [[ "$ANSWER" != "$EXPECTED" ]]; then
  echo "ERROR: expected $EXPECTED, got $ANSWER" >&2
  exit 1
fi

for _ in $(seq 20); do
  LEFT="$(sql -c "select string_agg(right(endpoint, 8), ',') from public.push_subscriptions where user_id = '$READER'")"
  [[ "$LEFT" == /browser ]] && { echo "check_push: PASS"; exit 0; }
  sleep 0.5
done
echo "ERROR: the browser that is gone is still subscribed: $LEFT" >&2
exit 1
