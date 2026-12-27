#!/usr/bin/env bash
# Adds the keys of the notifications to the settings of the Edge Functions. Does
# nothing if they are there: with new keys every browser would have to subscribe
# again. See docs/core_logic/push.md
# Usage: ./scripts/push_keys.sh <env file> [address of the site]
set -euo pipefail

FILE="${1:?Usage: $0 <env file> [address of the site]}"
SITE="${2:-https://localhost}"

[[ -f "$FILE" ]] || { echo "ERROR: $FILE is missing" >&2; exit 1; }
if grep -q '^PUSH_PRIVATE_KEY=.' "$FILE"; then
  exit 0
fi

base64url() { openssl base64 -A | tr '+/' '-_' | tr -d '='; }
# The key in the shortest standard form (RFC 5915): the 32 bytes of the private
# key start at the 8th byte, the 65 of the public one are at the end.
KEY="$(openssl ecparam -name prime256v1 -genkey -noout -outform DER | openssl base64 -A)"
PRIVATE="$(openssl base64 -d -A <<< "$KEY" | tail -c +8 | head -c 32 | base64url)"
PUBLIC="$(openssl base64 -d -A <<< "$KEY" | tail -c 65 | base64url)"
[[ ${#PRIVATE} == 43 && ${#PUBLIC} == 87 ]] || { echo "ERROR: unexpected key from openssl" >&2; exit 1; }

# On its own line even if the file does not end with one.
[[ -z "$(tail -c 1 "$FILE")" ]] || echo >> "$FILE"
cat >> "$FILE" <<ENV
PUSH_PUBLIC_KEY=$PUBLIC
PUSH_PRIVATE_KEY=$PRIVATE
PUSH_SUBJECT=$SITE
SEND_PUSH_SECRET=$(openssl rand -hex 24)
ENV
echo "Push keys added to $FILE"
