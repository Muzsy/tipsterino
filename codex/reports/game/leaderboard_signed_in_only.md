**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `leaderboard_signed_in_only`
* **Kapcsolódó canvas:** `canvases/game/leaderboard_signed_in_only.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/game/fill_canvas_leaderboard_signed_in_only.yaml`
* **Futás dátuma:** 2026-12-26
* **Branch / commit:** `claude/project-thread-gbrfsd`
* **Fókusz terület:** DB, jogi oldalak

## 2) Scope
### 2.1 Cél
* A ranglista elzárása a vendégek elől és a jogi szövegek frissítése.

### 2.2 Nem-cél (explicit)
* A ranglista képernyőjének vendégnézete, az elfogadott változat nyilvántartása.

## 3) Változások összefoglalója
* **DB:** a `get_leaderboard` bejelentkezést kér, a vendég `grant` megszűnt.
* **Jogi oldalak:** XP, feladatok, kihívás, meghívókód, ranglista; az ÁSZF új 7. pontja miatt a későbbi pontok száma eggyel nőtt.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* Az összes SQL-teszt helyi PostgreSQL 16 ellen, pótolt Supabase-sémákkal: PASS. Valódi Supabase ellen a `CI - DB` futtatja.

## 5) DoD → Evidence Matrix
Migráció: `supabase/migrations/20261227010000_leaderboard_signed_in_only.sql`. SQL-teszt: `supabase/sql_checks/leaderboard_checks.sql`.

| DoD pont | Státusz | Bizonyíték | Magyarázat | Ellenőrzés |
| --- | ---: | --- | --- | --- |
| #1 Vendég kizárása | PASS | `get_leaderboard` | Nincs `anon` jog, és a függvény is ellenőriz. | SQL-teszt |
| #2 Változatlan lista | PASS | `get_leaderboard` | Csak a belépés ellenőrzése került előre. | SQL-teszt |
| #3 Jogi szövegek | PASS | `site/pages` | A ranglistánál a bejelentkezett változat szerepel. | build_site.py --preview |

## 8) Advisory notes
* A ranglista képernyőjének vendégnézete külön PR-ben igazodik.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-26T19:52:32+00:00 → 2026-12-26T19:53:44+00:00 (72s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/game/leaderboard_signed_in_only.verify.log`
- git: `claude/project-thread-gbrfsd@717b38b`
- módosított fájlok (git status): 12

**git diff --stat**

```text
 docs/core_logic/leaderboard.md             |  4 +--
 docs/setup/website.md                      |  3 ++-
 site/pages/adatkezeles.html                | 14 ++++++++---
 site/pages/aszf.html                       | 40 ++++++++++++++++++++----------
 site/pages/fioktorles.html                 |  4 ++-
 supabase/sql_checks/leaderboard_checks.sql | 38 +++++++++++++++++++---------
 6 files changed, 70 insertions(+), 33 deletions(-)
```

**git status --porcelain (preview)**

```text
 M docs/core_logic/leaderboard.md
 M docs/setup/website.md
 M site/pages/adatkezeles.html
 M site/pages/aszf.html
 M site/pages/fioktorles.html
 M supabase/sql_checks/leaderboard_checks.sql
?? canvases/game/leaderboard_signed_in_only.md
?? codex/codex_checklist/game/leaderboard_signed_in_only.md
?? codex/goals/canvases/game/fill_canvas_leaderboard_signed_in_only.yaml
?? codex/reports/game/leaderboard_signed_in_only.md
?? codex/reports/game/leaderboard_signed_in_only.verify.log
?? supabase/migrations/20261227010000_leaderboard_signed_in_only.sql
```

<!-- AUTO_VERIFY_END -->
