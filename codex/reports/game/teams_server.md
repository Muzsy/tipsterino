**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `teams_server`
* **Kapcsolódó canvas:** `canvases/game/teams_server.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/game/fill_canvas_teams_server.yaml`
* **Futás dátuma:** 2026-12-26
* **Branch / commit:** `claude/project-thread-sxq19o`
* **Fókusz terület:** DB

## 2) Scope
### 2.1 Cél
* Csapat alapítása, meghívó, kilépés és a kapitány jogai, egy alapból kikapcsolt kapcsoló mögött.

### 2.2 Nem-cél (explicit)
* Heti csapatmeccs, csapatchat, képernyők.

## 3) Változások összefoglalója
* **DB:** `teams`, `team_members`, csapatkód az `invites` táblában, kilenc hívható függvény, naponta futó kapitánycsere.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* Az összes SQL-teszt helyi PostgreSQL 16 ellen, pótolt Supabase-sémákkal: PASS. Valódi Supabase ellen a `CI - DB` futtatja.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Magyarázat | Ellenőrzés |
| --- | ---: | --- | --- | --- |
| #1 | PASS | `team_caller` | Kikapcsolva semmilyen csapatfüggvény nem működik, és ez az alapállapot. | `teams_checks.sql` |
| #2 | PASS | `team_members_one_team_ux`, `join_team_by_code` | Egy felhasználó egyszerre egy csapat tagja, a csapat nem lép túl a legnagyobb létszámon. | `teams_checks.sql` |
| #3 | PASS | `tidy_team`, `replace_idle_captains` | Csak a kapitány kezeli a csapatot, és mindig van kapitány. | `teams_checks.sql` |
| #4 | PASS | `find_team_invite` | Letiltott és eltávolított felhasználó a link alapján nem jut be, és nem tudja meg az okát. | `teams_checks.sql` |
| #5 | PASS | `request_from_inviter` | A barátmeghívó változatlan. | `invites_checks.sql` |

## 8) Advisory notes
* Kiinduló javaslat, szerveren módosítható: legfeljebb 10 tag, 14 nap tétlenség.
* A bekapcsolás előtt a jogi szövegeket is módosítani kell, Ákos jóváhagyásával.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-26T22:39:07+00:00 → 2026-12-26T22:41:18+00:00 (131s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/game/teams_server.verify.log`
- git: `claude/project-thread-sxq19o@eb6c718`
- módosított fájlok (git status): 12

**git diff --stat**

```text
 docs/core_logic/invites.md                | 4 ++--
 docs/data_model/app_settings_table_doc.md | 2 ++
 docs/data_model/user_events_table_doc.md  | 1 +
 docs/qa/db_checks.md                      | 3 +++
 4 files changed, 8 insertions(+), 2 deletions(-)
```

**git status --porcelain (preview)**

```text
 M docs/core_logic/invites.md
 M docs/data_model/app_settings_table_doc.md
 M docs/data_model/user_events_table_doc.md
 M docs/qa/db_checks.md
?? canvases/game/teams_server.md
?? codex/codex_checklist/game/teams_server.md
?? codex/goals/canvases/game/fill_canvas_teams_server.yaml
?? codex/reports/game/teams_server.md
?? codex/reports/game/teams_server.verify.log
?? docs/core_logic/teams.md
?? supabase/migrations/20261227100000_teams.sql
?? supabase/sql_checks/teams_checks.sql
```

<!-- AUTO_VERIFY_END -->
