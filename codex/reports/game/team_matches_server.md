**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `team_matches_server`
* **Kapcsolódó canvas:** `canvases/game/team_matches_server.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/game/fill_canvas_team_matches_server.yaml`
* **Futás dátuma:** 2026-12-26
* **Branch / commit:** `claude/project-thread-sxq19o`
* **Fókusz terület:** DB

## 2) Scope
### 2.1 Cél
* Hetente egy meccs minden csapatnak: közös meccsek, egyéni tippek, a tippelők átlaga az eredmény.

### 2.2 Nem-cél (explicit)
* Csapatchat, képernyők, csapatok ranglistája.

## 3) Változások összefoglalója
* **DB:** hat tábla, három hívható függvény, két időzített parancs, négy beállítás; új XP-forrás (`team_match`).

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* Az összes SQL-teszt helyi PostgreSQL 16 ellen, pótolt Supabase-sémákkal: PASS. Valódi Supabase ellen a `CI - DB` futtatja.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Magyarázat | Ellenőrzés |
| --- | ---: | --- | --- | --- |
| #1 | PASS | `open_team_round` | A forduló a kapcsoló bekapcsolása után, a leírt időben és meccsekkel indul, hetente egyszer. | `team_matches_checks.sql` |
| #2 | PASS | `team_match_to_json` | Más tippje a kezdés előtt semelyik válaszban nem látszik. | `team_matches_checks.sql` |
| #3 | PASS | `team_points`, `team_opponent_points` | A csapat eredménye a tippelők átlaga, legalább hárommal osztva; pár nélkül is van ellenfél. | `team_matches_checks.sql` |
| #4 | PASS | `can_tip_for_team` | Csapatváltással nem lehet egy fordulóban két csapatnak tippelni. | `team_matches_checks.sql` |
| #5 | PASS | `finish_team_round` | Az XP egyszer jár, TippCoin nem mozog. | `team_matches_checks.sql` |

## 8) Advisory notes
* Kiinduló javaslat, szerveren módosítható: 5 meccs, 30 XP.
* A párosítás csak helyi tesztadattal próbált, valódi hétvégi meccsekkel még nem.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-26T22:46:19+00:00 → 2026-12-26T22:47:50+00:00 (91s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/game/team_matches_server.verify.log`
- git: `claude/project-thread-sxq19o@b379f29`
- módosított fájlok (git status): 13

**git diff --stat**

```text
 docs/core_logic/challenges.md             |  4 ++--
 docs/core_logic/teams.md                  | 20 +++++++++++++++++---
 docs/core_logic/xp_and_tasks.md           |  1 +
 docs/data_model/app_settings_table_doc.md |  3 +++
 docs/data_model/user_events_table_doc.md  |  2 +-
 docs/qa/db_checks.md                      |  2 ++
 6 files changed, 26 insertions(+), 6 deletions(-)
```

**git status --porcelain (preview)**

```text
 M docs/core_logic/challenges.md
 M docs/core_logic/teams.md
 M docs/core_logic/xp_and_tasks.md
 M docs/data_model/app_settings_table_doc.md
 M docs/data_model/user_events_table_doc.md
 M docs/qa/db_checks.md
?? canvases/game/team_matches_server.md
?? codex/codex_checklist/game/team_matches_server.md
?? codex/goals/canvases/game/fill_canvas_team_matches_server.yaml
?? codex/reports/game/team_matches_server.md
?? codex/reports/game/team_matches_server.verify.log
?? supabase/migrations/20261227110000_team_matches.sql
?? supabase/sql_checks/team_matches_checks.sql
```

<!-- AUTO_VERIFY_END -->
