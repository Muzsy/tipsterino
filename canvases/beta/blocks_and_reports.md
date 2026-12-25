# Tiltás, jelentés és a barátlista pótlásai

## 🎯 Funkció
A felhasználó letilthat másokat, jelenthet kapott üzenetet és profilt, és látja az olvasatlan üzenetek számát.

Nem cél: moderátori képernyő, értesítés a döntésről és fórum (7. szakasz), más felhasználó profiloldala (következő PR).

## 🧠 Fejlesztési részletek
### Megoldás
- A `blocks` és a `reports` tábla a kliensnek zárt, csak SECURITY DEFINER függvényeken át érhető el.
- A `public_profiles` nézet a letiltott párokat kölcsönösen elrejti; a barátkérést trigger utasítja el, üzenethez pedig barátság kell.
- A csevegés fejlécében a barát neve és avatarja áll, a menüből tiltható és jelenthető, a kapott üzenet hosszú nyomással jelenthető.
- A keresőben a bejövő kérés elfogadható, a saját kérés visszavonható.

### Kockázat / rollback
A `public_profiles` nézet minden profil-lekérdezést érint. Visszavonás: a nézet korábbi változata új migrációval.

### DoD
- [ ] #1 Tiltás után a két fél sehol sem látja egymást, és nem küldhet kérést vagy üzenetet.
- [ ] #2 A letiltott nem tudja lekérdezni a tiltást.
- [ ] #3 Csak kapott üzenet jelenthető, ugyanaz egyszer, és a jelentésben csak az az üzenet szerepel.
- [ ] #4 A barátság megszűnésekor a mező letilt, a szöveg megmarad; hálózati hibánál „Újra” gomb van.
- [ ] #5 A letiltott felhasználók listája a beállításokból nyílik, és feloldható.
- [ ] #6 A barátlista mutatja az olvasatlan üzenetek számát.

## 🧪 Tesztállapot
SQL-ellenőrzés, widget-tesztek, élő teszt a `CI - DB`-ben.

## 🌍 Lokalizáció
Új kulcsok magyarul és angolul: `safety_*`, `friends_withdraw_*`, `friends_unread`. Javított szöveg: `friends_remove_confirm_message`, `chat_error_not_friends`.

## 📎 Kapcsolódások
- `docs/data_model/blocks_and_reports_doc.md`
- `docs/qa/db_checks.md`
