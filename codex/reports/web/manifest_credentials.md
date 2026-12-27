**PASS**

## 1) Meta
* **Task slug:** `manifest_credentials`
* **Kapcsolódó canvas:** `canvases/web/manifest_credentials.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/web/fill_canvas_manifest_credentials.yaml`
* **Futás dátuma:** 2026-12-27
* **Branch / commit:** `claude/project-thread-e93s4z`
* **Fókusz terület:** UI

## 2) Scope
### 2.1 Cél
* A manifest töltődjön be a jelszóval védett próbaoldalon.

### 2.2 Nem-cél (explicit)
* A próbaoldal védelmének módosítása.

## 3) Változások összefoglalója
* **Web:** `crossorigin="use-credentials"` a manifest hivatkozásán.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* Chromium, jelszóval védett helyi oldal: előtte 401, utána 200. iPhone-on nem próbált.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Ellenőrzés |
| --- | ---: | --- | --- |
| #1 | PASS | `app/web/index.html` | kézi próba |

## 6) Lokalizáció
Nincs új kulcs.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-27T19:03:00+00:00 → 2026-12-27T19:05:38+00:00 (158s)
- parancs: `./scripts/check.sh`
- log: `/root/tipsterino/codex/reports/web/manifest_credentials.verify.log`
- git: `claude/project-thread-e93s4z@ecdffb9`
- módosított fájlok (git status): 6

**git diff --stat**

```text
 app/web/index.html | 3 ++-
 1 file changed, 2 insertions(+), 1 deletion(-)
```

**git status --porcelain (preview)**

```text
 M app/web/index.html
?? canvases/web/manifest_credentials.md
?? codex/codex_checklist/web/manifest_credentials.md
?? codex/goals/canvases/web/fill_canvas_manifest_credentials.yaml
?? codex/reports/web/manifest_credentials.md
?? codex/reports/web/manifest_credentials.verify.log
```

<!-- AUTO_VERIFY_END -->
