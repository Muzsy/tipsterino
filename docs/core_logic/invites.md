# Meghívólink

Mindenkinek van egy cserélhető kódja. Aki ezzel regisztrál, a címe megerősítése után barátkérést kap a meghívótól, és elfogadhatja vagy elutasíthatja. TippCoin és XP nem jár érte, mert több fiók nyitására csábítana.

A link alakja: `https://tipsterino.hu/meghivo/<kód>`. Az oldalt a webes app adja (`InviteLandingScreen`). Vendégnek regisztrációt és belépést, tagnak barátkérést ajánl. A telefonos app helyett egyelőre mindig a böngésző nyílik meg: az Android App Linkhez a kiadási aláíró kulcs ujjlenyomata kell a `/.well-known/assetlinks.json` fájlban.

A saját link a „Barátok hozzáadása” oldalon van, amely a Barátok képernyőről és a főoldalról nyílik. Az oldal tetején bármelyik játékos megkereshető a felhasználóneve alapján (`docs/data_model/profiles_table_doc.md`). Onnan megosztható, másolható és cserélhető.

| Függvény | Ki hívhatja | Feladat |
| --- | --- | --- |
| `get_invite_code()` | bejelentkezett | a saját kód, az első híváskor jön létre |
| `replace_invite_code()` | bejelentkezett | új kód; a korábbi linkek megszűnnek |
| `get_invite(kód)` | vendég is | a meghívó neve és avatarja a link oldalához, ismeretlen kódnál `null` |
| `redeem_invite(kód)` | bejelentkezett | meglévő tag nyitja meg a linket: `requested`, `exists`, `self`, `invalid` vagy `rate_limited` |

## Szabályok
- **Regisztráció:** az app a kódot `invite_code` néven küldi a regisztrációs adatok között. Egyszer, az e-mail-cím első megerősítésekor érvényesül.
- Hibás, lecserélt vagy hiányzó kód, illetve bármilyen hiba a barátkérésben nem akasztja meg a regisztrációt.
- **Tiltás:** letiltott pár között nincs kérés. A válasz ilyenkor ugyanaz, mint a hibás kódnál, hogy a tiltás ne derüljön ki.
- A kód 10 véletlen karakter, a beváltás óránként 20 próbálkozásra korlátozott.
- Fióktörléskor a kód is törlődik.

## Csapatmeghívó
A `team` típusú kód csapatba hív: `docs/core_logic/teams.md`. A `get_invite` ilyenkor a csapat nevét és létszámát is adja, a `redeem_invite` helyett pedig a `join_team` váltja be. Az oldal és a regisztráció ugyanaz, a csapatlink a csapat oldaláról küldhető. A `cup` típusú kód baráti kupába hív, és a `join_cup` váltja be: `docs/core_logic/cups.md`.

## Ellenőrzés
`supabase/sql_checks/invites_checks.sql`, `app/test/integration/invites_integration_test.dart`
