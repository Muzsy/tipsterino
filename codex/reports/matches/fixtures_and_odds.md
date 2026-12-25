**PASS_WITH_NOTES**

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-25T12:47:29+00:00 → 2026-12-25T12:48:08+00:00 (39s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/matches/fixtures_and_odds.verify.log`
- git: `claude/project-thread-a9lti9@6e5f50f`
- módosított fájlok (git status): 11

**git diff --stat**

```text
 .github/workflows/ci.yml                                | 17 +++++++++++++++++
 .github/workflows/ci_db.yml                             | 13 +++++++++++++
 .../matches/presentation/screens/matches_screen.dart    |  3 ++-
 docs/qa/db_checks.md                                    |  7 +++++--
 4 files changed, 37 insertions(+), 3 deletions(-)
```

**git status --porcelain (preview)**

```text
 M .github/workflows/ci.yml
 M .github/workflows/ci_db.yml
 M app/lib/src/features/matches/presentation/screens/matches_screen.dart
 M docs/qa/db_checks.md
?? canvases/matches/
?? codex/goals/canvases/matches/
?? codex/reports/matches/
?? docs/data_model/fixtures_and_odds_table_doc.md
?? docs/setup/fixtures_sync.md
?? scripts/check_functions.sh
?? scripts/sync_fixtures.sh
```

<!-- AUTO_VERIFY_END -->
