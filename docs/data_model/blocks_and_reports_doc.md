# Tiltás és jelentés

## Tiltás: `public.blocks`
- A kliens nem olvassa és nem írja a táblát, csak a függvényeket hívja: `block_user`, `unblock_user`, `list_blocked_users`. A letiltott így nem tudja lekérdezni a tiltást.
- Tiltáskor a barátság és a függő kérés törlődik. A saját, elutasított kérés megmarad, különben a tiltás és feloldás új kérést tenne lehetővé.
- A `public_profiles` nézet a két felet kölcsönösen elrejti. Kijelentkezve a név továbbra is látszik, mert a nézet vendégnek is olvasható.
- **Minden új, más felhasználót mutató funkciónak** (ranglista, fórum) a `public_profiles` nézetből kell dolgoznia, vagy magának kell szűrnie a tiltásokra.

## Jelentés: `public.reports`
- A `report_content` függvény veszi fel. Kapott üzenet, más profilja, a saját csapat chatjének látható üzenete (`team_message`) és a csapat neve (`team`, a kapitányhoz rögzül) jelenthető, óránként legfeljebb 20.
- Okok: `spam`, `offensive`, `off_topic`, `other` (megjegyzéssel).
- A sor tartalmazza a jelentett üzenet másolatát. A beszélgetés többi része nem kerül bele.
- Ugyanaz az üzenet egyszer, ugyanaz a profil és csapatnév a lezárásig egyszer jelenthető.

### Jelentések kezelése
A kezelőfelületen (`/admin`), naponta legalább egyszer, mert 24 órán belüli elbírálást ígérünk. Leírás: `docs/core_logic/admin.md`.

## Ellenőrzés
`supabase/sql_checks/blocks_and_reports_checks.sql`, `app/test/integration/safety_integration_test.dart`
