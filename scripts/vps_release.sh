#!/usr/bin/env bash
# Releases the checked-out commit to one copy on the server, in this order:
# database, services, Edge Functions, website. Runs on the developer's machine.
# Usage: ./scripts/vps_release.sh teszt|eles
#        ./scripts/vps_release.sh teszt|eles --previous-web   # undo the website
# Setup: docs/setup/vps_supabase.md
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
# A name from ~/.ssh/config. The address of the server does not belong in git.
HOST="${TIPSTERINO_HOST:?Set TIPSTERINO_HOST to the SSH name of the server}"
BASE="${TIPSTERINO_BASE:-/srv/tipsterino}"

COPY="${1:-}"
case "$COPY" in
  teszt | eles) ;;
  *) echo "Usage: $0 teszt|eles [--previous-web]" >&2; exit 2 ;;
esac
DIR="$BASE/$COPY"

fail() { echo "ERROR: $*" >&2; exit 1; }
# The script on stdin runs in the folder of the copy.
remote() { ssh -o BatchMode=yes "$HOST" "cd '$DIR' && bash -euo pipefail -s -- $*"; }

if [[ "${2:-}" == --previous-web ]]; then
  remote <<'SH'
cd www
previous="$(cat releases/.previous 2>/dev/null)"
[[ -n "$previous" && -d "releases/$previous" ]] || { echo "ERROR: no previous website" >&2; exit 1; }
readlink current | xargs basename > releases/.previous.new
ln -sfn "releases/$previous" current.new
mv -T current.new current
mv releases/.previous.new releases/.previous
echo "Website: $previous"
SH
  exit 0
fi

[[ -z "$(git status --porcelain)" ]] || fail "there are uncommitted changes"
COMMIT="$(git rev-parse HEAD)"
git fetch --quiet origin main
git merge-base --is-ancestor "$COMMIT" origin/main || fail "$COMMIT is not on main"

if [[ "$COPY" == eles ]]; then
  # The live copy gets only what already runs on the test site.
  tested="$(remote <<< "readlink '$BASE/teszt/www/current' || true")"
  [[ "$tested" == *-"${COMMIT:0:7}" ]] ||
    fail "the test site runs ${tested##*/}, not ${COMMIT:0:7}. Release it there first: $0 teszt"
  # The rehearsal needs these; better to know before the build.
  [[ -r "${TIPSTERINO_BACKUP_IDENTITY:-}" ]] || fail "set TIPSTERINO_BACKUP_IDENTITY to the age key file"
  docker info >/dev/null 2>&1 || fail "Docker is not running on this machine"
fi

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# Everything that can fail without touching the server comes first.
echo "== Website build"
umask 077
ANON_KEY="$(remote <<< "sed -n 's/^ANON_KEY=//p' .env")"
API_DOMAIN="$(remote <<< "sed -n 's/^PROXY_DOMAIN=//p' .env")"
[[ -n "$ANON_KEY" && -n "$API_DOMAIN" ]] || fail "no $COPY copy on the server"
printf 'SUPABASE_URL=https://%s\nSUPABASE_ANON_KEY=%s\nSENTRY_DSN=%s\n' \
  "$API_DOMAIN" "$ANON_KEY" "${SENTRY_DSN:-}" > "$TMP/env"
APP_ENV_FILE="$TMP/env" ./scripts/build_web.sh "$COPY"
umask 022

if [[ "$COPY" == eles ]]; then
  echo "== Backup"
  remote <<< './backup.sh'
  # A copy without any migration has nothing to lose yet.
  has_migrations="$(remote <<< "docker compose exec -T db psql -U postgres -d postgres -qAt \
    -c \"select to_regclass('supabase_migrations.schema_migrations') is not null\" </dev/null")"
  if [[ "$has_migrations" == t ]]; then
    echo "== Rehearsal on a copy of the backup"
    ./scripts/vps_offsite.sh --rehearse
  fi
fi

echo "== Database"
rsync -rt --delete --chmod=D700,F600 supabase/migrations/ "$HOST:$DIR/migrations/"
remote docker compose exec -T db psql -U postgres -d postgres < scripts/apply_migrations.sh
if [[ "$COPY" == eles ]]; then
  remote <<< "docker compose exec -T db psql -U postgres -d postgres -v ON_ERROR_STOP=1 -qAt >/dev/null <<'SQL'
$(< scripts/live_schedule.sql)
SQL"
fi

echo "== Services"
changed="$(
  set -e # Not inherited here: a failed upload has to stop the release.
  rsync -rcti --chmod=F644 deploy/supabase/docker-compose.tipsterino.yml \
    deploy/supabase/tipsterino.Caddyfile deploy/supabase/site-password.html "$HOST:$DIR/"
  rsync -rcti --chmod=F755 deploy/supabase/backup.sh deploy/supabase/old-logs.sh \
    deploy/supabase/site-access.sh "$HOST:$DIR/"
  rsync -rcti --delete --chmod=D755,F644 supabase/templates/ "$HOST:$DIR/email-templates/"
)"
access="$(remote <<< './site-access.sh')"
# Files with only a new date do not count.
if [[ "$access" == changed ]] || grep -qE '^(<f(\+|c)|\*deleting)' <<< "$changed"; then
  # The restart is for the mounted files: a new Caddyfile or email text does
  # not make Compose recreate the container.
  remote <<'SH'
docker compose up -d --wait </dev/null
docker compose restart web auth
SH
fi

echo "== Edge Functions"
for name in sync-fixtures send-push billing; do
  rsync -rt --delete --chmod=D755,F644 --exclude '*_test.ts' \
    "supabase/functions/$name/" "$HOST:$DIR/volumes/functions/$name/"
done
# Only the first time: with new keys every browser would have to subscribe again.
SITE_DOMAIN="$(remote <<< "sed -n 's/^SITE_DOMAIN=//p' .env")"
[[ -n "$SITE_DOMAIN" ]] || fail "SITE_DOMAIN is missing from .env"
remote .env.functions "https://$SITE_DOMAIN" < scripts/push_keys.sh
remote "https://$SITE_DOMAIN" <<'SH'
# On its own line even if the file does not end with one.
[[ -z "$(tail -c 1 .env.functions)" ]] || echo >> .env.functions
grep -q '^SITE_URL=.' .env.functions || echo "SITE_URL=$1" >> .env.functions
grep -q '^BILLING_SECRET=.' .env.functions || echo "BILLING_SECRET=$(openssl rand -hex 24)" >> .env.functions
SH
remote <<'SH'
# Only "up" picks up a changed .env.functions, and only the restart new code.
docker compose up -d --wait functions </dev/null
docker compose restart functions
# The database starts the functions and needs their addresses and secrets.
value() { sed -n "s/^$1=//p" .env.functions; }
docker compose exec -T db psql -U postgres -d postgres -v ON_ERROR_STOP=1 -qAt >/dev/null <<SQL
begin;
delete from vault.secrets where name in
  ('fixtures_sync_url', 'fixtures_sync_secret', 'send_push_url', 'send_push_secret', 'push_public_key',
   'billing_url', 'billing_secret');
select vault.create_secret('http://api-gw:8000/functions/v1/sync-fixtures', 'fixtures_sync_url') is not null;
select vault.create_secret('$(value FIXTURES_SYNC_SECRET)', 'fixtures_sync_secret') is not null;
select vault.create_secret('http://api-gw:8000/functions/v1/send-push', 'send_push_url') is not null;
select vault.create_secret('$(value SEND_PUSH_SECRET)', 'send_push_secret') is not null;
select vault.create_secret('$(value PUSH_PUBLIC_KEY)', 'push_public_key') is not null;
select vault.create_secret('http://api-gw:8000/functions/v1/billing', 'billing_url') is not null;
select vault.create_secret('$(value BILLING_SECRET)', 'billing_secret') is not null;
commit;
SQL
SH

echo "== Website"
RELEASE="$(date -u +%Y%m%dT%H%M%SZ)-${COMMIT:0:7}"
rsync -rt --chmod=D755,F644 build/www/ "$HOST:$DIR/www/releases/$RELEASE/"
remote "$RELEASE" <<'SH'
cd www
readlink current | xargs basename > releases/.previous
ln -sfn "releases/$1" current.new
mv -T current.new current
# The current one, the previous one and one more.
ls -1d releases/2* | sort -r | tail -n +4 | while read -r old; do
  [[ "$old" == "releases/$(cat releases/.previous)" ]] || rm -rf "$old"
done
SH
echo "[DONE] $COPY: $RELEASE"
