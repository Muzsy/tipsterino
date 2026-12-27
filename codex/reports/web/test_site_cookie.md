**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `test_site_cookie`
* **Kapcsolódó canvas:** `canvases/web/test_site_cookie.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/web/fill_canvas_test_site_cookie.yaml`
* **Futás dátuma:** 2026-12-27
* **Branch / commit:** `claude/project-thread-eudv66`
* **Fókusz terület:** Szerver

## 2) Scope
### 2.1 Cél
* A próbaoldal jelszavát böngészőnként csak egyszer kelljen megadni.

### 2.2 Nem-cél (explicit)
* Saját belépőoldal; az éles oldal módosítása.

## 3) Változások összefoglalója
* **Szerver:** új `site-access.sh`, `order header after basic_auth` a Caddyfile-ban, a kiadás futtatja a scriptet.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* Caddy 2.10.2 a repó Caddyfile-jával: jelszó nélkül, rossz és jó jelszóval, jó, rossz, üres és hasonló nevű sütivel.
* Chromium: jelszó megadása, bezárás, újranyitás jelszó nélkül.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Ellenőrzés |
| --- | ---: | --- | --- |
| #1 | PASS | `deploy/supabase/tipsterino.Caddyfile`, `deploy/supabase/site-access.sh` | kézi próba |
| #2 | PASS | `deploy/supabase/site-access.sh` | kézi próba |
| #3 | PASS | `deploy/supabase/site-access.sh` | kézi próba |

## 6) Lokalizáció
Nincs új szöveg.

## 7) Advisory notes
* iPhone-on nem próbált. A `vps_release.sh` és az `install.sh` a szerveren még nem futott ezzel.
* A `site-access.caddy` a szerver többi felhasználójának is olvasható, mint eddig; most a süti kulcsa is benne van.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-27T22:12:41+00:00 → 2026-12-27T22:14:51+00:00 (130s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/web/test_site_cookie.verify.log`
- git: `claude/project-thread-eudv66@3d1800d`
- módosított fájlok (git status): 10

**git diff --stat**

```text
 deploy/supabase/install.sh           | 5 +++--
 deploy/supabase/tipsterino.Caddyfile | 3 +++
 docs/setup/vps_supabase.md           | 2 +-
 scripts/vps_release.sh               | 5 +++--
 4 files changed, 10 insertions(+), 5 deletions(-)
```

**git status --porcelain (preview)**

```text
 M deploy/supabase/install.sh
 M deploy/supabase/tipsterino.Caddyfile
 M docs/setup/vps_supabase.md
 M scripts/vps_release.sh
?? canvases/web/test_site_cookie.md
?? codex/codex_checklist/web/test_site_cookie.md
?? codex/goals/canvases/web/fill_canvas_test_site_cookie.yaml
?? codex/reports/web/test_site_cookie.md
?? codex/reports/web/test_site_cookie.verify.log
?? deploy/supabase/site-access.sh
```

<!-- AUTO_VERIFY_END -->
