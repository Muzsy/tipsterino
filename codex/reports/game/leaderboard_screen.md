**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `leaderboard_screen`
* **Kapcsolódó canvas:** `canvases/game/leaderboard_screen.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/game/fill_canvas_leaderboard_screen.yaml`
* **Futás dátuma:** 2026-12-26
* **Branch / commit:** `claude/project-thread-mf3605`
* **Fókusz terület:** UI

## 2) Scope
### 2.1 Cél
* A heti, havi és összesített ranglista megjelenik az appban, mindenkire vagy csak a barátokra, és a főoldalon is látszik a heti élmezőny.

### 2.2 Nem-cél (explicit)
* csapatranglista, jutalom a helyezésért.

## 3) Változások összefoglalója
* Új menüpont: Ranglista (`/leaderboard`). Vendég is megnyithatja, barátok szerinti szűkítés nélkül.
* A saját sor kiemelt; ha nincs a listában, alatta külön látszik, és kiírja, hány szelvény hiányzik a helyezéshez.
* Főoldal: a hét első három helyezettje és a saját sor. Amíg senkinek nincs helyezése, a blokk nem látszik.
* Sorra koppintva a játékos profilja nyílik meg.
* A „Szelvényeim” menüpont neve „Szelvények”, mert öt menüponttal kis telefonon nem fért ki.
* A szabályok és a válasz: `docs/core_logic/leaderboard.md`.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* A képernyő képe mindkét kinézetben és módban, 320–1360 képpont szélesen átnézve.
* Valódi Supabase-zel nem próbált; a válasz szerkezete a migrációból való.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Ellenőrzés |
| --- | ---: | --- | --- |
| #1 Időszak és kör választható | PASS | `leaderboard_screen.dart` | `leaderboard_test.dart` |
| #2 Saját sor és hiányzó szelvények | PASS | `leaderboard_row.dart` | `leaderboard_test.dart` |
| #3 Vendég is látja | PASS | `app_router.dart` | `leaderboard_test.dart`, `guest_routing_shells_test.dart` |
| #4 Főoldali blokk | PASS | `weekly_leaderboard_block.dart` | `leaderboard_test.dart` |
| #5 Üres és hibás állapot | PASS | `leaderboard_screen.dart` | `leaderboard_test.dart` |

## 6) Lokalizáció
Új kulcsok magyarul és angolul: `leaderboard*`, `home_leaderboard*`.

## 8) Advisory notes
* A lista az első 100 helyezettet mutatja, ennyit ad a szerver.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-26T19:34:23+00:00 → 2026-12-26T19:35:42+00:00 (79s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/game/leaderboard_screen.verify.log`
- git: `claude/project-thread-mf3605@a54896c`
- módosított fájlok (git status): 23

**git status --porcelain (preview)**

```text
M  app/lib/l10n/app_en.arb
M  app/lib/l10n/app_hu.arb
M  app/lib/l10n/app_localizations.dart
M  app/lib/l10n/app_localizations_en.dart
M  app/lib/l10n/app_localizations_hu.dart
M  app/lib/src/app/router/app_router.dart
M  app/lib/src/app/router/app_shell.dart
M  app/lib/src/features/home/presentation/screens/home_screen.dart
A  app/lib/src/features/leaderboard/data/leaderboard_repository.dart
A  app/lib/src/features/leaderboard/domain/leaderboard.dart
A  app/lib/src/features/leaderboard/presentation/screens/leaderboard_screen.dart
A  app/lib/src/features/leaderboard/presentation/state/leaderboard_providers.dart
A  app/lib/src/features/leaderboard/presentation/widgets/leaderboard_row.dart
A  app/lib/src/features/leaderboard/presentation/widgets/weekly_leaderboard_block.dart
M  app/lib/src/shared/widgets/ranking_row.dart
A  app/test/support/fake_leaderboard_repository.dart
M  app/test/widget/guest_routing_shells_test.dart
A  app/test/widget/leaderboard_test.dart
A  canvases/game/leaderboard_screen.md
A  codex/codex_checklist/game/leaderboard_screen.md
A  codex/reports/game/leaderboard_screen.md
?? codex/goals/canvases/game/fill_canvas_leaderboard_screen.yaml
?? codex/reports/game/leaderboard_screen.verify.log
```

<!-- AUTO_VERIFY_END -->
