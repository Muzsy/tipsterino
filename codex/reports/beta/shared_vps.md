**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `shared_vps`
* **Kapcsolódó canvas:** `canvases/beta/shared_vps.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/beta/fill_canvas_shared_vps.yaml`
* **Futás dátuma:** 2026-12-26
* **Branch / commit:** `claude/vps-telepites`
* **Fókusz terület:** Mixed

## 2) Scope
### 2.1 Cél
* Egy próba- és egy éles példány előkészítése közös szerverre.

### 2.2 Nem-cél (explicit)
* A telepítés, a másik projekt és az alkalmazás módosítása.

## 3) Változások összefoglalója
* **Szerver:** `deploy/supabase/`: telepítő, korlátok, saját Caddy, titkosított mentés.
* **Fejlesztői gép:** `scripts/vps_release.sh`, `scripts/vps_offsite.sh`, `scripts/build_web.sh`.
* **Docs:** `vps_supabase.md`, `web_release.md`, `fixtures_sync.md`.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* Teljes próba fejlesztői gépen, valódi konténerekkel; az SSH-t helyi parancs helyettesítette.
* `supabase/sql_checks`: mind a 24 fájl sikeres a saját üzemeltetésű adatbázison.
* Integrációs tesztek a `web` konténeren át: barátok, üzenetek élő frissítéssel, fióktörlés, tiltás, profil, tárca, meccsek, szelvények. Mind sikeres.
* Nem futott: levélküldés, a valódi szerver, a nyilvános HTTPS.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Ellenőrzés |
| --- | ---: | --- | --- |
| #1 | PASS | `docker-compose.tipsterino.yml`, `install.sh` | mindkét példány egyszerre futott, külön hálózattal |
| #2 | PASS | `tipsterino.Caddyfile` | HTTP-próbák; egy címről a 31. próbálkozástól 429, más címről nem; hamisított cím nem segít |
| #3 | PASS | `vps_release.sh`, `build_web.sh` | 29 migráció, szándékosan hibás migráció, `--previous-web` |
| #4 | PASS | `backup.sh`, `vps_offsite.sh` | üres példány visszaállítása: a felhasználók, a meccsek és a migrációk száma egyezik, régi jelszóval sikerült a belépés |
| #5 | PASS_WITH_NOTES | `systemd/*.slice` | a konténerek a slice-ba kerülnek; magát a korlátot rendszergazdai jog híján csak a szerveren lehet ellenőrizni |

## 6) Lokalizáció
Nem érintett.

## 8) Advisory notes
* Egy példány üresjáratban kb. 1–1,3 GB memóriát használt.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-26T18:21:22+01:00 → 2026-12-26T18:22:48+01:00 (86s)
- parancs: `./scripts/check.sh`
- log: `/home/muszy/projects/tipsterino-vps/codex/reports/beta/shared_vps.verify.log`
- git: `claude/vps-telepites@b64a0fc`
- módosított fájlok (git status): 16

**git diff --stat**

```text
 deploy/supabase/backup.sh                     |  27 +++--
 deploy/supabase/docker-compose.tipsterino.yml | 105 +++++++++++++++---
 deploy/supabase/tipsterino.Caddyfile          |  44 ++++++--
 docs/setup/fixtures_sync.md                   |   2 +-
 docs/setup/vps_supabase.md                    | 146 +++++++++++++++-----------
 docs/setup/web_release.md                     |  24 ++---
 scripts/build_web.sh                          |  27 +++--
 7 files changed, 259 insertions(+), 116 deletions(-)
```

**git status --porcelain (preview)**

```text
 M deploy/supabase/backup.sh
 M deploy/supabase/docker-compose.tipsterino.yml
 M deploy/supabase/tipsterino.Caddyfile
 M docs/setup/fixtures_sync.md
 M docs/setup/vps_supabase.md
 M docs/setup/web_release.md
 M scripts/build_web.sh
?? canvases/beta/shared_vps.md
?? codex/codex_checklist/beta/shared_vps.md
?? codex/goals/canvases/beta/fill_canvas_shared_vps.yaml
?? codex/reports/beta/shared_vps.md
?? codex/reports/beta/shared_vps.verify.log
?? deploy/supabase/install.sh
?? deploy/supabase/systemd/
?? scripts/vps_offsite.sh
?? scripts/vps_release.sh
```

<!-- AUTO_VERIFY_END -->
