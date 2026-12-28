# Saját üzemeltetésű Supabase a VPS-en

Az éles adatbázis nem a Supabase felhőjében, hanem egy bérelt szerveren (VPS) fut, a Supabase hivatalos Docker-csomagjával. Fejlesztés és tesztelés továbbra is a saját gépen futó Supabase-zel történik (`docs/setup/supabase_setup.md`).

> A telepítést, a kiadást, a mentést és a visszaállítást 2026-12-26-án fejlesztői gépen próbáltuk ki, a `self-hosted/v0.8.7` kiadással. A memória- és processzorkorlátot csak a szerveren lehet ellenőrizni.

## Felépítés
A szerveren más projekt is fut, és két Tipsterino-példány lesz rajta, külön adatbázissal és kulcsokkal:

| | `teszt` | `eles` |
| --- | --- | --- |
| Weboldal | `teszt.tipsterino.hu`, jelszóval | `tipsterino.hu` |
| API | `api-teszt.tipsterino.hu` | `api.tipsterino.hu` |
| Meccsek | mintaadat | API-Football Pro |
| Mappa | `/srv/tipsterino/teszt` | `/srv/tipsterino/eles` |
| Korlát | 2,5 GB, 1,5 mag | 3,5 GB, 2,5 mag |
| Studio a szerveren | `127.0.0.1:18000` | `127.0.0.1:18001` |

- **HTTPS:** a 80-as és a 443-as portot a szerver közös Caddyje tartja. A mi címeinket a `tipsterino_edge` hálózaton adja tovább a példány saját Caddyjének (`web`), minden más beállítás abban van (`tipsterino.Caddyfile`).
- **Kívülről elérhető API:** csak a belépés, az adatok és az élő frissítés (`/auth/v1`, `/rest/v1`, `/realtime/v1`). Az adatbázisnak nincs portja, a Studio csak SSH-alagúton érhető el.
- **Nem futó részek:** a Storage, az imgproxy és a Supavisor, mert az app nem használja őket.

## Mi kell hozzá
- **Szerver az EU-ban**, mert az adatkezelési tájékoztató ezt ígéri. Debian vagy Ubuntu, Docker, `age`, `git`, `python3`.
- **DNS:** A rekord a fenti címekre. AAAA rekord ne legyen, mert a Docker az IPv6-os látogatók címét elfedheti, és akkor a belépési korlát nem látogatónként számolna.
- **A fejlesztői gépen:** SSH-név a szerverhez a `~/.ssh/config` fájlban, és `export TIPSTERINO_HOST=<ssh-név>`.

## Telepítés
A leírásban `teszt` helyett `eles` is állhat.
```bash
rsync -a --mkpath deploy/supabase/ $TIPSTERINO_HOST:/srv/tipsterino/install/
ssh $TIPSTERINO_HOST /srv/tipsterino/install/install.sh teszt
```
Az `install.sh` letölti a rögzített Supabase-kiadást, létrehozza a kulcsokat, a `.env` fájlt, a korlátokat és a hálózatot. Semmit nem indít el, és meglévő példányhoz nem nyúl. A `.env` és az `.env.functions` fájlt jelszókezelőben is őrizd meg, repóba nem kerülhet.

Az `eles` példánynál indítás előtt a szerveren be kell írni:
- `.env`: `SMTP_PASS`, a postafiók jelszava;
- `.env.functions`: `API_FOOTBALL_KEY`, a Pro csomag kulcsa. Az ingyenes kulcs itt nem elég, mert a szerver 30 percenként frissít. A fájl későbbi módosítása a következő kiadáskor lép életbe.

Indítás a példány mappájában, majd az első kiadás a fejlesztői gépről:
```bash
sh run.sh start
cat /sys/fs/cgroup/tipsterino.slice/tipsterino-teszt.slice/memory.max   # 2621440000, nem „max”
```
```bash
./scripts/vps_release.sh teszt
```
A próbaoldal felhasználóneve és jelszava a szerveren, a `.site-password` fájlban van. A jelszót a saját oldalunk kéri (`site-password.html`), mert a Messenger beépített böngészője nem mutatja a böngészők szokásos jelszókérő ablakát. Egy böngészőben csak egyszer kell megadni: utána egy süti megjegyzi, amely minden megnyitáskor újabb egy évig érvényes. Erre az iPhone miatt van szükség, amely a kezdőképernyőről megnyitott oldal bezárásakor elfelejti a jelszót. Ha mindenkinek újra meg kell adnia (például jelszócsere után): `./site-access.sh --renew`, majd `docker compose restart web`.

### A közös Caddy
A Caddy konténere legyen a `tipsterino_edge` hálózaton, a beállításában pedig ez kell:
```
teszt.tipsterino.hu, api-teszt.tipsterino.hu {
	reverse_proxy tipsterino-teszt-web:80
}
```
Az éles példánynál: `tipsterino.hu`, `www.tipsterino.hu`, `api.tipsterino.hu`, a cél `tipsterino-eles-web:80`. A `tipsterino.com` és a `www.tipsterino.com` később jön hozzá, mert a cím még nincs megvéve. Csak akkor vedd fel őket, amikor a DNS már a szerverre mutat, különben a tanúsítványkérés sokáig újra és újra elbukik.

`docker network connect` és `caddy reload` használatával a másik projekt nem esik ki.

## Kiadás
```bash
./scripts/vps_release.sh teszt                  # adatbázis, szolgáltatások, függvény, weboldal
./scripts/vps_release.sh teszt --previous-web   # vissza az előző weboldalra
```
- Csak a `main` ágon lévő, commitolt változat adható ki. Az `eles` kiadás ezen felül:
  - csak olyan változatot fogad el, amely a próbaoldalon éppen fut, ezért előbb mindig a `teszt` kiadás jön;
  - friss mentéssel indul;
  - a mentést a fejlesztői gépen, eldobható adatbázisba visszaállítja, és ott lefuttatja az új migrációkat. Ha bármelyik hibás, az éles példányhoz nem nyúl. A migrációk ideje is látszik: ami itt sokáig tart, az élesben is feltarthatja a játékosokat. A legelső kiadásnál ez kimarad, mert még nincs adat.
- Az `eles` kiadáshoz a fejlesztői gépen futnia kell a Dockernek, és kell az `export TIPSTERINO_BACKUP_IDENTITY=~/.config/tipsterino-backup.txt`. A próba külön is futtatható: `./scripts/vps_offsite.sh --rehearse`.
- Az első kiadás létrehozza a böngészős értesítések kulcsait az `.env.functions` fájlban (`docs/core_logic/push.md`), kézi beállítás nem kell. Utána mentsd el újra a fájlt a jelszókezelőbe: új kulccsal mindenkinek újra be kellene kapcsolnia az értesítést.
- Minden migráció egy tranzakció: a hibás nem hagy nyomot, és megállítja a kiadást. Kiadott migrációt visszavonni csak új migrációval vagy mentésből lehet.
- Ha a `docker-compose.tipsterino.yml`, a `tipsterino.Caddyfile` vagy egy levél szövege változott, a kiadás a saját Caddyt és a belépést újraindítja, ez néhány másodperc kiesés. A közös Caddyhez nem nyúl.
- Az `eles` weboldalhoz a `site/operator.json` is kell (`docs/setup/website.md`).

## Studio
```bash
ssh -N -L 18000:127.0.0.1:18000 $TIPSTERINO_HOST
```
Amíg fut, a `http://127.0.0.1:18000` címen nyílik meg. A név és a jelszó a `.env` `DASHBOARD_USERNAME` és `DASHBOARD_PASSWORD` értéke.

## Levelezés a Forpsinál
Hozz létre egy külön postafiókot a rendszerleveleknek, például `noreply@tipsterino.hu`. A `.env` értékei a jelszó kivételével már be vannak írva:

| Név | Érték |
| --- | --- |
| `SMTP_ADMIN_EMAIL` | `noreply@tipsterino.hu` |
| `SMTP_SENDER_NAME` | `Tipsterino` |
| `SMTP_HOST` | `smtp.forpsi.com` |
| `SMTP_PORT` | `587` (TLS), vagy `465` (SSL) |
| `SMTP_USER` | a teljes e-mail-cím |
| `SMTP_PASS` | a postafiók jelszava, csak ide és a jelszókezelőbe |

- A feladó domainjének egyeznie kell a belépő postafiók domainjével ([Forpsi](https://support.forpsi.com/kb/a3898/konfigurace-smtp-serveru-autorizace.aspx)).
- A Forpsi percenként 250, óránként 1000 levelet enged ([Forpsi](https://support.forpsi.com/kb/a3900)).
- Az SPF-, DKIM- és DMARC-rekordot a Forpsi új tárhelynél magától beállítja, ha a domain az ő névszervereit használja ([Forpsi](https://support.forpsi.com/kb/a4558/odeslane-emaily-padaji-u-prijemce-do-spamu-nebo-se-vubec-nedoruci.aspx)). Domainenként csak egy SPF-rekord lehet.
- A két levél szövege a `supabase/templates/` mappában van, a tárgyuk a `supabase/config.toml` és a `docker-compose.tipsterino.yml` fájlban. A kiadás viszi fel őket. Ha a szöveg nem érhető el, a Supabase angol alapszövege megy ki.
- Próba: regisztrálj egy Gmail-címmel, és nézd meg, hogy a levél nem a levélszemétbe érkezik.

A próbakörnyezetben a postafiók elkészültéig `ENABLE_EMAIL_AUTOCONFIRM=true`: a regisztráció levél nélkül is érvényes, jelszót viszont nem lehet visszaállítani. Utána írd be az `SMTP_PASS` értékét, állítsd az előbbit `false`-ra, és futtasd: `sh run.sh recreate auth`.

## Mentés
A mentés a szerveren titkosítva készül. A visszafejtő kulcs csak a fejlesztői gépen és a jelszókezelőben van meg; nélküle a mentés olvashatatlan.
```bash
age-keygen -o ~/.config/tipsterino-backup.txt
age-keygen -y ~/.config/tipsterino-backup.txt | ssh $TIPSTERINO_HOST 'cat > /srv/tipsterino/backup-recipient.txt'
```
A szerveren az `/etc/cron.d/tipsterino-mentes` fájl:
```
PATH=/usr/sbin:/usr/bin:/sbin:/bin
0 2 * * * root cd /srv/tipsterino/eles && ./backup.sh 2>&1 | logger -t tipsterino-mentes
```
Az eredménye: `journalctl -t tipsterino-mentes`.

A fejlesztői gépen naponta, systemd-időzítővel, mert az a kikapcsolt gépen kimaradt futást bekapcsolás után pótolja:
```bash
mkdir -p ~/.config/systemd/user
cat > ~/.config/systemd/user/tipsterino-mentes.service <<'UNIT'
[Service]
Type=oneshot
WorkingDirectory=%h/projects/tipsterino
Environment=TIPSTERINO_HOST=<ssh-név> TIPSTERINO_BACKUP_IDENTITY=%h/.config/tipsterino-backup.txt
ExecStart=%h/projects/tipsterino/scripts/vps_offsite.sh
UNIT
cat > ~/.config/systemd/user/tipsterino-mentes.timer <<'UNIT'
[Timer]
OnCalendar=*-*-* 09:00
Persistent=true
[Install]
WantedBy=timers.target
UNIT
systemctl --user daemon-reload && systemctl --user enable --now tipsterino-mentes.timer
```
Ez letölti az új mentéseket, a legfrissebbet eldobható adatbázisba visszaállítja, és hibát jelez, ha az 36 óránál régebbi. A mentések mindkét helyen 28 napig maradnak meg, mert a tájékoztató legfeljebb 30 napot ígér.

**Az éles indulás előtt kell:** a kulcspár (a titkos fele a jelszókezelőbe is), a szerver cronja, az időzítő, és egy kézi `./backup.sh` után egy sikeres `vps_offsite.sh`.

**Két korlát:**
- A mentés napi, ezért egy szerverhiba legfeljebb egynapi adatot vihet el.
- A külső másolat csak akkor frissül, amikor a fejlesztői gép be van kapcsolva. Ákos döntése (2026-12-27): a másolat erre a gépre megy, mert mindig be van kapcsolva; külső tárhely nem kell. Ha a gép kiesik, a `vps_offsite.sh` nem tud jelezni, ezért a szerveren lévő mentéseket ilyenkor kézzel kell elhozni.

### Próba, 2026-12-27
A `teszt` példány valódi mentésével, egyszeri kulccsal, a fejlesztői gépen, internet nélküli ideiglenes konténerekben:
- Mentés a szerveren: 0,3 másodperc, 0,9 MB. A `vps_offsite.sh` letöltéssel és ellenőrzéssel együtt: 20 másodperc.
- Visszaállítás: 14 másodperc az üres adatbázis indítása, 7 másodperc a betöltés.
- Minden `public`, `auth` és `supabase_migrations` tábla, a cron-feladatok, a függvények, a szabályok, a triggerek, az indexek és a jogosultságok ellenőrzőösszege egyezett az eredetivel.
- A mentett `.env` kulcsaival és a régi jelszóval sikerült belépni és adatot lekérni.
- Nem próbáltuk: a teljes telepítést új szerveren. Az időkből ezért nem következik, mennyi idő alatt indulna újra az éles oldal.

## Visszaállítás
Új szerveren, a `install.sh eles` után, a példány mappájában. A két mentett fájlt a fejlesztői gépen kell visszafejteni (`age --decrypt --identity …`).
```bash
tar -xf config.tar                  # a régi kulcsok és jelszavak, az első indítás előtt
sh run.sh start
docker compose stop studio auth rest realtime meta functions
docker compose exec -T db psql -h 127.0.0.1 -U supabase_admin -d template1 -c 'drop database postgres with (force)'
docker compose exec -T db pg_restore -h 127.0.0.1 -U supabase_admin -d template1 --create --exit-on-error < adatbazis.dump
sh run.sh start
```
Utána egy `./scripts/vps_release.sh eles` kell: ez teszi fel újra a függvényt, a weboldalt és a Vault két értékét. A felhasználók a régi jelszavukkal tudnak belépni.

## Karbantartás
- **Naplók mérete:** a szerver `/etc/docker/daemon.json` fájljában legyen méretkorlát. Ha nincs, a módosítása Docker-újraindítással jár, ami a másik projektet is érinti.
- **Naplók törlése:** a tájékoztató legfeljebb 1 évet ígér, a Docker viszont csak a méretet korlátozza. Az `old-logs.sh` a 330 napnál régebbi konténereket újra létrehozza, és ezzel a naplójuk törlődik. Csak a saját mappája példányát érinti, évente nagyjából egyszer, rövid kieséssel. Az éles indulás előtt fel kell venni az `/etc/cron.d/tipsterino-naplok` fájlt:
  ```
  PATH=/usr/sbin:/usr/bin:/sbin:/bin
  30 3 1 * * root /srv/tipsterino/eles/old-logs.sh 2>&1 | logger -t tipsterino-naplok
  ```
- **Ütemezett feladatok naplója:** az adatbázis hetente törli a 7 napnál régebbi sorokat (`cron.job_run_details`).
- **Frissítés:** havonta, és biztonsági javításkor, előbb a `teszt` példányon. Mentés után `sh update.sh --dry-run`, majd `sh update.sh`. Előtte olvasd el a [változáslistát](https://github.com/supabase/supabase/blob/master/docker/CHANGELOG.md). Az `install.sh` elején lévő kiadást is át kell írni, a `vps_offsite.sh` fájlban pedig a Postgres verzióját.

## Kapcsolódások
- `docs/setup/android_release.md`
- `docs/setup/fixtures_sync.md`
- `docs/setup/web_release.md`
- `docs/setup/website.md`
