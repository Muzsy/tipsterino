# Jelszó-visszaállítás és regisztrációs pótlások

## 🎯 Funkció
A felhasználó e-mailben kapott linkkel új jelszót állíthat be, és csak 18+ nyilatkozattal regisztrálhat.

Nem cél: webes visszaállítás (8. szakasz), az ÁSZF és az adatkezelési szabályzat szövege, távoli projekt beállítása.

## 🧠 Fejlesztési részletek
### Megoldás
- `/auth/forgot-password` kéri a levelet, `/auth/callback/reset` váltja be a linket és menti az új jelszót.
- A jelszószabályok egy helyen, a `PasswordPolicy` osztályban vannak; a jelszómező közös, rejtett és felfedhető.
- A regisztrációhoz a szerver is megköveteli a három hozzájárulást, és az időpontot a `profiles.consented_at` tárolja.
- A bejelentkezés és a jelszómentés hibái a felhasználó nyelvén jelennek meg.

### Kockázat / rollback
A migráció után a régi appverzióból nem lehet regisztrálni, mert nem küldi a hozzájárulásokat. Visszavonás: a trigger korábbi változata új migrációval.

### DoD
- [ ] #1 Az elfelejtett jelszó a kéréstől az új jelszavas belépésig végigvihető.
- [ ] #2 A kérés nem árulja el, hogy létezik-e a cím.
- [ ] #3 Lejárt vagy használt linknél új kérhető.
- [ ] #4 A jelszómező alapból rejtett, és felfedhető.
- [ ] #5 18+ nyilatkozat, ÁSZF és adatkezelés nélkül nem jön létre fiók.
- [ ] #6 Ha a nevet közben lefoglalták, a regisztráció a 2. lépéshez tér vissza.

## 🧪 Tesztállapot
Unit-, widget- és SQL-tesztek; élő teszt valódi levéllel a `CI - DB`-ben.

## 🌍 Lokalizáció
Új kulcsok magyarul és angolul: `auth_forgot_password_*`, `auth_reset_password_*`, `auth_error_*`, `auth_password_show/hide`, `auth_consent_adult_label`, `common_retry`.

## 📎 Kapcsolódások
- `docs/core_logic/authentication_flow.md`
- `docs/setup/supabase_configuration.md`
- `docs/data_model/profiles_table_doc.md`
