**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `leaderboard_server`
* **Kapcsolódó canvas:** `canvases/game/leaderboard_server.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/game/fill_canvas_leaderboard_server.yaml`
* **Futás dátuma:** 2026-12-26
* **Branch / commit:** `claude/project-thread-gbrfsd`
* **Fókusz terület:** DB

## 2) Scope
### 2.1 Cél
* A ranglista szerveroldala.

### 2.2 Nem-cél (explicit)
* Képernyő, csapatranglista, jutalom.

## 3) Változások összefoglalója
* **DB:** `period_bounds`, `rank_users`, `get_leaderboard`, egy index a `tickets` táblán.
* **Teszt:** `leaderboard_checks.sql`.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* Az összes SQL-teszt helyi PostgreSQL 16 ellen, pótolt Supabase-sémákkal: PASS. Valódi Supabase ellen a `CI - DB` futtatja.
* Mérés 3000 felhasználóval és 150 000 szelvénnyel: az összesített lista 0,13 s.

## 5) DoD → Evidence Matrix
Migráció: `supabase/migrations/20261226200000_leaderboard.sql`. SQL-teszt: `supabase/sql_checks/leaderboard_checks.sql`.

| DoD pont | Státusz | Bizonyíték | Magyarázat | Ellenőrzés |
| --- | ---: | --- | --- | --- |
| #1 Egyező összegek | PASS | `rank_users` | A teszt a `ticket_stats` értékével is összeveti. | SQL-teszt |
| #2 Sorrend, holtverseny, minimum | PASS | `rank_users` | `rank()`, a minimum az `app_settings` táblából. | SQL-teszt |
| #3 Magyar idő | PASS | `period_bounds` | Hétfő éjfél, 25 órás nap, márciusi óraátállítás. | SQL-teszt |
| #4 Láthatóság | PASS | `get_leaderboard` | `public_profiles` nézet és `profile_visibility.rank`. | SQL-teszt |
| #5 Saját sor, nincs egyenleg | PASS | `get_leaderboard` | 105 fővel próbálva. | SQL-teszt |

## 8) Advisory notes
* A lista minden hívásnál frissen számolódik. Ha a felhasználók száma ezt lassúvá teszi, a leírás 15 perces késést enged, tehát gyorsítótárazható.
* A felfüggesztett felhasználó kizárása akkor készül el, amikor a felfüggesztés.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-26T19:02:20+00:00 → 2026-12-26T19:04:15+00:00 (115s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/game/leaderboard_server.verify.log`
- git: `claude/project-thread-gbrfsd@f6383f7`
- módosított fájlok (git status): 9

**git diff --stat**

```text
 docs/data_model/profile_stats_doc.md | 2 +-
 docs/qa/db_checks.md                 | 3 +++
 2 files changed, 4 insertions(+), 1 deletion(-)
```

**git status --porcelain (preview)**

```text
 M docs/data_model/profile_stats_doc.md
 M docs/qa/db_checks.md
?? canvases/game/
?? codex/codex_checklist/game/
?? codex/goals/canvases/game/
?? codex/reports/game/
?? docs/core_logic/leaderboard.md
?? supabase/migrations/20261226200000_leaderboard.sql
?? supabase/sql_checks/leaderboard_checks.sql
```

<!-- AUTO_VERIFY_END -->
