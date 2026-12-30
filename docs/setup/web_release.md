# A böngészős verzió kiadása

Az indulás teljes sorrendje: `docs/setup/launch.md`.

A `https://tipsterino.hu` gyökerében az alkalmazás fut, mellette a jogi oldalak (`docs/setup/website.md`). Ugyanabból a Flutter-kódból készül, mint az androidos app, és a VPS-en a példány saját Caddyje szolgálja ki (`docs/setup/vps_supabase.md`).

## Fejlesztés
```bash
./scripts/flutter.sh run -d chrome --web-hostname 127.0.0.1 --web-port 3000
```
A 3000-es port kell, mert a helyi Supabase csak erre a címre küld vissza a levelekből. A `supabase/config.toml` módosítása után a helyi Supabase-t újra kell indítani.

## Kiadás
```bash
./scripts/vps_release.sh teszt   # https://teszt.tipsterino.hu
./scripts/vps_release.sh eles    # https://tipsterino.hu
```
Az `eles` csak azt a változatot fogadja el, amely a próbaoldalon már fut. A parancs az adatbázist és a függvényt is frissíti, részletek: `docs/setup/vps_supabase.md`. A szerver címét és az `ANON_KEY` értékét a szerverről olvassa ki. Az `eles` kiadáshoz ki kell tölteni a `site/operator.json` fájlt (`docs/setup/website.md`); a próbaoldalon a hiányzó adatok kiemelve látszanak.

A `www.tipsterino.hu` a `tipsterino.hu`-ra irányít át. Ugyanígy a `tipsterino.com` is, ha már meg van véve, de szándékosan csak ideiglenesen, mert később a külföldi oldal címe lesz (`docs/setup/launch.md`). A böngészők a következő megnyitáskor az új változatot töltik be. Akinél nyitva maradt a lap, az egy kis sávot kap a képernyő alján, és onnan egy koppintással újratöltheti.

**Az újratöltést ajánló sáv:** a `build_web.sh` ugyanazt a kiadásazonosítót (az appot utoljára módosító commitot) írja az appba és a `version.json` fájlba. A nyitott lap tízpercenként, és amikor a játékos visszatér rá, összeveti a kettőt. Csak az öt fő oldalon jelenik meg, a főoldalon és a meccseknél akkor sem, ha van megkezdett szelvény. Magától sosem tölt újra. A csak a szervert vagy a dokumentációt érintő kiadás nem jelez.

Csak a fájlok elkészítése, feltöltés nélkül: `app/.env.production` a minta alapján, majd `./scripts/build_web.sh`, az eredmény a `build/www`.

## Amire figyelni kell
- **Levelek linkjei:** a szerver `ADDITIONAL_REDIRECT_URLS` értékében benne kell lennie a `https://tipsterino.hu/auth/callback` és a `https://tipsterino.hu/auth/callback/reset` címnek, különben a link a kezdőlapra visz.
- **Megerősítés és jelszó-visszaállítás:** a weboldalon kért link bármelyik böngészőben működik, és be is léptet. Az androidos appban kért jelszó-visszaállító link csak azon az eszközön jó, a megerősítő link máshol is megerősít, de ott külön be kell lépni. A levelek sablonja a `SITE_URL` alapján dönt, ezért annak pontosan a weboldal címének kell lennie, záró `/` nélkül.
- **Ikon és előnézet:** a kacsintó labda, a rajza és a méretek a `docs/architect/style_guide.md` „Logó” részében. Ugyanezen a néven cserélhetők az `app/web/icons/` mappában: `apple-touch-icon.png` (180 × 180, átlátszóság nélkül), `Icon-*.png`, valamint a `link-preview.png` (1200 × 630), amelyet a csevegőappok a megosztott link mellett mutatnak. Az előnézet a `https://tipsterino.hu` címről tölti a képet, ezért a jelszóval védett próbaoldalon nem látszik.
- **iPhone kezdőképernyője:** az ikon a kép kevesebb színnel mentett másolataként az `index.html` fájlban van (`data:` cím), mert az iOS 27 a letöltendő ikon helyett sokszor egy betűt rajzol. Ha az `apple-touch-icon.png` változik, ezt is cseréld. Az induláskor látható képet az `app/web/startup-image.js` rajzolja a telefon képernyőméretére, a töltőképernyő mintájára. Az iPhone mindkettőt az ikon kitételekor menti el: változás után az ikont törölni kell, és újra kitenni.
- **Kitétel a kezdőképernyőre:** a Beállításokból indul, a főoldalon szándékosan nincs róla felhívás. Ahol a böngésző felkínálja a telepítést (Android: Chrome, Samsung Internet, Edge), egy koppintás a saját ablakát nyitja meg; az ajánlatát az `app/web/install-prompt.js` teszi el, mert az app indulása előtt is megjöhet. A Chrome ezt csak legalább egy koppintás és fél perc használat után küldi el ([feltételek](https://web.dev/articles/install-criteria)). iPhone-on és a többi böngészőben ilyen ablak nincs, ott képes útmutató jelenik meg. A lépéseket az `install_guide.dart` választja ki a böngésző és a Safari verziója szerint: új iOS-nél nézd át. Más appban (például Messengerben) megnyitva előbb a böngészőbe küld.
- **Üres képernyő ellen:** az `app/web/startup-guard.js` az első képkockáig meghagyja a töltőképernyőt, és ha az app 20 másodperc alatt vagy hiba miatt nem indul el, újratöltő gombot mutat. Ha a telefon a háttérben elveszi az oldaltól a grafikus kapcsolatot (WebGL), a Flutter Safariban fehéren maradna, ezért ilyenkor visszatéréskor újratölti az oldalt. Az 5xx-es választ a Caddy az `app/web/error.html` oldallal küldi. Új nyelvnél mindkét fájlba kell a szöveg.
- **Google:** a böngésző nem kapcsolódik a Google-hoz. A betűtípus a csomagban van, a ritka betűket és az emojikat a mi szerverünk kéri le a látogató adatai nélkül (`/fallback-fonts/`).
- **Tiltott külső címek:** a Caddyfile `Content-Security-Policy` sora csak a saját szervereinket és a Sentry EU-s címét engedi. Új külső szolgáltatást ide is fel kell venni.

## Hibajelentés
Az app a Sentryt használja. A Sentry-szervezet az EU-ban tárolja az adatokat; ezt a létrehozásakor kell kiválasztani. A `SENTRY_DSN` titok nélkül kikapcsolva marad, és semmit sem küld. Elküldött adat: a hiba, a hívási lánc, az eszköz típusa és az app verziója. A felhasználó adatait és a naplósorokat nem csatolja, a kapcsolati hibákat kihagyja. A szerver hibaüzenete ritkán tartalmazhat beírt értéket. A Sentry projektjében kapcsold ki az IP-cím tárolását (Security & Privacy). A használatát az adatkezelési tájékoztató már tartalmazza. Kiadáskor így kell megadni: `SENTRY_DSN=… ./scripts/vps_release.sh eles`.

## Ellenőrzés kiadás után
1. `https://tipsterino.hu/matches` közvetlenül megnyitva is a meccseket mutatja.
2. `https://tipsterino.hu/aszf/`, `/en/terms/`, `/adatkezeles/`, `/fioktorles/` és `/impresszum/` bejelentkezés nélkül megnyílik.
3. Regisztráció, megerősítő levél, belépés, jelszó-visszaállítás.
4. Szelvény leadása, üzenet küldése két böngésző között.
