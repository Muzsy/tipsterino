**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `level_progress_and_sheets`
* **Kapcsolódó canvas:** `canvases/game/level_progress_and_sheets.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/game/fill_canvas_level_progress_and_sheets.yaml`
* **Futás dátuma:** 2026-12-29
* **Branch / commit:** `claude/project-thread-6viv9n`
* **Fókusz terület:** App

## 2) Scope
### 2.1 Cél
* A játékos a profilján és a Szintjutalmak ablakban látja, hány XP-je van és mennyi kell még a következő szintig. Az alulról feljövő ablakok böngészőben is könnyen bezárhatók.

### 2.2 Nem-cél (explicit)
* A szintek, az XP-értékek és a kezdőlapi profilkártya módosítása.

## 3) Változások összefoglalója
* **App:** új `LevelProgress` a profilon és a saját szintjutalmaknál.
* **App:** új `showAppSheet()` a szintjutalmaknál, az avatarnál és a megjelenésnél.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* Kirajzolt képernyőkép: mind a hat kinézet telefonos méretben, a Matricás széles ablakban is.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Magyarázat | Ellenőrzés |
| --- | ---: | --- | --- | --- |
| #1 | PASS | `LevelProgress` | A profilon és a saját Szintjutalmak ablakban látszik az összes XP és a szintlépésig hiányzó XP. | `profile_screens_test.dart`, `level_rewards_test.dart` |
| #2 | PASS | `LevelChip`, `ProfileScreen` | Más játékos XP-je nem látszik. | `profile_screens_test.dart`, `level_rewards_test.dart` |
| #3 | PASS | `showAppSheet()` | A címes ablakokban van bezárás gomb, és az ablakon kívül bárhová, a menüre kattintva is bezárulnak. | `profile_screens_test.dart`, `level_rewards_test.dart` |

## 8) Advisory notes
* Valódi böngészőben és szerverrel még nem próbált.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-29T09:25:22+00:00 → 2026-12-29T09:28:34+00:00 (192s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/game/level_progress_and_sheets.verify.log`
- git: `claude/project-thread-6viv9n@052cc66`
- módosított fájlok (git status): 16

**git diff --stat**

```text
 .../presentation/screens/profile_screen.dart       | 11 ++++++-
 .../presentation/widgets/avatar_picker.dart        | 32 ++++++-------------
 .../profile/presentation/widgets/level_chip.dart   |  9 ++++--
 .../presentation/widgets/level_rewards_sheet.dart  | 29 ++++++++++-------
 .../profile/presentation/widgets/look_editor.dart  |  9 +++---
 app/test/widget/level_rewards_test.dart            | 36 +++++++++++++++++++++
 app/test/widget/profile_screens_test.dart          | 37 ++++++++++++++++++++++
 docs/architect/style_guide.md                      |  1 +
 docs/core_logic/xp_and_tasks.md                    |  1 +
 9 files changed, 123 insertions(+), 42 deletions(-)
```

**git status --porcelain (preview)**

```text
 M app/lib/src/features/profile/presentation/screens/profile_screen.dart
 M app/lib/src/features/profile/presentation/widgets/avatar_picker.dart
 M app/lib/src/features/profile/presentation/widgets/level_chip.dart
 M app/lib/src/features/profile/presentation/widgets/level_rewards_sheet.dart
 M app/lib/src/features/profile/presentation/widgets/look_editor.dart
 M app/test/widget/level_rewards_test.dart
 M app/test/widget/profile_screens_test.dart
 M docs/architect/style_guide.md
 M docs/core_logic/xp_and_tasks.md
?? app/lib/src/features/tasks/presentation/widgets/level_progress.dart
?? app/lib/src/shared/widgets/app_sheet.dart
?? canvases/game/level_progress_and_sheets.md
?? codex/codex_checklist/game/level_progress_and_sheets.md
?? codex/goals/canvases/game/fill_canvas_level_progress_and_sheets.yaml
?? codex/reports/game/level_progress_and_sheets.md
?? codex/reports/game/level_progress_and_sheets.verify.log
```

<!-- AUTO_VERIFY_END -->
