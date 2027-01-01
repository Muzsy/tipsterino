**PASS**

## Meta

- Task slug: `football_quiz`
- Canvas: `canvases/football_quiz.md`
- Goal: `codex/goals/canvases/fill_canvas_football_quiz.yaml`
- Dátum: 2027-01-01
- Kiindulás: `main`, `5529013`. Tesztkiadás: `2033835`.
- Fókusz: Mixed

## Scope

Ötkérdéses, kétnyelvű Focikvíz és adminisztrátori kötegelt feltöltés, tesztoldali kiadással. A párbaj, időlimit és éles bekapcsolás külön feladat.

## Változások

- Flutter: `app/lib/src/features/football_quiz/`, `app/lib/src/features/play/presentation/widgets/new_game_posters.dart`, `app/lib/src/app/router/app_router.dart`, `app/lib/src/app/router/app_shell.dart`.
- Admin: `app/lib/src/features/admin/presentation/widgets/football_quiz_import_tab.dart`, `app/lib/src/features/admin/presentation/screens/admin_screen.dart`.
- Lokalizáció: `app/lib/l10n/app_en.arb`, `app/lib/l10n/app_hu.arb`, `app/lib/l10n/app_localizations.dart`, `app/lib/l10n/app_localizations_en.dart`, `app/lib/l10n/app_localizations_hu.dart`.
- Adatbázis: `supabase/migrations/20270101221000_football_quiz.sql`, `supabase/sql_checks/football_quiz_checks.sql`.
- QA és használat: `app/test/widget/football_quiz_test.dart`, `docs/core_logic/football_quiz.md`, `canvases/football_quiz.md`, `codex/goals/canvases/fill_canvas_football_quiz.yaml`, `codex/codex_checklist/football_quiz.md`, `codex/reports/football_quiz.md`, `codex/reports/football_quiz.verify.log`.

## Verifikáció

- `./scripts/verify.sh --report codex/reports/football_quiz.md` → PASS, 874 Flutter-teszt.
- Az izolált Supabase adatbázison 76 SQL szerződésteszt és a párhuzamos adatbázis-ellenőrzés átment.
- A VPS tesztpéldányán a `football_quiz_checks.sql` átment. Aktiválás után 58 kérdés, kapcsolóérték 1.
- `TIPSTERINO_HOST=<teszt VPS alias> ./scripts/vps_release.sh teszt` → `20270101T222741Z-2033835`.
- Chromium a tesztoldalon, magyarul és angolul: a Játék fül plakátjától öt válaszon át az eredményig. Telefonméreten vizuálisan ellenőrizve a menükijelölés és a válaszok kontrasztja. A próba ideiglenes fiókja törölve.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2027-01-01T23:27:22+01:00 → 2027-01-01T23:31:29+01:00 (247s)
- parancs: `./scripts/check.sh`
- log: `/home/muszy/projects/tipsterino-vps/codex/reports/football_quiz.verify.log`
- git: `main@2033835`
- módosított fájlok (git status): 3

**git status --porcelain (preview)**

```text
?? codex/codex_checklist/football_quiz.md
?? codex/reports/football_quiz.md
?? codex/reports/football_quiz.verify.log
```

<!-- AUTO_VERIFY_END -->

## DoD → Evidence Matrix

| Pont | Bizonyíték |
| --- | --- |
| Kapcsolható, kétnyelvű Focikvíz a gyors játékok között | `new_game_posters.dart:48`, `new_game_posters.dart:153`, `football_quiz_poster.dart:9` |
| Öt kérdés, négy opció, magyarázat, pontszám és még nem látott kérdések előnyben | `football_quiz_screen.dart:13`, `football_quiz_checks.sql` |
| Adminisztrátori, atomikus import és a korábbi körök megőrzése | `football_quiz_import_tab.dart:10`, `20270101221000_football_quiz.sql:109`, `football_quiz_checks.sql` |
| A szerver védi a választ és alkalmazza a kapcsolót | `20270101221000_football_quiz.sql:140`, `20270101221000_football_quiz.sql:187`, `football_quiz_checks.sql` |
| Tesztoldali kiadás és ellenőrzés | `https://teszt.tipsterino.hu/version.json` → `2033835`. Teljes böngészős kör HU és EN nyelven. |

## Advisory notes

—
