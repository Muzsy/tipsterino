**PASS**

## Meta

- Task slug: `football_quiz_duel_ui`
- Canvas: `canvases/football_quiz_duel_ui.md`
- Goal: `codex/goals/canvases/fill_canvas_football_quiz_duel_ui.yaml`
- Dátum: 2027-01-02
- Kiadott forrás: `main`, `14fd323`
- Fókusz: Focikvíz párbaj UI a többi gyors játék mintájára

## Scope

Élő eredményjelző, kérdésenkénti azonnali visszajelzés, hirtelen halál átvezető képernyő és ünnepélyes eredményképernyő (`PenaltyFigures`, dobogó, konfetti, visszavágó, összecsukható kérdésvisszanézés).

## Változások

- Adatbázis: `20270102132000_football_quiz_live_turns.sql` és `football_quiz_machine_checks.sql`.
- Flutter: `football_quiz.dart`, `football_quiz_board.dart`, `football_quiz_end.dart`, `football_quiz_game_screen.dart`.
- Lokalizáció, teszt, dokumentáció: `app_en.arb`, `app_hu.arb`, generált lokalizációs fájlok, `football_quiz_test.dart`, `docs/core_logic/football_quiz.md`.

## Verifikáció

- `./scripts/verify.sh --report codex/reports/football_quiz_duel_ui.md` → PASS (`check.sh` exit kód `0`, 879 teszt zöld).
- GitHub CI a `14fd323` commiton: `CI` és `CI - DB` (mind az 5 job) zöld.
- `./scripts/vps_release.sh teszt` → `20270102T134521Z-14fd323` (`20270102132000_football_quiz_live_turns` migráció: `219 ms`, `version.json` = `14fd323`, `teszt` és `alterward` `200 OK`).
- Chromium (`claude_teszt`, magyar felület, `390 × 790` és `320 × 790`): a felső élő eredményjelző (`Te` vs. `Gép`, körönkénti zöld/piros pipák, `0–0` → `0–1` → `2–5`), a kérdésenkénti azonnali visszajelzés (helyes/hibás színkiemelés, `Gép` jelvény a gép tippjén, magyarázat, `Következő kérdés` gomb), valamint a figurás eredményképernyő (`Visszavágó`, `Másik ellenfél`, összecsukott `Kérdések visszanézése (5)`) görgetés, hiba és vízszintes túlcsordulás nélkül működik.

## DoD → Evidence Matrix

| Pont | Bizonyíték |
| --- | --- |
| Élő eredményjelző és körönkénti visszajelzés | `football_quiz_board.dart`, `football_quiz_game_screen.dart`, `20270102132000_football_quiz_live_turns.sql` |
| Ráadás átvezető és ünnepélyes eredményképernyő | `football_quiz_end.dart`, `football_quiz_test.dart` |
| Tesztoldali ellenőrzés | `20270102T134521Z-14fd323`, Chromium `390 × 790` és `320 × 790`, végigjátszott meccs, 0 hiba |

## Advisory notes

—

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2027-01-02T13:17:35+01:00 → 2027-01-02T13:22:31+01:00 (296s)
- parancs: `./scripts/check.sh`
- log: `/home/muszy/projects/tipsterino-vps/codex/reports/football_quiz_duel_ui.verify.log`
- git: `main@7449c44`
- módosított fájlok (git status): 17

**git diff --stat**

```text
 app/lib/l10n/app_en.arb                            |  12 +
 app/lib/l10n/app_hu.arb                            |  12 +
 app/lib/l10n/app_localizations.dart                |  30 +
 app/lib/l10n/app_localizations_en.dart             |  17 +
 app/lib/l10n/app_localizations_hu.dart             |  17 +
 .../football_quiz/domain/football_quiz.dart        |  24 +
 .../presentation/football_quiz_game_screen.dart    | 724 +++++++++++++++------
 app/test/widget/football_quiz_test.dart            |  80 ++-
 docs/core_logic/football_quiz.md                   |   2 +-
 .../sql_checks/football_quiz_machine_checks.sql    |  11 +-
 10 files changed, 724 insertions(+), 205 deletions(-)
```

**git status --porcelain (preview)**

```text
 M app/lib/l10n/app_en.arb
 M app/lib/l10n/app_hu.arb
 M app/lib/l10n/app_localizations.dart
 M app/lib/l10n/app_localizations_en.dart
 M app/lib/l10n/app_localizations_hu.dart
 M app/lib/src/features/football_quiz/domain/football_quiz.dart
 M app/lib/src/features/football_quiz/presentation/football_quiz_game_screen.dart
 M app/test/widget/football_quiz_test.dart
 M docs/core_logic/football_quiz.md
 M supabase/sql_checks/football_quiz_machine_checks.sql
?? app/lib/src/features/football_quiz/presentation/widgets/
?? canvases/football_quiz_duel_ui.md
?? codex/codex_checklist/football_quiz_duel_ui.md
?? codex/goals/canvases/fill_canvas_football_quiz_duel_ui.yaml
?? codex/reports/football_quiz_duel_ui.md
?? codex/reports/football_quiz_duel_ui.verify.log
?? supabase/migrations/20270102132000_football_quiz_live_turns.sql
```

<!-- AUTO_VERIFY_END -->
