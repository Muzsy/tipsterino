**PASS**

## 1) Meta
* **Task slug:** `install_one_tap`
* **Kapcsolódó canvas:** `canvases/web/install_one_tap.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/web/fill_canvas_install_one_tap.yaml`
* **Futás dátuma:** 2026-12-29
* **Branch / commit:** `claude/project-thread-iye0q0`
* **Fókusz terület:** UI

## 2) Scope
### 2.1 Cél
* Kevesebb lépés a kezdőképernyőre tételig.

### 2.2 Nem-cél (explicit)
* Felhívás a főoldalon.

## 3) Változások összefoglalója
* **UI:** egy koppintás ott, ahol a böngésző engedi, máshol képes lépések.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* Valódi telefonon még nem próbált.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Ellenőrzés |
| --- | ---: | --- | --- |
| #1 | PASS | `install-prompt.js`, `install_tile.dart` | `profile_screens_test.dart`; böngészőben utánzott eseménnyel |
| #2 | PASS | `install_guide.dart` | `install_guide_test.dart` |
| #3 | PASS | `install_tile.dart` | `profile_screens_test.dart` |
| #4 | PASS | `settings_screen.dart` | `push_test.dart` |
| #5 | PASS | `isInMobileBrowserProvider` | `profile_screens_test.dart` |

## 6) Lokalizáció
HU és EN kulcsok együtt változtak.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-29T00:03:40+00:00 → 2026-12-29T00:06:12+00:00 (152s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/web/install_one_tap.verify.log`
- git: `claude/project-thread-iye0q0@a860074`
- módosított fájlok (git status): 22

**git diff --stat**

```text
 app/lib/l10n/app_en.arb                            |  18 +-
 app/lib/l10n/app_hu.arb                            |  18 +-
 app/lib/l10n/app_localizations.dart                | 133 ++++-
 app/lib/l10n/app_localizations_en.dart             | 621 +++++++++-----------
 app/lib/l10n/app_localizations_hu.dart             | 636 +++++++++------------
 .../presentation/screens/settings_screen.dart      |   2 +-
 .../presentation/widgets/install_tile.dart         | 164 +++++-
 app/test/widget/profile_screens_test.dart          |  64 ++-
 app/test/widget/push_test.dart                     |   2 +-
 app/web/index.html                                 |   1 +
 docs/setup/web_release.md                          |   1 +
 11 files changed, 897 insertions(+), 763 deletions(-)
```

**git status --porcelain (preview)**

```text
 M app/lib/l10n/app_en.arb
 M app/lib/l10n/app_hu.arb
 M app/lib/l10n/app_localizations.dart
 M app/lib/l10n/app_localizations_en.dart
 M app/lib/l10n/app_localizations_hu.dart
 M app/lib/src/features/settings/presentation/screens/settings_screen.dart
 M app/lib/src/features/settings/presentation/widgets/install_tile.dart
 M app/test/widget/profile_screens_test.dart
 M app/test/widget/push_test.dart
 M app/web/index.html
 M docs/setup/web_release.md
?? app/lib/src/core/browser/install_browser.dart
?? app/lib/src/core/browser/install_browser_none.dart
?? app/lib/src/core/browser/install_browser_web.dart
?? app/lib/src/features/settings/domain/
?? app/test/unit/install_guide_test.dart
?? app/web/install-prompt.js
?? canvases/web/install_one_tap.md
?? codex/codex_checklist/web/install_one_tap.md
?? codex/goals/canvases/web/fill_canvas_install_one_tap.yaml
?? codex/reports/web/install_one_tap.md
?? codex/reports/web/install_one_tap.verify.log
```

<!-- AUTO_VERIFY_END -->
