#!/usr/bin/env bash
# Format, lint, type check and unit tests of the Edge Functions. Needs Deno.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"

for config in "$ROOT"/supabase/functions/*/deno.json; do
  cd "$(dirname "$config")"
  deno fmt --check
  deno lint
  deno check ./*.ts
  deno test
done
