**PASS**

## Meta

- Task slug: `football_quiz_team_options`
- Canvas: `canvases/football_quiz_team_options.md`
- Goal: `codex/goals/canvases/fill_canvas_football_quiz_team_options.yaml`
- Dátum: 2027-01-01
- Kiindulás: `main`, `8f25a8c`
- Fókusz: DB, Docs

## Scope

Korhoz és tornához illő válaszlehetőségek, tartós ellenőrzés és tesztoldali adatfrissítés. A meglévő körök és a pontszámot kérő feladványok módosítása kívül esik a feladaton.

## Változások

- Adatbázis: `supabase/migrations/20270101224000_football_quiz_team_options.sql`, `supabase/sql_checks/football_quiz_team_options_checks.sql`.
- Dokumentáció és QA: `docs/core_logic/football_quiz.md`, `canvases/football_quiz_team_options.md`, `codex/goals/canvases/fill_canvas_football_quiz_team_options.yaml`, `codex/codex_checklist/football_quiz_team_options.md`, `codex/reports/football_quiz_team_options.md`, `codex/reports/football_quiz_team_options.verify.log`.

## Verifikáció

- `./scripts/verify.sh --report codex/reports/football_quiz_team_options.md` → PASS, 874 Flutter-teszt.
- A fókuszált `football_quiz_checks.sql` és `football_quiz_team_options_checks.sql` tiszta, izolált Supabase adatbázison átment. Mind a 77 SQL szerződésteszt és a párhuzamos terhelési ellenőrzés átment ugyanott.
- A VPS tesztpéldányán az `apply_migrations.sh` egy migrációt futtatott. A `football_quiz_team_options_checks.sql` ott is átment. 44 csapatkérdés kapcsolódik ellenőrzött évjárathoz. A webes build azonosítója továbbra is `2033835`.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2027-01-02T00:01:53+01:00 → 2027-01-02T00:05:55+01:00 (242s)
- parancs: `./scripts/check.sh`
- log: `/home/muszy/projects/tipsterino-vps/codex/reports/football_quiz_team_options.verify.log`
- git: `main@8f25a8c`
- módosított fájlok (git status): 8

**git diff --stat**

```text
 docs/core_logic/football_quiz.md | 13 +++++++++++--
 1 file changed, 11 insertions(+), 2 deletions(-)
```

**git status --porcelain (preview)**

```text
 M docs/core_logic/football_quiz.md
?? canvases/football_quiz_team_options.md
?? codex/codex_checklist/football_quiz_team_options.md
?? codex/goals/canvases/fill_canvas_football_quiz_team_options.yaml
?? codex/reports/football_quiz_team_options.md
?? codex/reports/football_quiz_team_options.verify.log
?? supabase/migrations/20270101224000_football_quiz_team_options.sql
?? supabase/sql_checks/football_quiz_team_options_checks.sql
```

<!-- AUTO_VERIFY_END -->

## DoD → Evidence Matrix

| Pont | Bizonyíték |
| --- | --- |
| Torna szerinti csapatválaszok | `supabase/migrations/20270101224000_football_quiz_team_options.sql` |
| Egyező évjárat és kétnyelvű csapatsorrend | `supabase/sql_checks/football_quiz_team_options_checks.sql` |
| Tesztoldali adatfrissítés, az eredeti körök megőrzése | Egy célzott migráció a tesztoldalon. A módosítás csak a kérdésbank tábláit és az adminimport függvényét érinti. |

## Advisory notes

—
