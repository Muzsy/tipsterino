**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `ticket_settlement`
* **Kapcsolódó canvas:** `canvases/bets/ticket_settlement.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/bets/fill_canvas_ticket_settlement.yaml`
* **Futás dátuma:** 2026-12-25
* **Branch / commit:** `claude/project-thread-latlhb` (a #17, #18 és #19 PR-re épül)
* **Fókusz terület:** DB | Mixed

## 2) Scope
### 2.1 Cél
* A leadott szelvények automatikus lezárása, kifizetése és a felhasználó értesítése.

### 2.2 Nem-cél (explicit)
* Push értesítés, admin képernyő, távoli adatbázis módosítása.

## 3) Változások összefoglalója
* **DB:** `20261225160000_ticket_settlement.sql`, `ticket_settlement_checks.sql`, új párhuzamos próba.
* **Edge Function:** a `sync-fixtures` `results` feladata, eredmények a mintaadatban.
* **App:** végeredmény a szelvény részleteinél, értesítés a lezárásról, „Szelvények” szűrő.
* **Teljes út:** `scripts/check_settlement.sh`, a `CI - DB` része.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* `check_functions.sh`, az összes SQL-teszt, a párhuzamossági teszt és a `check_settlement.sh` helyi PostgreSQL 16, PostgREST és Deno ellen, pótolt Supabase-sémákkal: PASS.
* Valódi Supabase ellen a `CI - DB` futtatja.

## 5) DoD → Evidence Matrix
Migráció: `supabase/migrations/20261225160000_ticket_settlement.sql`. SQL-teszt: `supabase/sql_checks/ticket_settlement_checks.sql`.

| DoD pont | Státusz | Bizonyíték | Magyarázat | Ellenőrzés |
| --- | ---: | --- | --- | --- |
| #1 Együtt zárul, egyszer fizet | PASS | migráció `L89` | Szelvényenként külön visszavonható blokk, zárolás, egyedi főkönyvi hivatkozás. | SQL- és párhuzamossági teszt |
| #2 Nyert, vesztett, érvénytelen | PASS | migráció `L130` | A leírás példája: 100 × 1,85 × 3,40 = 629. | SQL-teszt |
| #3 Elmaradt, elhalasztott | PASS | migráció `L53` | Mind a 18 állapot a 48 óra előtt és után. | SQL-teszt |
| #4 Rendes játékidő | PASS | `supabase/functions/sync-fixtures/api_football.ts` | `score.fulltime`, nem `goals`. | `sync_test.ts` |
| #5 Látható = kifizetett | PASS | migráció `L179` | Az érvénytelen tipp a látható nyereményből is kiesik. | SQL-teszt |
| #6 Értesítés, végeredmény | PASS | `events_inbox_screen.dart`, `ticket_screen.dart` | Koppintásra a szelvény nyílik meg. | widget tesztek |
| #7 Riasztás | PASS | migráció `L246` | Tábla, napló és választható webhook. | SQL-teszt |
| #8 Teljes út | PASS | `scripts/check_settlement.sh` | Az ütemezett parancsokkal, mintaadaton. | `CI - DB` |

## 6) Lokalizáció
Új kulcsok magyarul és angolul: `event_ticket_*`, `eventsFilterTickets`, `ticket_tip_result`. Törölt: `eventsFilterChallenges`.

## 8) Advisory notes
* Éles API-hívás nem történt. Az állapotkódokat és a `score.fulltime` mezőt az első éles kulccsal ellenőrizni kell.
* Riasztás kiküldéséhez a Vaultban meg kell adni a `settlement_alert_url` címet; addig csak a táblában és a naplóban látszik.
* Ha egy meccset előrehoznak, és ezt a 30 perces frissítés későn hozza le, rövid ideig a kezdés után is lehet rá szelvényt leadni.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-25T13:19:30+00:00 → 2026-12-25T13:20:28+00:00 (58s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/bets/ticket_settlement.verify.log`
- git: `claude/project-thread-latlhb@b7b5a06`
- módosított fájlok (git status): 5

**git status --porcelain (preview)**

```text
?? canvases/bets/ticket_settlement.md
?? codex/codex_checklist/bets/ticket_settlement.md
?? codex/goals/canvases/bets/fill_canvas_ticket_settlement.yaml
?? codex/reports/bets/ticket_settlement.md
?? codex/reports/bets/ticket_settlement.verify.log
```

<!-- AUTO_VERIFY_END -->
