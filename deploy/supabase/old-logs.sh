#!/usr/bin/env bash
# Deletes the container logs of one copy before they are a year old, as the
# privacy notice promises. Docker only limits their size, and a container keeps
# its log until it is replaced, so this replaces the containers that are older
# than the limit. Started by cron, see docs/setup/vps_supabase.md.
# Usage: ./old-logs.sh [days] [service...]
set -euo pipefail
cd "$(dirname "$0")"
DAYS="${1:-330}"; shift || true
limit="$(date -d "$DAYS days ago" +%s)"
old=()
for service in $(docker compose ps -a --services "$@"); do
  id="$(docker compose ps -aq "$service")"
  created="$(date -d "$(docker inspect -f '{{.Created}}' "$id")" +%s)"
  if (( created <= limit )); then old+=("$service"); fi
done
[[ ${#old[@]} -gt 0 ]] || { echo "No container is older than $DAYS days"; exit 0; }
docker compose up -d --no-deps --force-recreate --wait "${old[@]}" </dev/null
echo "Replaced, with an empty log: ${old[*]}"
