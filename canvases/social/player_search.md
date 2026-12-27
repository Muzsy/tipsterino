# Játékosok keresése felhasználónév alapján

## 🎯 Funkció
A Barátok oldal keresője minden játékos között keresett, de a főoldali kártya, a barát hozzáadása ikon és az üres lista gombja csak a meghívólinkhez vezetett. A meglévő barátra „Nincs találat” jött.

## 🧠 Fejlesztési részletek
A közös `FriendSearch` widget mindkét oldalon ott van. A keresés a `search_players` függvényé, az ismert azonosítók nevét a `get_public_profiles` adja. A `public_profiles` nézet közvetlen olvasása megszűnik.

### Kockázat / rollback
A már nyitott, régi oldal a kiadás után újratöltésig nem látja a barátok nevét. Visszavonás: a PR visszafordítása, és `grant select on public.public_profiles to authenticated`.

### DoD
- [ ] #1 A Barátok és a „Barátok hozzáadása” oldalon bármelyik játékos megtalálható a felhasználóneve alapján, és egy gombbal barátnak jelölhető.
- [ ] #2 Barát nélküli fióknál a kereső és a meghívólink együtt látszik.
- [ ] #3 A teljes névsor vendégként és bejelentkezve sem tölthető le.
- [ ] #4 Letiltott pár nem találja meg egymást, a privát profil neve igen.
- [ ] #5 320 és 390 képpont szélesen, mind a hat kinézetben elfér.

## 🧪 Tesztállapot
Widgettesztek, SQL-ellenőrzés, integrációs teszt, képernyőképek.

## 🌍 Lokalizáció
Új kulcsok (HU, EN): `friends_search_title`, `friends_search_intro`, `friends_add`, `friends_error_search_limited`, `invites_send_link`.

## 📎 Kapcsolódások
- `docs/data_model/profiles_table_doc.md`
- `docs/core_logic/invites.md`
