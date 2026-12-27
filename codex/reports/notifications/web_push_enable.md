**PASS**

## 1) Meta
* **Task slug:** `web_push_enable`
* **Kapcsolódó canvas:** `canvases/notifications/web_push_enable.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/notifications/fill_canvas_web_push_enable.yaml`
* **Futás dátuma:** 2026-12-27
* **Branch / commit:** `claude/project-thread-e93s4z`
* **Fókusz terület:** Docs, DB

## 2) Scope
### 2.1 Cél
* Jogi szöveg és az értesítés bekapcsolása.

### 2.2 Nem-cél (explicit)
* A működés módosítása.

## 3) Változások összefoglalója
* **Jogi oldalak:** új adat, tárolás, továbbítás, visszavonás, törlés.
* **DB:** `push_enabled` = 1.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* `build_site.py --preview`: PASS.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Ellenőrzés |
| --- | ---: | --- | --- |
| #1 | PASS | `adatkezeles.html`, `fioktorles.html` | oldalépítés |
| #2 | PASS | `20261227230000_push_enabled.sql` | `check_push.sh` a CI-ban |

## 6) Lokalizáció
Nincs új kulcs.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-27T18:43:17+00:00 → 2026-12-27T18:45:49+00:00 (152s)
- parancs: `./scripts/check.sh`
- log: `/root/tipsterino/codex/reports/notifications/web_push_enable.verify.log`
- git: `claude/project-thread-e93s4z@becfcbe`
- módosított fájlok (git status): 9

**git diff --stat**

```text
 docs/core_logic/push.md     | 2 +-
 site/pages/adatkezeles.html | 4 ++++
 site/pages/fioktorles.html  | 1 +
 3 files changed, 6 insertions(+), 1 deletion(-)
```

**git status --porcelain (preview)**

```text
 M docs/core_logic/push.md
 M site/pages/adatkezeles.html
 M site/pages/fioktorles.html
?? canvases/notifications/web_push_enable.md
?? codex/codex_checklist/notifications/web_push_enable.md
?? codex/goals/canvases/notifications/fill_canvas_web_push_enable.yaml
?? codex/reports/notifications/web_push_enable.md
?? codex/reports/notifications/web_push_enable.verify.log
?? supabase/migrations/20261227230000_push_enabled.sql
```

<!-- AUTO_VERIFY_END -->
