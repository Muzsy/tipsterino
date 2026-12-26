# Magyar rendszerlevelek

## 🎯 Funkció
Az app két levelet küld: a regisztráció megerősítését (újraküldéskor is) és az új jelszó beállítását. Eddig a Supabase angol alapszövegével mentek ki.

Nem cél: angol változat az angol nyelvű felhasználóknak, értesítés a jelszó megváltozásáról.

## 🧠 Fejlesztési részletek
### Megoldás
- A szövegek a `supabase/templates/` mappában vannak. Helyben a `config.toml` hivatkozik rájuk, a szerveren a belépési szolgáltatás a példány saját Caddyjétől kéri le őket, belső hálózaton.
- A levélben nincs felhasználónév, mert azt a regisztráló írja be, és idegen címre így saját szöveget küldhetne.
- A `vps_release.sh` csak akkor indít újra szolgáltatást, ha a beállítása vagy egy szöveg megváltozott.

### Kockázat / rollback
Visszavonás: a változtatás visszaállítása és új kiadás.

### DoD
- [ ] #1 A regisztráció megerősítése és az új jelszó levele magyar, a gomb és a kiírt cím is működik.
- [ ] #2 A szöveg egy helyen van, a helyi fejlesztés és a szerver ugyanazt használja.
- [ ] #3 Hiányzó szöveg nem akadályozza a regisztrációt.
- [ ] #4 A kiadás felviszi a megváltozott szolgáltatás-beállításokat is.

## 🧪 Tesztállapot
Próba helyi Supabase-példányon, levélfogóval.

## 🌍 Lokalizáció
Csak magyar szöveg.

## 📎 Kapcsolódások
- `docs/setup/vps_supabase.md`
