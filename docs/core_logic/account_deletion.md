# Fióktörlés

- Képernyő: Beállítások, „Fiók törlése” (`/settings/delete-account` útvonal a profil alatt, név szerint `deleteAccount`). Leírja a következményeket, majd jelszót és megerősítést kér.
- Szerver: `public.delete_own_account(p_password)`. A jelszót a szerver ellenőrzi. Rossz jelszónál semmi sem törlődik; 5 perc alatt 5 próbálkozás engedélyezett.
- A törlés az `auth.users` sort törli. Minden felhasználóhoz kötött tábla `ON DELETE CASCADE` kapcsolattal követi: profil, egyenleg és mozgásai, szelvények, barátok, üzenetek, értesítések. **Új, felhasználóhoz kötött táblánál is ez kötelező**; a `supabase/sql_checks/account_deletion_checks.sql` ellenőrzi, hogy nem marad hivatkozás a törölt felhasználóra.
- A nyitott szelvény tétje nem jár vissza, mert az egyenleg is megszűnik.
- Törlés után a felhasználónév és az e-mail-cím újra regisztrálható.

## Törlés az app nélkül
A Google Play egy webcímet is kér, ahol a törlés az app nélkül is kérhető. Ez a `site/pages/fioktorles.html`, közzététel után `https://tipsterino.hu/fioktorles/`. A kérelmek e-mailben jönnek, a teendő a `docs/setup/website.md` fájlban van.
