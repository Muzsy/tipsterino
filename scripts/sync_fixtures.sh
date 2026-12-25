#!/usr/bin/env bash
# Loads matches into the local stack the same way the schedule does: Vault
# settings, then the database calls the Edge Function. Also switches on the
# local schedule. With "results" it loads the results that open tickets wait for.
# Usage: ./scripts/sync_fixtures.sh [results]
set -euo pipefail

TASK="${1:-fixtures}"
if [[ "$TASK" != "fixtures" && "$TASK" != "results" ]]; then
  echo "Usage: $0 [results]" >&2
  exit 2
fi

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

ENV_FILE="supabase/functions/.env"
if [[ ! -f "$ENV_FILE" ]]; then
  echo "ERROR: $ENV_FILE is missing. Copy supabase/functions/.env.example, then restart the stack." >&2
  exit 1
fi
SECRET="$(sed -n 's/^FIXTURES_SYNC_SECRET=//p' "$ENV_FILE")"

# No default address: another project's database may be listening there.
DB_URL="$(supabase status --output json | python3 -c 'import json, sys; print(json.load(sys.stdin)["DB_URL"])')"

sql() {
  psql "$DB_URL" -v ON_ERROR_STOP=1 -qAt "$@"
}

# The database reaches the functions inside the Docker network.
sql -v secret="$SECRET" >/dev/null <<'SQL'
delete from vault.secrets where name in ('fixtures_sync_url', 'fixtures_sync_secret');
select vault.create_secret('http://kong:8000/functions/v1/sync-fixtures', 'fixtures_sync_url') is not null;
select vault.create_secret(:'secret', 'fixtures_sync_secret') is not null;
SQL

REQUEST_ID="$(sql -c 'select public.trigger_'"$TASK"'_sync()')"
if [[ -z "$REQUEST_ID" ]]; then
  echo "sync-fixtures ($TASK): no open ticket waits for a result"
  exit 0
fi
for _ in $(seq 60); do
  ANSWER="$(sql -c "select coalesce(status_code::text, 'failed') || ' ' || coalesce(content, error_msg, '')
                      from net._http_response where id = $REQUEST_ID")"
  if [[ -n "$ANSWER" ]]; then
    echo "sync-fixtures ($TASK): $ANSWER"
    [[ "$ANSWER" == 200\ * ]] && exit 0
    exit 1
  fi
  sleep 1
done

echo "ERROR: no answer from sync-fixtures within 60 seconds" >&2
exit 1
