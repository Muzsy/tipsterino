# Meccsek és oddsok

## 🎯 Funkció
A felhasználó és a vendég a következő 7 nap meccseit látja a saját adatbázisból, 1X2 oddsokkal, és egy koppintással tippet választ.

Nem cél: szelvényképernyő és leadás (4. szakasz), eredmények és elszámolás (5. szakasz), távoli adatbázis módosítása.

## 🧠 Fejlesztési részletek
### Megoldás
- `leagues`, `fixtures`, `odds` tábla, kliens felől zárva; olvasás a `list_upcoming_fixtures()` függvénnyel.
- `sync-fixtures` Edge Function, 30 percenkénti cron feladattal. API-kulcs nélkül, külön bekapcsolva mintaadatot tölt.
- A fogadás zárása és az odds elavulása a közös `app_settings` értékeiből jön.
- App: `matches` feature és alsó menüpont, nap- és bajnokságszűrő, a kiválasztott tippek sávja a `bets` feature-ben.

### Feltételezések, később módosíthatók
- Induló bajnokságok: NB I, Bajnokok Ligája, Premier League, La Liga, Serie A, Bundesliga, Ligue 1.
- Fogadóiroda: William Hill (7), a régi app alapértéke.

### Kockázat / rollback
Az API-Football válaszait kulcs hiányában csak a régi app kódja és az útmutatójuk alapján ismerjük, éles hívás nem történt. Az ütemezés a két Vault-érték törlésével leállítható, a táblák új migrációval vehetők ki.

### DoD
- [ ] #1 A táblákat csak a szerver írja és olvassa.
- [ ] #2 Ütemezett Edge Function tölti az adatokat; a kulcs nem kerül az appba.
- [ ] #3 Csak 1X2 piac, kiválasztott bajnokságokkal.
- [ ] #4 Meccslista nap- és bajnokságszűrővel, a szűrő megmarad.
- [ ] #5 A lista a saját adatbázisból jön, és látszik az odds frissítésének ideje.
- [ ] #6 Egy meccsről egy tipp; elavult oddsú vagy lezárt meccs nem választható.

## 🧪 Tesztállapot
SQL-teszt, Deno-tesztek, unit- és widget tesztek, élő teszt a `CI - DB`-ben.

## 🌍 Lokalizáció
Új kulcsok: `matchesTab`, `matches_*`, `bet_slip_*` (EN + HU).

## 📎 Kapcsolódások
- `docs/data_model/fixtures_and_odds_table_doc.md`
- `docs/setup/fixtures_sync.md`
