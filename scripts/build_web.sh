#!/usr/bin/env bash
# Builds everything that https://tipsterino.hu serves into build/www: the app in
# the root, the legal pages in their own folders. See docs/setup/web_release.md
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
export APP_ENV_FILE="$ROOT/app/.env.production"
SITE_URL="https://tipsterino.hu"

if [[ ! -f "$APP_ENV_FILE" ]]; then
  echo "Missing app/.env.production, copy app/.env.production.example" >&2
  exit 1
fi
# shellcheck disable=SC1090
source "$APP_ENV_FILE"
for name in SUPABASE_URL SUPABASE_ANON_KEY; do
  if [[ -z "${!name:-}" ]]; then
    echo "Missing from app/.env.production: $name" >&2
    exit 1
  fi
done

"$ROOT/scripts/build_site.py"
CONTACT_EMAIL="$(python3 -c 'import json, sys; print(json.load(open(sys.argv[1]))["CONTACT_EMAIL"])' "$ROOT/site/operator.json")"

# Without the CDN, so that no visitor's browser contacts Google.
"$ROOT/scripts/flutter.sh" build web --release \
  --no-web-resources-cdn --no-wasm-dry-run \
  --dart-define=APP_ENV=production \
  --dart-define=SENTRY_DSN="${SENTRY_DSN:-}" \
  --dart-define=TERMS_URL="$SITE_URL/aszf/" \
  --dart-define=PRIVACY_URL="$SITE_URL/adatkezeles/" \
  --dart-define=IMPRINT_URL="$SITE_URL/impresszum/" \
  --dart-define=CONTACT_EMAIL="$CONTACT_EMAIL"

WWW="$ROOT/build/www"
rm -rf "$WWW"
mkdir -p "$WWW"
cp -R "$ROOT/app/build/web/." "$ROOT/build/site/." "$WWW/"
# Only the WebAssembly build of Flutter uses these, and .symbols are for debugging.
rm -f "$WWW"/canvaskit/{skwasm,wimp}* "$WWW"/.last_build_id
find "$WWW" -name '*.symbols' -delete

echo "[DONE] build/www"
