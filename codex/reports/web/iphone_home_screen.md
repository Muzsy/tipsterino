**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `iphone_home_screen`
* **Kapcsolódó canvas:** `canvases/web/iphone_home_screen.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/web/fill_canvas_iphone_home_screen.yaml`
* **Futás dátuma:** 2026-12-27
* **Branch / commit:** `claude/project-thread-ptq1mq`
* **Fókusz terület:** UI

## 2) Scope
### 2.1 Cél
* A kacsintó labda legyen az ikon, és a fekete képernyő helyett indulókép látszódjon.

### 2.2 Nem-cél (explicit)
* A próbaoldal védelmének módosítása; az iPhone indulásának gyorsítása.

## 3) Változások összefoglalója
* **Web:** beépített `apple-touch-icon`, `startup-image.js`, `apple-mobile-web-app-capable`.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* Chromium, 390 × 844-es, háromszoros képernyő, az éles Content-Security-Policy mellett, utánzott `navigator.standalone` értékkel.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Ellenőrzés |
| --- | ---: | --- | --- |
| #1 | PASS | `app/web/index.html` | kézi próba |
| #2 | PASS | `app/web/startup-image.js` | kézi próba |

## 6) Lokalizáció
Nincs új kulcs.

## 7) Advisory notes
* iPhone-on nem próbált. A már kitett ikont törölni kell, és újra kitenni.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-27T20:54:00+00:00 → 2026-12-27T20:56:32+00:00 (152s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/web/iphone_home_screen.verify.log`
- git: `claude/project-thread-ptq1mq@bfff050`
- módosított fájlok (git status): 9

**git diff --stat**

```text
 app/web/index.html            | 8 +++++++-
 docs/architect/style_guide.md | 2 +-
 docs/setup/web_release.md     | 1 +
 3 files changed, 9 insertions(+), 2 deletions(-)
```

**git status --porcelain (preview)**

```text
 M app/web/index.html
 M docs/architect/style_guide.md
 M docs/setup/web_release.md
?? app/web/startup-image.js
?? canvases/web/iphone_home_screen.md
?? codex/codex_checklist/web/iphone_home_screen.md
?? codex/goals/canvases/web/fill_canvas_iphone_home_screen.yaml
?? codex/reports/web/iphone_home_screen.md
?? codex/reports/web/iphone_home_screen.verify.log
```

<!-- AUTO_VERIFY_END -->
