# Meccslista és saját bajnokságok

A következő 7 nap meccsei naponként, azon belül bajnokságonként.

- **Saját bajnokság:** a csillaggal jelöltek. Ezek elöl vannak és nyitva, a többi a „További bajnokságok” alatt egy-egy összecsukott sor. Egy koppintás nyit és zár.
- **Aki még nem választott:** a szerver kiemelt bajnokságai a sajátjai (`leagues.is_featured`).
- **Felső sor:** egyetlen sor, a bajnokságok gombja és a napok. A gomb a választót nyitja: kereső (névre és országra, ékezet nélkül is), csillagok, és a bajnokság nevére koppintva csak az látszik.
- **Tárolás:** a választás a készüléken marad (`own_leagues`), mint a szűrő. Ha a fiókhoz kerülne, az adatkezelési tájékoztatóba is bele kell írni.
- **Máshol:** a főoldal mai meccsei között a saját bajnokságok elsőbbséget kapnak, az új kihívásnál elöl vannak.
- Ha a bajnokságok listája nem tölthető le, minden bajnokság nyitva látszik.

Ellenőrzés: `app/test/widget/matches_screen_test.dart`, `app/test/unit/leagues_test.dart`
