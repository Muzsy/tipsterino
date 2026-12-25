#!/usr/bin/env bash
set -euo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"

"$DIR/flutter.sh" pub get
"$DIR/flutter.sh" analyze
# Tests that need a running Supabase stack are run by .github/workflows/ci_db.yml.
"$DIR/flutter.sh" test --exclude-tags live-supabase

echo "[DONE] app/ analyze + test OK"
