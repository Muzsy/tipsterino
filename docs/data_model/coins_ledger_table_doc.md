# Supabase – `coins_ledger` tábla

## 🎯 Funkció
A TippCoin-mozgások főkönyve: minden jóváírás és levonás egy végleges sor. Az egyenleg (`user_stats.tippcoins`) ennek az összege.

## 🧠 Szabályok
- Egyetlen író van: `public.post_coin_transaction(p_user_id, p_type, p_amount, p_reference_id, p_note)`. Ugyanabban a tranzakcióban írja a sort és az egyenleget. Kliens és `service_role` nem hívhatja, csak adatbázis-függvény.
- A `(user_id, type, reference_id)` hármas egyedi. Ismételt hívás nem könyvel újra, `posted = false` a válasz.
- Hibakódok: `TC001` kevés egyenleg, `TC002` a hivatkozás már más összeggel szerepel.
- A sor nem módosítható, és csak a fiók törlésével együtt törlődik.
- Commitkor az adatbázis ellenőrzi, hogy az egyenleg egyezik-e az utolsó sor `balance_after` értékével. Emiatt az egyenleg kézi átírása is elbukik.
- A felhasználó csak a saját sorait olvashatja, vendég semmit.

## Típusok
| type | Előjel | `reference_id` |
| --- | --- | --- |
| `opening_balance` | + | `opening_balance` |
| `signup_bonus` | + | `signup_bonus` |
| `daily_bonus` | + | a bónusz napja (UTC, `ÉÉÉÉ-HH-NN`) |
| `stake` | − | a szelvény azonosítója |
| `payout` | + | a szelvény azonosítója |
| `refund` | + | a szelvény azonosítója |
| `rescue` | + | a szelvény azonosítója; VAR, `docs/core_logic/shop.md` |
| `adjustment` | + vagy − | a javítás azonosítója, `note` kötelező |

A `stake` sort a `submit_ticket()` írja, a szelvénnyel egy tranzakcióban.

## Kézi javítás
A Supabase SQL Editorban, az indoklást a felhasználó is látja:

```sql
select public.admin_adjust_tippcoins('<user_id>', 100, 'Az indoklás szövege');
```

## 🧪 Tesztek
- `supabase/sql_checks/coins_ledger_checks.sql`
- `scripts/check_db_concurrency.sh` (párhuzamos hívások)
- `app/test/integration/wallet_integration_test.dart` (élő Supabase)
