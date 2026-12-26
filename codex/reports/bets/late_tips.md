**PASS**

## 1) Meta
* **Task slug:** `late_tips`
* **Kapcsolódó canvas:** `canvases/bets/late_tips.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/bets/fill_canvas_late_tips.yaml`
* **Futás dátuma:** 2026-12-26
* **Branch / commit:** `claude/kezdes-utani-tipp`
* **Fókusz terület:** DB

## 2) Scope
### 2.1 Cél
* A tényleges kezdés után érkezett tipp legyen érvénytelen.

### 2.2 Nem-cél (explicit)
* A letöltés gyakorisága és a tippelés zárása.

## 3) Változások összefoglalója
* **DB:** `tip_result()` új feltétele.
* **Ellenőrzések:** új esetek; a próbaszelvények mostantól a kezdés elé kerülnek.
* **Docs, ÁSZF:** az új szabály.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* Mind a 24 `supabase/sql_checks` fájl sikeres egy külön helyi adatbázison.
* `check_settlement.sh` és `check_db_concurrency.sh`: helyben nem futott, a CI futtatja.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Ellenőrzés |
| --- | ---: | --- | --- |
| #1 | PASS | `20261226210000_void_tips_after_kickoff.sql` | nyertes, vesztes, vegyes és pont a kezdéskor beérkezett szelvény; a régi szabállyal az ellenőrzés elbukik |
| #2 | PASS | `ticket_settlement_checks.sql` | a kezdés előtt 1 másodperccel beérkezett szelvény nyer; a korábbi esetek változatlanok |
| #3 | PASS | `aszf.html`, `ticket_settlement.md` | átolvasva |

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-26T20:06:45+01:00 → 2026-12-26T20:07:59+01:00 (74s)
- parancs: `./scripts/check.sh`
- log: `/home/muszy/projects/tipsterino-vps/codex/reports/bets/late_tips.verify.log`
- git: `claude/kezdes-utani-tipp@f6383f7`
- módosított fájlok (git status): 11

**git diff --stat**

```text
 docs/core_logic/ticket_settlement.md             |  1 +
 scripts/check_db_concurrency.sh                  |  3 +-
 scripts/check_settlement.sh                      |  3 +-
 site/pages/aszf.html                             |  2 +-
 supabase/sql_checks/ticket_settlement_checks.sql | 48 +++++++++++++++++++++++-
 5 files changed, 53 insertions(+), 4 deletions(-)
```

**git status --porcelain (preview)**

```text
 M docs/core_logic/ticket_settlement.md
 M scripts/check_db_concurrency.sh
 M scripts/check_settlement.sh
 M site/pages/aszf.html
 M supabase/sql_checks/ticket_settlement_checks.sql
?? canvases/bets/late_tips.md
?? codex/codex_checklist/bets/late_tips.md
?? codex/goals/canvases/bets/fill_canvas_late_tips.yaml
?? codex/reports/bets/late_tips.md
?? codex/reports/bets/late_tips.verify.log
?? supabase/migrations/20261226210000_void_tips_after_kickoff.sql
```

<!-- AUTO_VERIFY_END -->
