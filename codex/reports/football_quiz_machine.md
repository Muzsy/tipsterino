**PASS**

## Meta

- Task slug: `football_quiz_machine`
- Canvas: `canvases/football_quiz_machine.md`
- Goal: `codex/goals/canvases/fill_canvas_football_quiz_machine.yaml`
- Dátum: 2027-01-02
- Kiadott forrás: `main`, `2201df8`
- Fókusz: Focikvíz gép ellen, sorsolt erősség, hirtelen halál

## Scope

A Focikvíz kezdőképernyőjén elérhető a gép elleni játék külön kapcsoló és napi korlát mögött. A gép válaszait a szerver sorsolt erősség (`1–3`) és a kérdés nehézsége (`1–3`) alapján dönti el; döntetlennél öt kérdés után hirtelen halál következik legfeljebb 10 ráadáskérdésig.

## Változások

- Adatbázis: `20270102124500_football_quiz_machine.sql` és `football_quiz_machine_checks.sql`.
- Flutter: `football_quiz.dart`, `football_quiz_repository.dart`, `football_quiz_screen.dart`, `football_quiz_game_screen.dart`, `play_game.dart`, `play_game_tile.dart`.
- Lokalizáció és teszt: `app_en.arb`, `app_hu.arb`, generált lokalizációs fájlok, `football_quiz_test.dart`.
- Dokumentáció: `docs/core_logic/football_quiz.md`, `docs/data_model/app_settings_table_doc.md`.

## Verifikáció

- `./scripts/verify.sh --report codex/reports/football_quiz_machine.md` → PASS (`check.sh` exit kód `0`, 879 teszt zöld).
- SQL-ellenőrzések (`football_quiz_machine_checks.sql` és `football_quiz_challenges_checks.sql`): a migrációval együtt zöld visszagörgetett tranzakcióban, majd GitHub `CI - DB` workflow-ban is.
- GitHub CI a `2201df8` commiton: `CI` és `CI - DB` (mind az 5 job) zöld.
- `./scripts/vps_release.sh teszt` → `20270102T120522Z-2201df8` (`20270102124500_football_quiz_machine` migráció: `162 ms`), `football_quiz_machine_enabled = 1` bekapcsolva a tesztoldalon (`version.json` = `2201df8`, `teszt` és `alterward` `200 OK`).
- Chromium (`claude_teszt`, magyar felület, `390 × 790` és `320 × 790`): a `/football-quiz` oldalon a `Gép` kártya (`Mindig ráér`, `Játék`) túlcsordulás nélkül megjelenik; a végigjátszott meccs (`2/5` vs. `1/5`, `+5 XP`) lezárása, az eredményképernyő (`Nyertél a gép ellen!`) és a visszanézés (`A gép válasza: ...`) hiba nélkül működik.

## DoD → Evidence Matrix

| Pont | Bizonyíték |
| --- | --- |
| Adatbázis és SQL ellenőrzések | `20270102124500_football_quiz_machine.sql`, `football_quiz_machine_checks.sql`, `CI - DB` |
| Flutter felület, hirtelen halál és HU/EN | `football_quiz_screen.dart`, `football_quiz_game_screen.dart`, `football_quiz_test.dart` |
| Tesztoldali ellenőrzés | `20270102T120522Z-2201df8`, Chromium `390 × 790` és `320 × 790`, végigjátszott gép elleni meccs, 0 hiba |

## Advisory notes

—

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2027-01-02T12:48:15+01:00 → 2027-01-02T12:53:09+01:00 (294s)
- parancs: `./scripts/check.sh`
- log: `/home/muszy/projects/tipsterino-vps/codex/reports/football_quiz_machine.verify.log`
- git: `main@e82ae0b`
- módosított fájlok (git status): 21

**git diff --stat**

```text
 app/lib/l10n/app_en.arb                            |   24 +
 app/lib/l10n/app_hu.arb                            |   24 +
 app/lib/l10n/app_localizations.dart                |   85 +-
 app/lib/l10n/app_localizations_en.dart             | 1667 +++++++++-----------
 app/lib/l10n/app_localizations_hu.dart             | 1636 +++++++++----------
 .../data/football_quiz_repository.dart             |   11 +
 .../football_quiz/domain/football_quiz.dart        |   20 +-
 .../presentation/football_quiz_game_screen.dart    |   71 +-
 .../presentation/football_quiz_screen.dart         |   57 +-
 app/lib/src/features/play/domain/play_game.dart    |    3 +-
 .../play/presentation/widgets/play_game_tile.dart  |   16 +-
 app/test/widget/football_quiz_test.dart            |  137 ++
 docs/core_logic/football_quiz.md                   |    5 +-
 docs/data_model/app_settings_table_doc.md          |    2 +
 14 files changed, 1882 insertions(+), 1876 deletions(-)
```

**git status --porcelain (preview)**

```text
 M app/lib/l10n/app_en.arb
 M app/lib/l10n/app_hu.arb
 M app/lib/l10n/app_localizations.dart
 M app/lib/l10n/app_localizations_en.dart
 M app/lib/l10n/app_localizations_hu.dart
 M app/lib/src/features/football_quiz/data/football_quiz_repository.dart
 M app/lib/src/features/football_quiz/domain/football_quiz.dart
 M app/lib/src/features/football_quiz/presentation/football_quiz_game_screen.dart
 M app/lib/src/features/football_quiz/presentation/football_quiz_screen.dart
 M app/lib/src/features/play/domain/play_game.dart
 M app/lib/src/features/play/presentation/widgets/play_game_tile.dart
 M app/test/widget/football_quiz_test.dart
 M docs/core_logic/football_quiz.md
 M docs/data_model/app_settings_table_doc.md
?? canvases/football_quiz_machine.md
?? codex/codex_checklist/football_quiz_machine.md
?? codex/goals/canvases/fill_canvas_football_quiz_machine.yaml
?? codex/reports/football_quiz_machine.md
?? codex/reports/football_quiz_machine.verify.log
?? supabase/migrations/20270102124500_football_quiz_machine.sql
?? supabase/sql_checks/football_quiz_machine_checks.sql
```

<!-- AUTO_VERIFY_END -->
