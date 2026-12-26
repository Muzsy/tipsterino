**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `hungarian_emails`
* **Kapcsolódó canvas:** `canvases/beta/hungarian_emails.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/beta/fill_canvas_hungarian_emails.yaml`
* **Futás dátuma:** 2026-12-26
* **Branch / commit:** `claude/magyar-levelek`
* **Fókusz terület:** Mixed

## 2) Scope
### 2.1 Cél
* A két rendszerlevél magyar szöveggel menjen ki, helyben és a szerveren is.

### 2.2 Nem-cél (explicit)
* Angol változat, új levélfajták.

## 3) Változások összefoglalója
* **Szövegek:** `supabase/templates/`.
* **Beállítás:** `config.toml`, `deploy/supabase/`.
* **Kiadás:** a `vps_release.sh` a szolgáltatások beállítását is felviszi.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* Próba egy teljes helyi példányon, levélfogóval.
* Nem futott: a kiadás a valódi szerverre, és a levelek megjelenése Gmailben vagy Outlookban.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Ellenőrzés |
| --- | ---: | --- | --- |
| #1 | PASS | `supabase/templates/*.html` | mindkét levél megérkezett a levélfogóba, a linkjük a jó oldalra vitt, a megerősítés után a belépés sikerült |
| #2 | PASS | `config.toml`, `docker-compose.tipsterino.yml` | a szerveres beállítás lefutott; a helyit a CI adatbázis-feladata indítja |
| #3 | PASS | `docker-compose.tipsterino.yml` | törölt szöveggel angol levél ment ki, a regisztráció sikerült |
| #4 | PASS_WITH_NOTES | `vps_release.sh` | a változás felismerése és az újraindítás külön kipróbálva; a teljes kiadás a szerveren még nem futott |

## 6) Lokalizáció
Az app angolul is használható, a levelek csak magyarul mennek ki.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-26T19:26:37+01:00 → 2026-12-26T19:27:31+01:00 (54s)
- parancs: `./scripts/check.sh`
- log: `/home/muszy/projects/tipsterino-vps/codex/reports/beta/hungarian_emails.verify.log`
- git: `claude/magyar-levelek@a9bc97f`
- módosított fájlok (git status): 12

**git diff --stat**

```text
 deploy/supabase/docker-compose.tipsterino.yml |  7 +++++++
 deploy/supabase/install.sh                    |  4 ++--
 deploy/supabase/tipsterino.Caddyfile          |  6 ++++++
 docs/setup/vps_supabase.md                    |  4 +++-
 scripts/vps_release.sh                        | 19 ++++++++++++++++++-
 supabase/config.toml                          |  9 +++++++++
 6 files changed, 45 insertions(+), 4 deletions(-)
```

**git status --porcelain (preview)**

```text
 M deploy/supabase/docker-compose.tipsterino.yml
 M deploy/supabase/install.sh
 M deploy/supabase/tipsterino.Caddyfile
 M docs/setup/vps_supabase.md
 M scripts/vps_release.sh
 M supabase/config.toml
?? canvases/beta/hungarian_emails.md
?? codex/codex_checklist/beta/hungarian_emails.md
?? codex/goals/canvases/beta/fill_canvas_hungarian_emails.yaml
?? codex/reports/beta/hungarian_emails.md
?? codex/reports/beta/hungarian_emails.verify.log
?? supabase/templates/
```

<!-- AUTO_VERIFY_END -->
