**PASS**

## Meta

- Task slug: `football_quiz_export`
- Canvas: `canvases/football_quiz_export.md`
- Goal: `codex/goals/canvases/fill_canvas_football_quiz_export.yaml`
- Dátum: 2027-01-02
- Kiindulás: `main`, `9eb8443`
- Fókusz: DB, Flutter, lokalizáció

## Scope

Adminisztrátori kérdésbank-letöltés egy JSON-fájlba. A fájl a meglévő import mezőit használja. Az import és a játék szabályainak változtatása kívül esik a feladaton.

## Változások

- Flutter: `football_quiz_repository.dart`, `football_quiz_import_tab.dart`, `question_bank_file_native.dart`, `question_bank_file_web.dart`, `football_quiz_test.dart`.
- Lokalizáció: `app_en.arb`, `app_hu.arb`, `app_localizations.dart`, `app_localizations_en.dart`, `app_localizations_hu.dart`.
- Adatbázis: `supabase/migrations/20270102073500_football_quiz_export.sql`, `supabase/sql_checks/football_quiz_export_checks.sql`.
- Dokumentáció és QA: `docs/core_logic/football_quiz.md`, `canvases/football_quiz_export.md`, `codex/goals/canvases/fill_canvas_football_quiz_export.yaml`, `codex/codex_checklist/football_quiz_export.md`, `codex/reports/football_quiz_export.md`, `codex/reports/football_quiz_export.verify.log`.

## Verifikáció

- `./scripts/verify.sh --report codex/reports/football_quiz_export.md` → PASS, 874 Flutter-teszt.
- Az izolált Supabase adatbázison mind a 80 SQL szerződésteszt és a párhuzamos terhelési ellenőrzés átment. A célzott SQL teszt ellenőrizte a szerepköröket, az inaktív kérdés exportját, az évjáratot és a veszteségmentes visszaimportot.

- `TIPSTERINO_HOST=<teszt VPS alias> ./scripts/vps_release.sh teszt` → `20270102T073855Z-8d6fb0b`.
- A célzott SQL teszt a teszt VPS-en is átment. Chromiumban a játékos fiókja 403 választ kapott. Admin jogosultsággal az Admin → Focikvíz gomb letöltötte a `football-quiz-questions.json` fájlt. A JSON 58 kérdése két nyelven, négy válaszlehetőséggel szerepelt. A próba ideiglenes fiókja törölve.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2027-01-02T08:34:15+01:00 → 2027-01-02T08:38:51+01:00 (276s)
- parancs: `./scripts/check.sh`
- log: `/home/muszy/projects/tipsterino-vps/codex/reports/football_quiz_export.verify.log`
- git: `main@9eb8443`
- módosított fájlok (git status): 3

**git status --porcelain (preview)**

```text
?? codex/codex_checklist/football_quiz_export.md
?? codex/reports/football_quiz_export.md
?? codex/reports/football_quiz_export.verify.log
```

<!-- AUTO_VERIFY_END -->

## DoD → Evidence Matrix

| Pont | Bizonyíték |
| --- | --- |
| Letölthető UTF-8 JSON az admin fülön | `football_quiz_import_tab.dart`, `question_bank_file_web.dart` |
| Adminisztrátori jogosultság és importtal egyező formátum | `20270102073500_football_quiz_export.sql`, `football_quiz_export_checks.sql` |
| Tesztoldali letöltés | `https://teszt.tipsterino.hu/version.json` → `8d6fb0b`. Az adminból Chromiumban letöltött fájl tartalma ellenőrizve. |

## Advisory notes

—
