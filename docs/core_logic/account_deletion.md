# Fióktörlés

- Képernyő: Beállítások, „Fiók törlése” (`/settings/delete-account` útvonal a profil alatt, név szerint `deleteAccount`). Leírja a következményeket, majd jelszót és megerősítést kér.
- Szerver: `public.delete_own_account(p_password)`. A jelszót a szerver ellenőrzi. Rossz jelszónál semmi sem törlődik; 5 perc alatt 5 próbálkozás engedélyezett.
- A törlés az `auth.users` sort törli. Minden felhasználóhoz kötött tábla `ON DELETE CASCADE` kapcsolattal követi: profil, egyenleg és mozgásai, szelvények, barátok, üzenetek, értesítések. **Új, felhasználóhoz kötött táblánál is ez kötelező**; a `supabase/sql_checks/account_deletion_checks.sql` ellenőrzi, hogy nem marad hivatkozás a törölt felhasználóra.
- A nyitott szelvény tétje nem jár vissza, mert az egyenleg is megszűnik.
- Törlés után a felhasználónév és az e-mail-cím újra regisztrálható.

## Áruházi követelmény, még hiányzik
A Google Play az alkalmazáson belüli törlés mellett egy webcímet is kér, ahol a törlés az app nélkül is kérhető. Ehhez nyilvános oldal és kapcsolattartási cím kell; a zárt béta áruházi feltöltése előtt kell elkészülnie.
