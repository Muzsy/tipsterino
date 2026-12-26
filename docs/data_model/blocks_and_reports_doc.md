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

### Jelentések kezelése a zárt bétában
Moderátori képernyő a 7. szakaszban készül. Addig az adatbázis tulajdonosa a Supabase SQL-szerkesztőjében nézi át őket, naponta legalább egyszer, mert 24 órán belüli elbírálást ígérünk:

```sql
select r.id, r.created_at, p.nickname as jelentett, r.target_type, r.reason, r.note, r.content
from public.reports r
join public.profiles p on p.id = r.reported_user_id
where r.resolved_at is null
order by r.created_at;

update public.reports set resolved_at = now() where id = '...';
```

## Ellenőrzés
`supabase/sql_checks/blocks_and_reports_checks.sql`, `app/test/integration/safety_integration_test.dart`
