#!/usr/bin/env bash
# Makes a browser that has given the password of the test site remember it in a
# cookie: an iPhone forgets the password itself when it closes an app opened from
# the home screen. Run it in the folder of the copy; install.sh and
# vps_release.sh do that. Prints "changed" if the web container needs a restart.
# With --renew every browser has to give the password again.
set -euo pipefail

FILE=site-access.caddy
HASH="$(sed -nE 's/^[[:space:]]*teszt[[:space:]]+(\$[^[:space:]]+)$/\1/p' "$FILE")"
# The live site has no password.
[[ -n "$HASH" ]] || exit 0
if [[ "${1:-}" != --renew ]] && grep -q site_access "$FILE"; then exit 0; fi

TOKEN="$(openssl rand -hex 32)"
trap 'rm -f "$FILE.new"' EXIT
# Only somebody who was let in may get the cookie: the "order" line of
# tipsterino.Caddyfile puts header after basic_auth. It is sent again with every
# page, so it does not expire for a regular visitor.
cat > "$FILE.new" <<CADDY
# Written by site-access.sh
header X-Robots-Tag noindex
@unknown not header_regexp Cookie "(^|;\s*)__Host-site_access=$TOKEN(;|$)"
basic_auth @unknown {
	teszt $HASH
}
@page header Accept *text/html*
header @page +Set-Cookie "__Host-site_access=$TOKEN; Path=/; Max-Age=31536000; Secure; HttpOnly; SameSite=Lax"
CADDY
chmod 644 "$FILE.new"
mv "$FILE.new" "$FILE"
echo changed
