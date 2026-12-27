**PASS**

## 1) Meta
* **Task slug:** `update_bar`
* **Kapcsolódó canvas:** `canvases/web/update_bar.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/web/fill_canvas_update_bar.yaml`
* **Futás dátuma:** 2026-12-27
* **Branch / commit:** `claude/project-thread-izwp8k`
* **Fókusz terület:** UI

## 2) Scope
### 2.1 Cél
* A nyitva maradt lap jelezze, hogy új kiadás van.

### 2.2 Nem-cél (explicit)
* Automatikus újratöltés.

## 3) Változások összefoglalója
* **UI:** keskeny sáv a fő oldalak alján.
* **Kiadás:** azonosító az appban és a `version.json` fájlban.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* A kiadási build Chromiumban: azonos azonosítónál nincs sáv, eltérőnél megjelenik, a gomb újratölt és ugyanazon az oldalon marad.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Ellenőrzés |
| --- | ---: | --- | --- |
| #1 | PASS | `app_update_provider.dart` | `app_update_test.dart`, böngésző |
| #2 | PASS | `app_update_provider.dart` | `app_update_test.dart`, böngésző |
| #3 | PASS | `app_update_bar.dart` | `app_update_test.dart` |
| #4 | PASS | `app_update_bar.dart` | `app_update_test.dart`, képernyőképek |
| #5 | PASS | `build_web.sh` | `build_web.sh teszt` lefuttatva, az eredményben ugyanaz az azonosító |

## 6) Lokalizáció
HU és EN kulcsok együtt változtak.

## 7) Advisory notes
* Az első olyan kiadás előtt megnyitott lapokon, amely ezt már tartalmazza, a sáv még nem jelenik meg.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-27T17:28:05+00:00 → 2026-12-27T17:30:18+00:00 (133s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/web/update_bar.verify.log`
- git: `claude/project-thread-izwp8k@53e785d`
- módosított fájlok (git status): 19

**git diff --stat**

```text
 app/lib/l10n/app_en.arb                |  2 ++
 app/lib/l10n/app_hu.arb                |  2 ++
 app/lib/l10n/app_localizations.dart    | 12 ++++++++++++
 app/lib/l10n/app_localizations_en.dart |  6 ++++++
 app/lib/l10n/app_localizations_hu.dart |  6 ++++++
 app/lib/src/app/router/app_shell.dart  | 10 +++++++++-
 docs/architect/style_guide.md          |  1 +
 docs/setup/web_release.md              |  4 +++-
 scripts/build_web.sh                   | 13 +++++++++++++
 9 files changed, 54 insertions(+), 2 deletions(-)
```

**git status --porcelain (preview)**

```text
 M app/lib/l10n/app_en.arb
 M app/lib/l10n/app_hu.arb
 M app/lib/l10n/app_localizations.dart
 M app/lib/l10n/app_localizations_en.dart
 M app/lib/l10n/app_localizations_hu.dart
 M app/lib/src/app/router/app_shell.dart
 M docs/architect/style_guide.md
 M docs/setup/web_release.md
 M scripts/build_web.sh
?? app/lib/src/app/update/
?? app/lib/src/core/browser/website.dart
?? app/lib/src/core/browser/website_none.dart
?? app/lib/src/core/browser/website_web.dart
?? app/test/widget/app_update_test.dart
?? canvases/web/update_bar.md
?? codex/codex_checklist/web/update_bar.md
?? codex/goals/canvases/web/fill_canvas_update_bar.yaml
?? codex/reports/web/update_bar.md
?? codex/reports/web/update_bar.verify.log
```

<!-- AUTO_VERIFY_END -->
