#!/usr/bin/env bash
# Nightly backup of the live copy on the server, started by cron. Run it from
# the folder of the copy. The files are encrypted for a key that is not on the
# server, see docs/setup/vps_supabase.md.
set -euo pipefail
umask 077

DIR="${BACKUP_DIR:-/var/backups/tipsterino}"
# An age public key (age1...). It only encrypts.
RECIPIENT_FILE="${BACKUP_RECIPIENT_FILE:-/srv/tipsterino/backup-recipient.txt}"
# The privacy notice promises at most 30 days.
KEEP_DAYS=28

[[ -s "$RECIPIENT_FILE" ]] || { echo "ERROR: $RECIPIENT_FILE is missing" >&2; exit 1; }
mkdir -p "$DIR"
NAME="tipsterino-$(date -u +%Y%m%dT%H%M%SZ)"
trap 'rm -f "$DIR/$NAME".*.part' EXIT

docker compose exec -T db pg_dump -U supabase_admin -d postgres -Fc \
  | age --encrypt --recipients-file "$RECIPIENT_FILE" > "$DIR/$NAME.dump.age.part"
# Without the keys in .env every app and every signed-in user would lose access
# on a new server.
tar -c .env .env.functions site-access.caddy \
  | age --encrypt --recipients-file "$RECIPIENT_FILE" > "$DIR/$NAME.config.age.part"
# The dump comes last: a backup is complete when it has one.
mv "$DIR/$NAME.config.age.part" "$DIR/$NAME.config.age"
mv "$DIR/$NAME.dump.age.part" "$DIR/$NAME.dump.age"

# Only after a good backup, so a broken one never removes the last good copy.
find "$DIR" -name 'tipsterino-*.age' -mtime "+$KEEP_DAYS" -delete
echo "Backup ready: $DIR/$NAME.dump.age"
