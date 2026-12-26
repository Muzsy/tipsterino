**PASS**

## 1) Meta
* **Task slug:** `web_build_cache`
* **Kapcsolódó canvas:** `canvases/web/web_build_cache.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/web/fill_canvas_web_build_cache.yaml`
* **Futás dátuma:** 2026-12-26
* **Branch / commit:** `claude/web-build-gyorsitotar`
* **Fókusz terület:** Build

## 2) Scope
### 2.1 Cél
* Új csomag webes része ne maradhasson ki a kiadásból.

### 2.2 Nem-cél (explicit)
* A Flutter verziójának cseréje.

## 3) Változások összefoglalója
* **`build_web.sh`:** build előtt törli a Flutter build-gyorsítótárát.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* A próbaoldal újrakiadása törölt gyorsítótárral: a „Megosztás” gomb asztali és mobil méretben is a böngésző megosztóját hívja.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Ellenőrzés |
| --- | ---: | --- | --- |
| #1 | PASS | `build_web.sh` | a listából kézzel kivett `share_plus` a script futása után újra benne van |
| #2 | PASS | `build_web.sh` | a `flutter build web` hívása változatlan |

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-26T21:42:06+01:00 → 2026-12-26T21:43:55+01:00 (109s)
- parancs: `./scripts/check.sh`
- log: `/home/muszy/projects/tipsterino-vps/codex/reports/web/web_build_cache.verify.log`
- git: `claude/web-build-gyorsitotar@345670e`
- módosított fájlok (git status): 6

**git diff --stat**

```text
 scripts/build_web.sh | 4 ++++
 1 file changed, 4 insertions(+)
```

**git status --porcelain (preview)**

```text
 M scripts/build_web.sh
?? canvases/web/web_build_cache.md
?? codex/codex_checklist/web/web_build_cache.md
?? codex/goals/canvases/web/fill_canvas_web_build_cache.yaml
?? codex/reports/web/web_build_cache.md
?? codex/reports/web/web_build_cache.verify.log
```

<!-- AUTO_VERIFY_END -->
