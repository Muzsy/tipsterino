**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `test_site_password_page`
* **Kapcsolódó canvas:** `canvases/web/test_site_password_page.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/web/fill_canvas_test_site_password_page.yaml`
* **Futás dátuma:** 2026-12-28
* **Branch / commit:** `claude/project-thread-eudv66`
* **Fókusz terület:** Szerver

## 2) Scope
### 2.1 Cél
* A közös jelszót a Messenger beépített böngészőjében is meg lehessen adni.

### 2.2 Nem-cél (explicit)
* A jelszó vagy a süti módosítása; az éles oldal.

## 3) Változások összefoglalója
* **Szerver:** `site-password.html` a 401-es válaszhoz, az `error.html` már csak az 5xx-eshez.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* Caddy 2.10.2 a repó Caddyfile-jával, és Chromium: rossz és jó jelszó, magyar és angol nyelv, süti és hálózat nélkül.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Ellenőrzés |
| --- | ---: | --- | --- |
| #1 | PASS | `deploy/supabase/tipsterino.Caddyfile` | kézi próba |
| #2 | PASS | `deploy/supabase/site-password.html` | kézi próba |
| #3 | PASS | `deploy/supabase/site-password.html` | kézi próba |

## 6) Lokalizáció
Magyar és angol szöveg az appon kívül, új ARB-kulcs nincs.

## 7) Advisory notes
* Messengerben és iPhone-on nem próbált; a compose-fájl új csatolása a szerveren még nem futott.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-28T00:03:59+00:00 → 2026-12-28T00:06:26+00:00 (147s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/web/test_site_password_page.verify.log`
- git: `claude/project-thread-eudv66@6d1e1d9`
- módosított fájlok (git status): 13

**git diff --stat**

```text
 app/web/error.html                            |  5 ++---
 deploy/supabase/docker-compose.tipsterino.yml |  1 +
 deploy/supabase/install.sh                    |  4 ++--
 deploy/supabase/tipsterino.Caddyfile          | 14 +++++++++++++-
 docs/setup/vps_supabase.md                    |  2 +-
 docs/setup/web_release.md                     |  2 +-
 scripts/vps_release.sh                        |  2 +-
 7 files changed, 21 insertions(+), 9 deletions(-)
```

**git status --porcelain (preview)**

```text
 M app/web/error.html
 M deploy/supabase/docker-compose.tipsterino.yml
 M deploy/supabase/install.sh
 M deploy/supabase/tipsterino.Caddyfile
 M docs/setup/vps_supabase.md
 M docs/setup/web_release.md
 M scripts/vps_release.sh
?? canvases/web/test_site_password_page.md
?? codex/codex_checklist/web/test_site_password_page.md
?? codex/goals/canvases/web/fill_canvas_test_site_password_page.yaml
?? codex/reports/web/test_site_password_page.md
?? codex/reports/web/test_site_password_page.verify.log
?? deploy/supabase/site-password.html
```

<!-- AUTO_VERIFY_END -->
