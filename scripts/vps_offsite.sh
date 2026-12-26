#!/usr/bin/env bash
# Copies the encrypted backups of the live copy to this machine and restores the
# newest one into a throwaway database. Runs daily on the operator's machine,
# which has the private key; the server cannot read its own backups.
# Setup: docs/setup/vps_supabase.md
set -euo pipefail
umask 077

HOST="${TIPSTERINO_HOST:?Set TIPSTERINO_HOST to the SSH name of the server}"
IDENTITY="${TIPSTERINO_BACKUP_IDENTITY:?Set TIPSTERINO_BACKUP_IDENTITY to the age key file}"
REMOTE_DIR="${BACKUP_DIR:-/var/backups/tipsterino}"
LOCAL_DIR="${TIPSTERINO_OFFSITE_DIR:-$HOME/.local/share/tipsterino/backups}"
IMAGE="supabase/postgres:17.6.1.136"
NAME="tipsterino-restore-check-$$"
# The privacy notice promises at most 30 days, here too.
KEEP_DAYS=28
MAX_AGE_HOURS=36

TMP="$(mktemp -d)"
trap 'code=$?; docker rm -f "$NAME" >/dev/null 2>&1 || true; rm -rf "$TMP"
  if [[ $code != 0 ]] && command -v notify-send >/dev/null; then
    notify-send -u critical "Tipsterino" "A külső mentés vagy az ellenőrzése nem sikerült." || true
  fi' EXIT

mkdir -p "$LOCAL_DIR"
# Old copies go even if the server is out of reach.
find "$LOCAL_DIR" -name 'tipsterino-*.age' -mtime "+$KEEP_DAYS" -delete
rsync -rt -e 'ssh -o BatchMode=yes' --include 'tipsterino-*.age' --exclude '*' "$HOST:$REMOTE_DIR/" "$LOCAL_DIR/"

newest="$(find "$LOCAL_DIR" -name 'tipsterino-*.dump.age' | sort | tail -1)"
[[ -n "$newest" ]] || { echo "ERROR: there is no backup" >&2; exit 1; }
if [[ -z "$(find "$newest" -mmin "-$((MAX_AGE_HOURS * 60))")" ]]; then
  echo "ERROR: the newest backup is older than $MAX_AGE_HOURS hours: $newest" >&2
  exit 1
fi

age --decrypt --identity "$IDENTITY" "${newest%.dump.age}.config.age" | tar -t >/dev/null

docker run -d --name "$NAME" --network none -e POSTGRES_PASSWORD="$(openssl rand -hex 16)" "$IMAGE" >/dev/null
sql() { docker exec -i "$NAME" psql -h 127.0.0.1 -U supabase_admin -v ON_ERROR_STOP=1 -qAt "$@"; }
for _ in $(seq 60); do
  # The image restarts the database once while it prepares itself.
  docker exec "$NAME" pg_isready -q -h 127.0.0.1 -U supabase_admin && break
  sleep 1
done
# On a server the first start of the stack creates these roles.
sql -d postgres -c 'create role supabase_realtime_admin' -c 'create role supabase_functions_admin' </dev/null
# The same steps as on a new server, see "Visszaállítás" in the documentation.
sql -d template1 -c 'drop database postgres with (force)' </dev/null
age --decrypt --identity "$IDENTITY" "$newest" > "$TMP/dump"
chmod 755 "$TMP" && chmod 644 "$TMP/dump"
docker cp -q "$TMP/dump" "$NAME:/tmp/dump"
docker exec "$NAME" pg_restore -h 127.0.0.1 -U supabase_admin -d template1 --create --exit-on-error /tmp/dump
sql -d postgres -c "select format('Restored: %s users, %s migrations, %s tables',
  (select count(*) from auth.users), (select count(*) from supabase_migrations.schema_migrations),
  (select count(*) from pg_tables where schemaname = 'public'))" </dev/null
echo "[DONE] $(basename "$newest")"
