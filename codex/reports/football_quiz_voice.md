**PASS**

## Meta

- Task slug: `football_quiz_voice`
- Canvas: `canvases/football_quiz_voice.md`
- Goal: `codex/goals/canvases/fill_canvas_football_quiz_voice.yaml`
- Dátum: 2027-01-02
- Kiindulás: `main`, `b864812`
- Fókusz: DB, lokalizáció

## Scope

Mind az 58 indító kérdés rövid, játékos magyar és angol megfogalmazást kap. A válaszok, magyarázatok és játékszabályok módosítása kívül esik a feladaton.

## Változások

- Adatbázis: `supabase/migrations/20270101235000_football_quiz_voice.sql`, `supabase/sql_checks/football_quiz_voice_checks.sql`.
- Dokumentáció és QA: `canvases/football_quiz_voice.md`, `codex/goals/canvases/fill_canvas_football_quiz_voice.yaml`, `codex/codex_checklist/football_quiz_voice.md`, `codex/reports/football_quiz_voice.md`, `codex/reports/football_quiz_voice.verify.log`.

## Verifikáció

- `./scripts/verify.sh --report codex/reports/football_quiz_voice.md` → PASS, 874 Flutter-teszt.
- A négy Focikvíz SQL szerződésteszt tiszta, izolált Supabase adatbázison átment. Mind a 79 SQL szerződésteszt és a párhuzamos terhelési ellenőrzés átment ugyanott.
- A VPS tesztpéldányán az `apply_migrations.sh` egy migrációt futtatott. A szöveg- és válaszminőségi ellenőrzés ott is átment. Mind az 58 magyar és angol kérdésszöveg egyezik az ellenőrzött csomaggal. A szövegeken kívüli kérdésadatok egyeztek a kiadás előtti állapottal. A kiszolgált webes build `2033835`.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2027-01-02T00:52:12+01:00 → 2027-01-02T00:56:18+01:00 (246s)
- parancs: `./scripts/check.sh`
- log: `/home/muszy/projects/tipsterino-vps/codex/reports/football_quiz_voice.verify.log`
- git: `main@b864812`
- módosított fájlok (git status): 7

**git status --porcelain (preview)**

```text
?? canvases/football_quiz_voice.md
?? codex/codex_checklist/football_quiz_voice.md
?? codex/goals/canvases/fill_canvas_football_quiz_voice.yaml
?? codex/reports/football_quiz_voice.md
?? codex/reports/football_quiz_voice.verify.log
?? supabase/migrations/20270101235000_football_quiz_voice.sql
?? supabase/sql_checks/football_quiz_voice_checks.sql
```

<!-- AUTO_VERIFY_END -->

## DoD → Evidence Matrix

| Pont | Bizonyíték |
| --- | --- |
| 58 kérdés új magyar és angol szövege | `supabase/migrations/20270101235000_football_quiz_voice.sql` |
| Egyező kérdéstípus, helyes válasz és eredményértelmezés | `supabase/sql_checks/football_quiz_voice_checks.sql` és a meglévő Focikvíz SQL-ellenőrzések |
| Kizárólag a kérdésszöveg frissítése a tesztoldalon | Célzott adatfrissítés. A szövegeken kívüli kérdésadatok ellenőrzőösszege kiadás előtt és után egyezett. |

## Advisory notes

—
