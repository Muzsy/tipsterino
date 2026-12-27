**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `white_screen_recovery`
* **Kapcsolódó canvas:** `canvases/web/white_screen_recovery.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/web/fill_canvas_white_screen_recovery.yaml`
* **Futás dátuma:** 2026-12-27
* **Branch / commit:** `claude/project-thread-eudv66`
* **Fókusz terület:** UI

## 2) Scope
### 2.1 Cél
* Az oldal ne maradhasson fehéren.

### 2.2 Nem-cél (explicit)
* A Flutter hibájának javítása; kérésnapló bekapcsolása.

## 3) Változások összefoglalója
* **Web:** `startup-guard.js`, `error.html`, újratöltő gomb az `index.html` fájlban.
* **Szerver:** a Caddy a 401-es és az 5xx-es választ az `error.html` oldallal küldi.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* Chromium a Safari rajzolási módjával (`canvasKitForceMultiSurfaceRasterizer`), kiadási builddel: a javítás előtt a WebGL-kapcsolat elvesztése után végleg fehér maradt az oldal.
* Caddy 2.10.2 a repó Caddyfile-jával, jelszóval és anélkül.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Ellenőrzés |
| --- | ---: | --- | --- |
| #1 | PASS | `app/web/startup-guard.js` | kézi próba |
| #2 | PASS | `app/web/startup-guard.js` | kézi próba |
| #3 | PASS | `app/web/index.html`, `app/web/startup-guard.js` | kézi próba |
| #4 | PASS | `deploy/supabase/tipsterino.Caddyfile`, `app/web/error.html` | kézi próba (401) |

## 6) Lokalizáció
Magyar és angol szöveg az appon kívül, új ARB-kulcs nincs.

## 7) Advisory notes
* iPhone-on nem próbált, és az ott történt hiba oka nem bizonyított. Ha az iOS magát az oldalt sem indítja el, azon weboldalról nem lehet segíteni.
* A 401-es oldalt a böngésző akkor mutatja, ha nem kér jelszót, vagy a kérést elutasítják.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-27T21:49:31+00:00 → 2026-12-27T21:52:20+00:00 (169s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/web/white_screen_recovery.verify.log`
- git: `claude/project-thread-eudv66@5f25788`
- módosított fájlok (git status): 11

**git diff --stat**

```text
 app/web/flutter_bootstrap.js         |  2 +-
 app/web/index.html                   | 18 ++++++++++++++++++
 deploy/supabase/tipsterino.Caddyfile |  9 +++++++++
 docs/setup/web_release.md            |  1 +
 4 files changed, 29 insertions(+), 1 deletion(-)
```

**git status --porcelain (preview)**

```text
 M app/web/flutter_bootstrap.js
 M app/web/index.html
 M deploy/supabase/tipsterino.Caddyfile
 M docs/setup/web_release.md
?? app/web/error.html
?? app/web/startup-guard.js
?? canvases/web/white_screen_recovery.md
?? codex/codex_checklist/web/white_screen_recovery.md
?? codex/goals/canvases/web/fill_canvas_white_screen_recovery.yaml
?? codex/reports/web/white_screen_recovery.md
?? codex/reports/web/white_screen_recovery.verify.log
```

<!-- AUTO_VERIFY_END -->
