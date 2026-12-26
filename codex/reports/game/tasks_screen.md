**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `tasks_screen`
* **Kapcsolódó canvas:** `canvases/game/tasks_screen.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/game/fill_canvas_tasks_screen.yaml`
* **Futás dátuma:** 2026-12-26
* **Branch / commit:** `claude/project-thread-mf3605`
* **Fókusz terület:** UI

## 2) Scope
### 2.1 Cél
* A napi és heti feladatok, az XP és a szint megjelennek az appban.

### 2.2 Nem-cél (explicit)
* jelvények, csapatfeladatok, XP elköltése.

## 3) Változások összefoglalója
* Új képernyő: Feladatok (`/tasks`), a Kezdőlap füléhez tartozik. Bejelentkezés kell hozzá.
* Fent a szint, az XP és a következő szintig hiányzó XP, alatta a mai és a heti feladatok haladással, jutalommal és hátralévő idővel.
* Főoldal: a soron következő feladat, vagy az, hogy minden kész.
* Profil: a szint a saját és a más játékos profilján, ha a statisztikája látható; a saját profilról a Feladatok is nyílik.
* A feladatok szövege a szerverről jön, ezért új feladathoz nem kell új appverzió.
* A szabályok és a válasz: `docs/core_logic/xp_and_tasks.md`.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* A képernyők képe mindkét kinézetben és módban, 390 és 1360 képpont szélesen átnézve.
* Valódi Supabase-zel nem próbált; a válasz szerkezete a dokumentációból való.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Ellenőrzés |
| --- | ---: | --- | --- |
| #1 Szint, XP, feladatok | PASS | `tasks_screen.dart` | `tasks_test.dart` |
| #2 Üres és hibás állapot | PASS | `tasks_screen.dart` | `tasks_test.dart` |
| #3 Főoldali blokk | PASS | `tasks_block.dart` | `tasks_test.dart` |
| #4 Vendég belépést kap | PASS | `app_router.dart` | `tasks_test.dart` |
| #5 Szint a profilokon | PASS | `level_chip.dart` | `profile_screens_test.dart` |

## 6) Lokalizáció
Új kulcsok magyarul és angolul: `tasks_*`.

## 8) Advisory notes
* Az éjfélkor induló új feladatok a képernyő frissítésekor vagy újranyitásakor jelennek meg.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-26T19:38:35+00:00 → 2026-12-26T19:39:49+00:00 (74s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/game/tasks_screen.verify.log`
- git: `local/tasks@b71bb1a`
- módosított fájlok (git status): 29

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
M  app/lib/src/features/profile/domain/user_profile.dart
M  app/lib/src/features/profile/presentation/screens/profile_screen.dart
M  app/lib/src/features/profile/presentation/screens/user_profile_screen.dart
A  app/lib/src/features/profile/presentation/widgets/level_chip.dart
A  app/lib/src/features/tasks/data/tasks_repository.dart
A  app/lib/src/features/tasks/domain/task_board.dart
A  app/lib/src/features/tasks/presentation/screens/tasks_screen.dart
A  app/lib/src/features/tasks/presentation/state/tasks_providers.dart
A  app/lib/src/features/tasks/presentation/widgets/task_card.dart
A  app/lib/src/features/tasks/presentation/widgets/tasks_block.dart
M  app/lib/src/shared/widgets/challenge_card.dart
M  app/test/support/fake_profile_repository.dart
A  app/test/support/fake_tasks_repository.dart
M  app/test/widget/profile_screens_test.dart
A  app/test/widget/tasks_test.dart
A  canvases/game/tasks_screen.md
A  codex/codex_checklist/game/tasks_screen.md
A  codex/reports/game/tasks_screen.md
M  docs/architect/style_guide.md
?? codex/goals/canvases/game/fill_canvas_tasks_screen.yaml
?? codex/reports/game/tasks_screen.verify.log
```

<!-- AUTO_VERIFY_END -->
