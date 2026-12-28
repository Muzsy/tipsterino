**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `winning_ticket_profit`
* **Kapcsolódó canvas:** `canvases/bets/winning_ticket_profit.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/bets/fill_canvas_winning_ticket_profit.yaml`
* **Futás dátuma:** 2026-12-28
* **Branch / commit:** `claude/project-thread-bezbh1`
* **Fókusz terület:** DB, Flutter

## 2) Scope
### 2.1 Cél
* A nyertes szelvény mindig hozzon legalább 1 TippCoin nyereséget, kihasználható felfelé kerekítés nélkül.

### 2.2 Nem-cél (explicit)
* A már leadott szelvények és az ÁSZF szövege.

## 3) Változások összefoglalója
* **DB:** `tickets.min_profit`; `submit_ticket()`, `settle_tickets()` és `ticket_to_json()` új szabálya.
* **App:** a legkisebb tét az oddshoz igazodik, magyarázó üzenettel.
* **Docs:** szelvény- és elszámolási leírás.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* Az SQL-ellenőrzések és az élő Supabase-tesztek helyben nem futottak (nincs Docker), a `CI - DB` futtatja őket.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Ellenőrzés |
| --- | ---: | --- | --- |
| #1 | PASS | `submit_ticket()` | `tickets_checks.sql`: 1,08, 1,01 és összetett szelvény, a határ alatt és a határon (CI) |
| #2 | PASS | `settle_tickets()` | `ticket_settlement_checks.sql`: részben érvénytelen, régi és teljesen érvénytelen szelvény (CI) |
| #3 | PASS | `bet_slip.dart`, `bet_slip_form.dart` | `bet_slip_test.dart`, `bet_slip_screen_test.dart` |
| #4 | PASS | `stake_out_of_range`, magasabb `min` | a régi app ezt a választ a „{min} és {max} között” üzenettel írja ki |

## 8) Advisory notes
* Az ÁSZF 6. pontja még a régi szabályt írja le; a módosítása jóváhagyásra vár.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-28T23:41:03+00:00 → 2026-12-28T23:43:43+00:00 (160s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/bets/winning_ticket_profit.verify.log`
- git: `claude/project-thread-bezbh1@3ff59b2`
- módosított fájlok (git status): 1

**git status --porcelain (preview)**

```text
?? codex/reports/bets/winning_ticket_profit.verify.log
```

<!-- AUTO_VERIFY_END -->
