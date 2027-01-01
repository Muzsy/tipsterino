**PASS**

## Meta

- Task slug: `football_quiz_distractors`
- Canvas: `canvases/football_quiz_distractors.md`
- Goal: `codex/goals/canvases/fill_canvas_football_quiz_distractors.yaml`
- Dátum: 2027-01-02
- Kiindulás: `main`, `53db2b1`
- Fókusz: DB, Docs

## Scope

Mind az 58 kérdés szerkesztési átnézése, eredményválaszok és a csapatokra utaló angol megfogalmazások javítása. A játékszabályok és a felület változtatása kívül esik a feladaton.

## Változások

- Adatbázis: `supabase/migrations/20270101232000_football_quiz_distractors.sql`, `supabase/sql_checks/football_quiz_distractors_checks.sql`.
- Dokumentáció és QA: `docs/core_logic/football_quiz.md`, `canvases/football_quiz_distractors.md`, `codex/goals/canvases/fill_canvas_football_quiz_distractors.yaml`, `codex/codex_checklist/football_quiz_distractors.md`, `codex/reports/football_quiz_distractors.md`, `codex/reports/football_quiz_distractors.verify.log`.

## Verifikáció

- `./scripts/verify.sh --report codex/reports/football_quiz_distractors.md` → PASS, 874 Flutter-teszt.
- A három Focikvíz SQL szerződésteszt tiszta, izolált Supabase adatbázison átment. Mind a 78 SQL szerződésteszt és a párhuzamos terhelési ellenőrzés átment ugyanott. Egy visszagörgetett próbában a migráció megőrizte a szerkesztett csapat- és eredménykérdést.
- A VPS tesztpéldányán az `apply_migrations.sh` egy migrációt futtatott. A `football_quiz_distractors_checks.sql` ott is átment. 14 eredménykérdés és 44 élő, évjárathoz kötött csapatkérdés ellenőrzött. A kiszolgált webes build `2033835`.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2027-01-02T00:11:06+01:00 → 2027-01-02T00:15:09+01:00 (243s)
- parancs: `./scripts/check.sh`
- log: `/home/muszy/projects/tipsterino-vps/codex/reports/football_quiz_distractors.verify.log`
- git: `main@53db2b1`
- módosított fájlok (git status): 8

**git diff --stat**

```text
 docs/core_logic/football_quiz.md | 7 +++++++
 1 file changed, 7 insertions(+)
```

**git status --porcelain (preview)**

```text
 M docs/core_logic/football_quiz.md
?? canvases/football_quiz_distractors.md
?? codex/codex_checklist/football_quiz_distractors.md
?? codex/goals/canvases/fill_canvas_football_quiz_distractors.yaml
?? codex/reports/football_quiz_distractors.md
?? codex/reports/football_quiz_distractors.verify.log
?? supabase/migrations/20270101232000_football_quiz_distractors.sql
?? supabase/sql_checks/football_quiz_distractors_checks.sql
```

<!-- AUTO_VERIFY_END -->

## DoD → Evidence Matrix

| Pont | Bizonyíték |
| --- | --- |
| 58 kérdés átnézve, 14 eredménykérdésben kapcsolódó alternatívák | `supabase/migrations/20270101232000_football_quiz_distractors.sql`, `supabase/sql_checks/football_quiz_distractors_checks.sql` |
| Az angol szövegben 28 árulkodó csapatnév javítva | Ugyanott, a második adatfrissítés. |
| Tesztoldali frissítés az alkalmazás új kiadása nélkül | A tesztpéldány célzott adatfrissítése és változatlan webes buildazonosító. |

## Advisory notes

—
