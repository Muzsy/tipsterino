# Meccslista és saját bajnokságok

A következő 7 nap meccsei naponként, azon belül bajnokságonként.

- **Saját bajnokság:** a csillaggal jelöltek. Ezek elöl vannak és nyitva, a többi a „További bajnokságok” alatt egy-egy összecsukott sor. Egy koppintás nyit és zár.
- **Aki még nem választott:** a szerver kiemelt bajnokságai a sajátjai (`leagues.is_featured`).
- **Felső sor:** egyetlen sor, a bajnokságok gombja és a napok. A gomb a választót nyitja: kereső (névre és országra, ékezet nélkül is), csillagok, és a bajnokság nevére koppintva csak az látszik.
- **Tárolás:** a választás a fiókhoz tartozik (`profiles.own_leagues`), másolat a készüléken. Betöltés és mentés ugyanúgy, mint a kinézetnél (`display_settings.md`): a fiók értéke felülírja a készülékét, a sikertelen mentést a következő betöltés pótolja, a vendégként választott csillagok belépéskor az üres fiókra kerülnek, és közös készüléken a következő felhasználó nem örökli őket. Megvalósítás: `own_leagues_provider.dart`.
- **Máshol:** a főoldal mai meccsei között a saját bajnokságok elsőbbséget kapnak, az új kihívásnál elöl vannak.
- Ha a bajnokságok listája nem tölthető le, minden bajnokság nyitva látszik.

Ellenőrzés: `app/test/widget/matches_screen_test.dart`, `app/test/unit/leagues_test.dart`, `app/test/widget/own_leagues_test.dart`, `supabase/sql_checks/own_leagues_on_account_checks.sql`
