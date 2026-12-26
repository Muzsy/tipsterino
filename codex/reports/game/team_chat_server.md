**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `team_chat_server`
* **Kapcsolódó canvas:** `canvases/game/team_chat_server.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/game/fill_canvas_team_chat_server.yaml`
* **Futás dátuma:** 2026-12-26
* **Branch / commit:** `claude/project-thread-sxq19o`
* **Fókusz terület:** DB

## 2) Scope
### 2.1 Cél
* A csapat tagjai egymásnak írhatnak, és a chatben látják, mi történt a csapattal.

### 2.2 Nem-cél (explicit)
* Képernyők, push értesítés, képküldés.

## 3) Változások összefoglalója
* **DB:** `team_messages`, öt hívható függvény, eseményüzenetek; a jelentés két új célt kap.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* Az összes SQL-teszt helyi PostgreSQL 16 ellen, pótolt Supabase-sémákkal: PASS. Valódi Supabase ellen a `CI - DB` futtatja.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Magyarázat | Ellenőrzés |
| --- | ---: | --- | --- | --- |
| #1 | PASS | `visible_team_messages` | Csak a mostani tag olvas és ír, a csatlakozása óta írt üzeneteket látja. | `team_chat_checks.sql` |
| #2 | PASS | oszlopszintű jog az `id` és `team_id` oszlopra | A tábla közvetlenül nem adja ki az üzenetek szövegét. | `team_chat_checks.sql` |
| #3 | PASS | `visible_team_messages` | Letiltott pár nem látja egymás üzeneteit. | `team_chat_checks.sql` |
| #4 | PASS | `report_content`, `delete_team_message` | Az üzenet és a csapatnév jelenthető, a kapitány törölhet üzenetet. | `team_chat_checks.sql` |
| #5 | PASS | `team_*_tell_*` triggerek | A forduló, a meccsek és a végeredmény megjelenik a chatben. | `team_chat_checks.sql` |

## 8) Advisory notes
* Az élő jelzés valódi realtime szolgáltatással még nem próbált; ha kimarad, a képernyő a megnyitáskor akkor is frissül.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-26T22:50:47+00:00 → 2026-12-26T22:52:09+00:00 (82s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/game/team_chat_server.verify.log`
- git: `claude/project-thread-sxq19o@0027e24`
- módosított fájlok (git status): 10

**git diff --stat**

```text
 docs/core_logic/teams.md                  | 14 +++++++++++++-
 docs/data_model/blocks_and_reports_doc.md |  4 ++--
 docs/qa/db_checks.md                      |  2 ++
 3 files changed, 17 insertions(+), 3 deletions(-)
```

**git status --porcelain (preview)**

```text
 M docs/core_logic/teams.md
 M docs/data_model/blocks_and_reports_doc.md
 M docs/qa/db_checks.md
?? canvases/game/team_chat_server.md
?? codex/codex_checklist/game/team_chat_server.md
?? codex/goals/canvases/game/fill_canvas_team_chat_server.yaml
?? codex/reports/game/team_chat_server.md
?? codex/reports/game/team_chat_server.verify.log
?? supabase/migrations/20261227120000_team_chat.sql
?? supabase/sql_checks/team_chat_checks.sql
```

<!-- AUTO_VERIFY_END -->
