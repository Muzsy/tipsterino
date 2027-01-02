#!/usr/bin/env bash
# Builds everything that https://tipsterino.hu serves into build/www: the app in
# the root, the legal pages in their own folders. See docs/setup/web_release.md
# With "teszt" it builds the test site instead; scripts/vps_release.sh uses this.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
export APP_ENV_FILE="${APP_ENV_FILE:-$ROOT/app/.env.production}"
case "${1:-eles}" in
  eles) APP_ENV=production SITE_URL="https://tipsterino.hu" SITE=site ;;
  # Missing details of the operator do not stop a test build.
  teszt) APP_ENV=teszt SITE_URL="https://teszt.tipsterino.hu" SITE=site-preview ;;
  *) echo "Usage: $0 [eles|teszt]" >&2; exit 2 ;;
esac

if [[ ! -f "$APP_ENV_FILE" ]]; then
  echo "Missing $APP_ENV_FILE, copy app/.env.production.example" >&2
  exit 1
fi
# shellcheck disable=SC1090
source "$APP_ENV_FILE"
for name in SUPABASE_URL SUPABASE_ANON_KEY; do
  if [[ -z "${!name:-}" ]]; then
    echo "Missing from $APP_ENV_FILE: $name" >&2
    exit 1
  fi
done

CONTACT_EMAIL=""
if [[ "$SITE" == site ]]; then
  "$ROOT/scripts/build_site.py"
  CONTACT_EMAIL="$(python3 -c 'import json, sys; print(json.load(open(sys.argv[1]))["CONTACT_EMAIL"])' "$ROOT/site/operator.json")"
else
  "$ROOT/scripts/build_site.py" --preview
fi

# The cached list of web plugins is not updated when a package is added: the
# new one would be missing from the website without any error.
rm -rf "$ROOT/app/.dart_tool/flutter_build"

# The last commit that changed the app. Open pages compare it with the one in
# version.json, and offer to reload when they differ.
RELEASE_ID="$(git -C "$ROOT" log -1 --format=%h -- app ':!app/test' scripts/build_web.sh)"

# Without the CDN, so that no visitor's browser contacts Google.
# Disable browser ImageDecoder so CPU-only Chrome (webGLVersion == -1) decodes
# WebP assets via full CanvasKit instead of drawing blank boxes.
"$ROOT/scripts/flutter.sh" build web --release \
  --no-web-resources-cdn --no-wasm-dry-run \
  --dart-define=BROWSER_IMAGE_DECODING_ENABLED=false \
  --dart-define=APP_ENV="$APP_ENV" \
  --dart-define=RELEASE_ID="$RELEASE_ID" \
  --dart-define=SENTRY_DSN="${SENTRY_DSN:-}" \
  --dart-define=TERMS_URL="$SITE_URL/aszf/" \
  --dart-define=TERMS_EN_URL="$SITE_URL/en/terms/" \
  --dart-define=PRIVACY_URL="$SITE_URL/adatkezeles/" \
  --dart-define=IMPRINT_URL="$SITE_URL/impresszum/" \
  --dart-define=CONTACT_EMAIL="$CONTACT_EMAIL"

WWW="$ROOT/build/www"
rm -rf "$WWW"
mkdir -p "$WWW"
cp -R "$ROOT/app/build/web/." "$ROOT/build/$SITE/." "$WWW/"
python3 - "$WWW/version.json" "$RELEASE_ID" <<'PY'
import json, sys
path, release = sys.argv[1:]
with open(path, encoding="utf-8") as file:
    version = json.load(file)
with open(path, "w", encoding="utf-8") as file:
    json.dump({**version, "release": release}, file)
PY
# Only the WebAssembly build of Flutter uses these, and .symbols are for debugging.
rm -f "$WWW"/canvaskit/{skwasm,wimp}* "$WWW"/.last_build_id
find "$WWW" -name '*.symbols' -delete

echo "[DONE] build/www"
