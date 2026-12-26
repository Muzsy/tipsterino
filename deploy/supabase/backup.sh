#!/usr/bin/env bash
# Nightly database backup on the server, started by cron. Run it from the folder
# of the Supabase stack. Setup: docs/setup/vps_supabase.md
set -euo pipefail
umask 077

DIR="${BACKUP_DIR:-/var/backups/tipsterino}"
# The privacy notice promises at most 30 days.
KEEP_DAYS=28

mkdir -p "$DIR"
FILE="$DIR/tipsterino-$(date -u +%Y%m%dT%H%M%SZ).dump"
trap 'rm -f "$FILE.part"' EXIT

docker compose exec -T db pg_dump -U supabase_admin -d postgres -Fc > "$FILE.part"
mv "$FILE.part" "$FILE"

# Only after a good backup, so a broken one never removes the last good copy.
find "$DIR" -name 'tipsterino-*.dump' -mtime "+$KEEP_DAYS" -delete
echo "Backup ready: $FILE"
