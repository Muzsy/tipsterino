#!/usr/bin/env bash
# Applies the files of ./migrations that the database does not have yet. The
# release runs it on the server, and the rehearsal on a restored backup.
# Usage, with the command that opens the database: apply_migrations.sh psql ...
set -euo pipefail

sql() { "${PSQL[@]}" -v ON_ERROR_STOP=1 -qAt "$@"; }
PSQL=("$@")

# The same table that "supabase db push" keeps. Every file is one transaction:
# a faulty one leaves nothing behind and stops the run.
sql <<'SQL'
set client_min_messages = warning;
create schema if not exists supabase_migrations;
create table if not exists supabase_migrations.schema_migrations
  (version text primary key, statements text[], name text);
SQL
# This script itself may be on stdin, so no command may read from it.
applied="$(sql -c 'select version from supabase_migrations.schema_migrations' </dev/null)"
count=0
for file in migrations/*.sql; do
  name="$(basename "$file" .sql)"
  version="${name%%_*}"
  [[ "$version" =~ ^[0-9]+$ ]] || { echo "ERROR: bad file name $file" >&2; exit 1; }
  grep -qx "$version" <<< "$applied" && continue
  echo "$name"
  started="$(date +%s%N)"
  {
    cat "$file"
    printf "\ninsert into supabase_migrations.schema_migrations (version, name) values ('%s', '%s');\n" \
      "$version" "${name#*_}"
  } | sql --single-transaction >/dev/null
  echo "  $((($(date +%s%N) - started) / 1000000)) ms"
  count=$((count + 1))
done
echo "New migrations: $count"
