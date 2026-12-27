**PASS**

## 1) Meta
* **Task slug:** `menu_labels`
* **Kapcsolódó canvas:** `canvases/web/menu_labels.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/web/fill_canvas_menu_labels.yaml`
* **Futás dátuma:** 2026-12-27
* **Branch / commit:** `claude/project-thread-izwp8k`
* **Fókusz terület:** UI

## 2) Scope
### 2.1 Cél
* Az alsó menü feliratai ne törjenek ketté.

### 2.2 Nem-cél (explicit)
* A széles ablak oldalsó menüje.

## 3) Változások összefoglalója
* **UI:** a feliratok együtt kicsinyülnek, ha kell.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Ellenőrzés |
| --- | ---: | --- | --- |
| #1 | PASS | `one_line_labels.dart` | `one_line_labels_test.dart`, képernyőképek |
| #2 | PASS | `one_line_labels.dart` | `one_line_labels_test.dart` |
| #3 | PASS | `one_line_labels.dart` | `one_line_labels_test.dart` |

## 6) Lokalizáció
Nincs új kulcs.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-27T17:47:33+00:00 → 2026-12-27T17:50:09+00:00 (156s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/web/menu_labels.verify.log`
- git: `claude/project-thread-izwp8k@e0b21b3`
- módosított fájlok (git status): 9

**git diff --stat**

```text
 app/lib/src/app/router/app_shell.dart | 24 ++++++++++++++----------
 docs/architect/style_guide.md         |  2 +-
 2 files changed, 15 insertions(+), 11 deletions(-)
```

**git status --porcelain (preview)**

```text
 M app/lib/src/app/router/app_shell.dart
 M docs/architect/style_guide.md
?? app/lib/src/app/router/one_line_labels.dart
?? app/test/widget/one_line_labels_test.dart
?? canvases/web/menu_labels.md
?? codex/codex_checklist/web/menu_labels.md
?? codex/goals/canvases/web/fill_canvas_menu_labels.yaml
?? codex/reports/web/menu_labels.md
?? codex/reports/web/menu_labels.verify.log
```

<!-- AUTO_VERIFY_END -->
