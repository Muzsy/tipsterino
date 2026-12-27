# Meccsadatok, tabella, góllövőlista, csapatcímerek

## 🎯 Funkció
A meccsek részletei, a bajnokságok tabellája és góllövőlistája, a csapatok címere. A szerver letölti és tárolja, az app a tabellát, a góllövőket és a címereket mutatja.

Nem cél: a meccslap képernyője, élő állás.

## 🧠 Fejlesztési részletek
A szabályok: `docs/core_logic/match_data.md`. Két kapcsoló van, alapból mindkettő 0: `match_data_enabled`, `club_crests_enabled`.

### Kockázat / rollback
Bekapcsolva több API-hívás fogy, az ingyenes csomag a meccsadatot nem adja. A címerek jogát az API nem adja át, ezért külön kapcsolhatók. Visszaállítás: a kapcsoló 0-ra állítása.

### DoD
- [ ] #1 Kikapcsolva nincs letöltés, és az appban semmi nem látszik.
- [ ] #2 A letöltés csak esedékes meccset, tabellát, címert kér, egymás után kétszer nem.
- [ ] #3 A hibás vagy üres válasz a meglévő adatot nem rontja el.
- [ ] #4 Bekapcsolva vendég is látja a tabellát, a góllövőket és a címereket; hiányzó címernél a rajzolt mez marad.

## 🧪 Tesztállapot
`supabase/sql_checks/match_data_checks.sql`, `supabase/functions/sync-fixtures/match_data_test.ts`, `app/test/widget/league_test.dart`

## 🌍 Lokalizáció
`league_…` kulcsok magyarul és angolul. A szerver kódot és adatot ad; a tabella csoportneve az API angol szövege.

## 📎 Kapcsolódások
- `docs/setup/fixtures_sync.md`
