#!/usr/bin/env bash
# Prepares one copy of the stack on the server, as root. It downloads nothing
# but the pinned Supabase files, creates the keys and writes .env; it starts
# nothing. It never touches a copy that already exists.
# Usage: ./install.sh teszt|eles      Setup: docs/setup/vps_supabase.md
set -euo pipefail
umask 077

SUPABASE_REF="self-hosted/v0.8.7"
SUPABASE_COMMIT="9a003b4ac08434d9b2cdce9d024ebf3785f653ca"
EDGE_NETWORK="tipsterino_edge"
EDGE_SUBNET="${EDGE_SUBNET:-172.31.77.0/24}"
BASE="${TIPSTERINO_BASE:-/srv/tipsterino}"
HERE="$(cd "$(dirname "$0")" && pwd)"

COPY="${1:-}"
case "$COPY" in
  teszt)
    SITE_DOMAIN=teszt.tipsterino.hu API_DOMAIN=api-teszt.tipsterino.hu
    API_PORT=18000 FUNCTIONS_MEMORY=512m
    ;;
  eles)
    SITE_DOMAIN=tipsterino.hu API_DOMAIN=api.tipsterino.hu
    API_PORT=18001 FUNCTIONS_MEMORY=1g
    ;;
  *)
    echo "Usage: $0 teszt|eles" >&2
    exit 2
    ;;
esac
SLICE="tipsterino-$COPY.slice"
TARGET="$BASE/$COPY"

fail() { echo "ERROR: $*" >&2; exit 1; }
for tool in docker git openssl python3 systemctl; do
  command -v "$tool" >/dev/null || fail "$tool is missing"
done
[[ ! -e "$TARGET" ]] || fail "$TARGET already exists"
[[ "$(docker info --format '{{.CgroupDriver}}')" == systemd ]] || fail "the limits need Docker's systemd cgroup driver"
if ss -Hltn "sport = :$API_PORT" | grep -q .; then
  fail "port $API_PORT is in use"
fi

# Without this file Docker would create the slice too, but without limits.
if [[ "${TIPSTERINO_SKIP_SLICE:-}" != 1 ]]; then
  install -m 644 "$HERE/systemd/$SLICE" "/etc/systemd/system/$SLICE"
  systemctl daemon-reload
fi

if docker network inspect "$EDGE_NETWORK" >/dev/null 2>&1; then
  EDGE_SUBNET="$(docker network inspect "$EDGE_NETWORK" --format '{{(index .IPAM.Config 0).Subnet}}')"
else
  docker network create --internal --subnet "$EDGE_SUBNET" "$EDGE_NETWORK" >/dev/null
fi

# The same files the official setup.sh would copy, but it would also install
# packages and download the images of services that we do not run.
install -d -m 711 "$BASE"
STAGE="$(mktemp -d "$BASE/.install.XXXXXX")"
trap 'rm -rf "$STAGE"' EXIT
git -c advice.detachedHead=false clone --quiet --filter=blob:none --no-checkout --depth=1 \
  --branch "$SUPABASE_REF" https://github.com/supabase/supabase "$STAGE/source"
[[ "$(git -C "$STAGE/source" rev-parse HEAD)" == "$SUPABASE_COMMIT" ]] || fail "$SUPABASE_REF is not the reviewed commit"
git -C "$STAGE/source" sparse-checkout init --cone
git -C "$STAGE/source" sparse-checkout set docker
git -C "$STAGE/source" checkout --quiet
mv "$STAGE/source/docker" "$STAGE/stack"
cd "$STAGE/stack"
# The containers do not run as root and have to read the mounted files.
chmod -R u=rwX,go=rX .
printf '# Written by install.sh, read by update.sh.\nref=%s\n' "$SUPABASE_REF" > .supabase-version

cp .env.example .env
# Both print the keys.
sh utils/generate-keys.sh --update-env >/dev/null
sh utils/add-new-auth-keys.sh --update-env >/dev/null
rm -f .env.old docker-compose.yml.old

set_env() {
  grep -v "^$1=" .env > .env.new || true
  printf '%s=%s\n' "$1" "$2" >> .env.new
  mv .env.new .env
}
set_env COMPOSE_PROJECT_NAME "tipsterino-$COPY"
set_env COMPOSE_FILE docker-compose.yml:docker-compose.tipsterino.yml
set_env TIPSTERINO_SLICE "$SLICE"
set_env EDGE_SUBNET "$EDGE_SUBNET"
set_env SITE_DOMAIN "$SITE_DOMAIN"
set_env PROXY_DOMAIN "$API_DOMAIN"
set_env API_GW_HTTP_PORT "$API_PORT"
set_env FUNCTIONS_MEMORY_LIMIT "$FUNCTIONS_MEMORY"
set_env SUPABASE_PUBLIC_URL "https://$API_DOMAIN"
set_env API_EXTERNAL_URL "https://$API_DOMAIN/auth/v1"
set_env SITE_URL "https://$SITE_DOMAIN"
APP=io.tipsterino://auth-callback/auth/callback
WEB="https://$SITE_DOMAIN/auth/callback"
set_env ADDITIONAL_REDIRECT_URLS "$APP,$APP/reset,$WEB,$WEB/reset"
set_env STUDIO_DEFAULT_ORGANIZATION Tipsterino
set_env STUDIO_DEFAULT_PROJECT "$COPY"
set_env OPENAI_API_KEY ""
set_env SMTP_HOST smtp.forpsi.com
set_env SMTP_PORT 587
set_env SMTP_USER noreply@tipsterino.hu
set_env SMTP_ADMIN_EMAIL noreply@tipsterino.hu
set_env SMTP_SENDER_NAME Tipsterino
# Filled in by hand on the server.
set_env SMTP_PASS ""
# Until the mailbox exists, sign-up on the test copy works without an email.
[[ "$COPY" == teszt ]] && set_env ENABLE_EMAIL_AUTOCONFIRM true

{
  [[ "$COPY" == teszt ]] && echo "API_FOOTBALL_SAMPLE=true"
  [[ "$COPY" == eles ]] && echo "API_FOOTBALL_KEY="
  echo "FIXTURES_SYNC_SECRET=$(openssl rand -hex 24)"
} > .env.functions

# The test site asks for a password. Only its hash is kept here.
if [[ "$COPY" == teszt ]]; then
  SITE_PASSWORD="$(openssl rand -hex 8)"
  HASH="$(printf '%s\n' "$SITE_PASSWORD" | docker run --rm -i caddy:2.10.2 caddy hash-password)"
  printf 'basic_auth {\n\tteszt %s\n}\n' "$HASH" > site-access.caddy
  "$HERE/site-access.sh" >/dev/null
  printf 'teszt\n%s\n' "$SITE_PASSWORD" > .site-password
else
  : > site-access.caddy
fi

cp "$HERE/docker-compose.tipsterino.yml" "$HERE/tipsterino.Caddyfile" "$HERE/backup.sh" "$HERE/old-logs.sh" "$HERE/site-access.sh" "$HERE/site-password.html" .
mkdir -p www/releases/empty email-templates
ln -s releases/empty www/current
echo 'Hamarosan.' > www/releases/empty/index.html
chmod 755 www www/releases www/releases/empty email-templates
chmod 644 docker-compose.tipsterino.yml tipsterino.Caddyfile site-access.caddy site-password.html www/releases/empty/index.html
chmod 600 .env .env.functions
docker compose config --quiet

chmod 711 "$STAGE/stack"
mv "$STAGE/stack" "$TARGET"
echo "Ready: $TARGET (nothing is running yet)"
