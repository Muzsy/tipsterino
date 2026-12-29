# `tickets`, `ticket_tips`

## 🎯 Funkció
A leadott szelvények és tippjeik. Kliens egyik táblát sem éri el közvetlenül: függvényen át ad le és olvas.

## 🧠 Fejlesztési részletek
| Tábla | Kulcs | Tartalom |
| --- | --- | --- |
| `tickets` | `id` | felhasználó, kérésazonosító, tét, össz-odds (kerekítetlen), várható nyeremény, állapot, kifizetés, a leadáskori `payout_max`, `postponed_wait_hours` és `min_profit` |
| `ticket_tips` | szelvény + meccs | kimenetel, rögzített odds, a leadáskori kezdés, a tipp állapota |

- **Szelvény állapota:** `open`, `won`, `lost`, `refunded`. Nyitott szelvénynek nincs `payout` és `settled_at` értéke, a többinek kötelező.
- **Tipp állapota:** `open`, `won`, `lost`, `void`.
- **Jogosultság:** `anon` és `authenticated` semmit, `service_role` csak olvas. Az állapotot csak a `settle_tickets()` írja (`docs/core_logic/ticket_settlement.md`).

### `submit_ticket(p_request_id, p_stake, p_tips)`
`p_tips`: `[{"fixture_id": 1, "outcome": "home", "odds": 1.85}]`. Az `odds` az, amit a felhasználó látott; a szerver csak összeveti a sajátjával.

- A felhasználó a munkamenetből, az odds az `odds` táblából, minden határérték az `app_settings` táblából jön.
- A szelvény, a tippek és a tét könyvelése egy tranzakció.
- Ugyanaz a `p_request_id` ugyanazt a szelvényt adja vissza, párhuzamos hívásnál is. Más tartalommal `TC003` hiba.
- **Legkisebb tét az oddshoz:** a lefelé kerekített nyeremény legalább 1 TippCoinnal több legyen a tétnél, vagyis a tét legalább 1 / (össz-odds − 1), felfelé kerekítve: 1,08-nál 13. Kisebb tétnél `stake_out_of_range` a válasz, a `min` ilyenkor ez az érték. Az app ugyanezt előre kiszámolja (`BetSlip.minWinningStake`).
- Ismeretlen mező vagy hibás típus: `22023` hiba.

Válasz: `{"status": "accepted", "ticket": {…}}` vagy `{"status": "rejected", "reason": …}`.

| `reason` | További mezők |
| --- | --- |
| `no_tips`, `duplicate_fixture` | – |
| `too_many_tips` | `limit` |
| `stake_out_of_range` | `min`, `max` |
| `tips_unavailable` | `tips`: meccsenként `problem` (`closed`, `odds_stale`, `odds_changed`) és változásnál az új `odds` |
| `insufficient_balance` | `balance` |

### Olvasás
- `list_tickets(p_settled, p_limit, p_after_at, p_after_id)`: a saját szelvények. A nyitottak a legközelebbi kezdés, a lezártak a lezárás ideje szerint. A következő oldal az utolsó szelvény rendezési idejétől és azonosítójától folytatódik.
- `get_ticket(p_ticket_id)`: egy saját szelvény, másé esetén `null`.
- Az érvénytelen tipp 1,00-s oddsszal számít, ezért a `total_odds` és a `potential_payout` ilyenkor kisebb a táblában tárolt, leadáskori értéknél.
- A tippeknél a `home_goals` és `away_goals` a rendes játékidő eredménye, a meccs végéig `null`.

## 🧪 Tesztállapot
- `supabase/sql_checks/tickets_checks.sql`
- `scripts/check_db_concurrency.sh`
- `app/test/integration/tickets_integration_test.dart` (élő Supabase)

## 📎 Kapcsolódások
- `docs/core_logic/ticket_settlement.md`
- `docs/data_model/coins_ledger_table_doc.md`
- `docs/data_model/fixtures_and_odds_table_doc.md`
- `docs/data_model/app_settings_table_doc.md`
