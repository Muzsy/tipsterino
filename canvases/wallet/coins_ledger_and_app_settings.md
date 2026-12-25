# TippCoin-főkönyv és módosítható beállítások

## 🎯 Funkció
Minden TippCoin-mozgás egy sor a főkönyvben, és az egyenleg mindig ennek az összege. Az összegek és határok a szerveren módosíthatók.

Nem cél: szelvény, kifizetés, admin képernyő, távoli adatbázis módosítása.

## 🧠 Fejlesztési részletek
### Megoldás
- `coins_ledger` és egyetlen írója, a `post_coin_transaction()`. A két bónuszfüggvény ezt hívja.
- A meglévő egyenlegek nyitó tételt kapnak.
- `app_settings` a határértékeknek, `app_settings_log` a módosítások naplójának. A bónuszösszegek a `reward_definitions` táblában maradnak.
- Napi bónusz: a párhuzamos második kérés megvárja az elsőt, és „Igényelve” választ kap.
- App: egyenlegkártya a főoldalon és a profilon, „Mozgások” képernyő húszas lapozással, a napi bónusz kártya induláskor is mutatja, ha a mai bónusz már igényelve van.

### Ákos által jóváhagyva (2026-12-25)
- A regisztrációs bónusz 500 TippCoin, szerveren módosítható.
- A tét, a legnagyobb nyeremény és a többi határ nem lehet beégetve az appba.

### Kockázat / rollback
Aki korábban 0 összegű regisztrációs bónuszt kapott, nem kapja meg utólag az 500-at. A főkönyv új migrációval vehető ki, az egyenlegek megmaradnak.

### DoD
- [x] #1 Minden mozgás egy sor, kliensről csak olvasható.
- [x] #2 Egy szerverfüggvény írja a főkönyvet és az egyenleget, egy tranzakcióban.
- [x] #3 Ugyanaz a hivatkozás nem könyvelhető kétszer.
- [x] #4 A bónuszok a főkönyvön át mennek, a meglévő egyenleg nyitó tételt kap.
- [x] #5 Egyenleg és mozgáslista az appban.
- [x] #6 A főkönyv összege párhuzamos hívások után is egyezik az egyenleggel.
- [x] #7 A beállítások a szerveren módosíthatók, ellenőrzöttek és naplózottak.

## 🌍 Lokalizáció
Új kulcsok: `wallet_*`, `event_adjustment_*`, `daily_bonus_body_available_amount` (EN + HU).

## 📎 Kapcsolódások
- `docs/data_model/coins_ledger_table_doc.md`
- `docs/data_model/app_settings_table_doc.md`
