# A böngészős verzió kiadása

A `https://tipsterino.hu` gyökerében az alkalmazás fut, mellette a jogi oldalak (`docs/setup/website.md`). Ugyanabból a Flutter-kódból készül, mint az androidos app, és a VPS Caddyje szolgálja ki (`docs/setup/vps_supabase.md`).

## Fejlesztés
```bash
./scripts/flutter.sh run -d chrome --web-hostname 127.0.0.1 --web-port 3000
```
A 3000-es port kell, mert a helyi Supabase csak erre a címre küld vissza a levelekből. A `supabase/config.toml` módosítása után a helyi Supabase-t újra kell indítani.

## Elkészítés
1. Másold le az `app/.env.production.example` fájlt `app/.env.production` néven (gitignore-ban van), és írd be az éles szerver `ANON_KEY` értékét.
2. Töltsd ki a `site/operator.json` fájlt (`docs/setup/website.md`).
3. Futtasd:
```bash
./scripts/build_web.sh   # build/www
```

## Első telepítés a szerveren
1. DNS A rekord a VPS címére: `tipsterino.hu`, `www.tipsterino.hu`, `tipsterino.com`, `www.tipsterino.com`. A két `.com` és a két `www` cím a `tipsterino.hu`-ra irányít át. Amelyik név még nem mutat a szerverre, ahhoz a Caddy nem tud tanúsítványt kérni; a többi attól még működik.
2. A `docs/setup/vps_supabase.md` szerint a `caddy` és a `tipsterino` beállítás legyen bekapcsolva.
3. Másold fel a Caddy beállítását és az oldalt, majd indítsd újra a Caddyt:
```bash
scp deploy/supabase/tipsterino.Caddyfile <szerver>:supabase/
rsync -a --delete-after --delay-updates build/www/ <szerver>:supabase/www/
ssh <szerver> 'cd supabase && sh run.sh recreate caddy'
```

## Frissítés
Új `build/www` után elég az `rsync` sor. A böngészők a következő megnyitáskor az új változatot töltik be. Ha a kiadás új migrációt is hoz, előbb az adatbázist kell frissíteni.

## Amire figyelni kell
- **Levelek linkjei:** a szerver `ADDITIONAL_REDIRECT_URLS` értékében benne kell lennie a `https://tipsterino.hu/auth/callback` és a `https://tipsterino.hu/auth/callback/reset` címnek, különben a link a kezdőlapra visz.
- **Jelszó-visszaállítás:** a link csak abban a böngészőben működik, amelyikben kérték. A regisztráció megerősítése máshol is sikerül, de ott külön be kell lépni.
- **Google:** a böngésző nem kapcsolódik a Google-hoz. A betűtípus a csomagban van, a ritka betűket és az emojikat a mi szerverünk kéri le a látogató adatai nélkül (`/fallback-fonts/`).
- **Tiltott külső címek:** a Caddyfile `Content-Security-Policy` sora csak a saját szervereinket és a Sentry EU-s címét engedi. Új külső szolgáltatást ide is fel kell venni.

## Ellenőrzés kiadás után
1. `https://tipsterino.hu/matches` közvetlenül megnyitva is a meccseket mutatja.
2. `https://tipsterino.hu/aszf/`, `/adatkezeles/`, `/fioktorles/` és `/impresszum/` bejelentkezés nélkül megnyílik.
3. Regisztráció, megerősítő levél, belépés, jelszó-visszaállítás.
4. Szelvény leadása, üzenet küldése két böngésző között.
