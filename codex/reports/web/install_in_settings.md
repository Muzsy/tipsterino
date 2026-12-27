**PASS**

## 1) Meta
* **Task slug:** `install_in_settings`
* **Kapcsolódó canvas:** `canvases/web/install_in_settings.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/web/fill_canvas_install_in_settings.yaml`
* **Futás dátuma:** 2026-12-27
* **Branch / commit:** `claude/project-thread-iye0q0`
* **Fókusz terület:** UI

## 2) Scope
### 2.1 Cél
* Az útmutató ne legyen a játékos elé téve.

### 2.2 Nem-cél (explicit)
* Külön jelzés, amely az útmutatóra hívja fel a figyelmet.

## 3) Változások összefoglalója
* **UI:** a főoldali kártya helyett egy sor a Beállításokban.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Ellenőrzés |
| --- | ---: | --- | --- |
| #1 | PASS | `home_screen.dart` | `profile_screens_test.dart` |
| #2 | PASS | `install_tile.dart` | `profile_screens_test.dart` |
| #3 | PASS | `install_tile.dart` | `profile_screens_test.dart` (az appra és a gépre közös feltétel) |

## 6) Lokalizáció
HU és EN kulcsok együtt változtak.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-27T08:51:26+00:00 → 2026-12-27T08:52:49+00:00 (83s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/web/install_in_settings.verify.log`
- git: `claude/project-thread-iye0q0@1b407f2`
- módosított fájlok (git status): 18

**git diff --stat**

```text
 app/lib/l10n/app_en.arb                            |  6 +--
 app/lib/l10n/app_hu.arb                            |  6 +--
 app/lib/l10n/app_localizations.dart                | 14 ++---
 app/lib/l10n/app_localizations_en.dart             |  6 +--
 app/lib/l10n/app_localizations_hu.dart             |  6 +--
 .../home/presentation/screens/home_screen.dart     |  2 -
 .../presentation/state/install_hint_provider.dart  | 41 --------------
 .../home/presentation/widgets/install_hint.dart    | 63 ----------------------
 .../presentation/screens/settings_screen.dart      |  3 ++
 app/test/widget/install_hint_test.dart             | 61 ---------------------
 app/test/widget/profile_screens_test.dart          | 40 +++++++++++++-
 docs/setup/launch.md                               |  2 +-
 12 files changed, 62 insertions(+), 188 deletions(-)
```

**git status --porcelain (preview)**

```text
 M app/lib/l10n/app_en.arb
 M app/lib/l10n/app_hu.arb
 M app/lib/l10n/app_localizations.dart
 M app/lib/l10n/app_localizations_en.dart
 M app/lib/l10n/app_localizations_hu.dart
 M app/lib/src/features/home/presentation/screens/home_screen.dart
 D app/lib/src/features/home/presentation/state/install_hint_provider.dart
 D app/lib/src/features/home/presentation/widgets/install_hint.dart
 M app/lib/src/features/settings/presentation/screens/settings_screen.dart
 D app/test/widget/install_hint_test.dart
 M app/test/widget/profile_screens_test.dart
 M docs/setup/launch.md
?? app/lib/src/features/settings/presentation/widgets/
?? canvases/web/install_in_settings.md
?? codex/codex_checklist/web/install_in_settings.md
?? codex/goals/canvases/web/fill_canvas_install_in_settings.yaml
?? codex/reports/web/install_in_settings.md
?? codex/reports/web/install_in_settings.verify.log
```

<!-- AUTO_VERIFY_END -->
