# Saját üzemeltetésű Supabase a VPS-en

Az éles adatbázis nem a Supabase felhőjében, hanem egy bérelt szerveren (VPS) fut, a Supabase hivatalos Docker-csomagjával. Fejlesztés és tesztelés továbbra is a saját gépen futó Supabase-zel történik (`docs/setup/supabase_setup.md`).

> A leírás a `self-hosted/v0.8.7` kiadás alapján készült. Valódi szerveren még nem próbáltuk ki.

## Mi kell hozzá
- **Szerver az EU-ban**, mert az adatkezelési tájékoztató ezt ígéri. Debian vagy Ubuntu, legalább 4 GB memória, 2 mag és 40 GB SSD, ajánlott a 8 GB, 4 mag és 80 GB ([forrás](https://supabase.com/docs/guides/self-hosting/docker)).
- **Cím:** `api.tipsterino.hu`, a Forpsi DNS-kezelőjében A rekorddal a szerver IP-címére.
- **Nyitott portok:** 22, 80 és 443, más semmi.

## Telepítés
A szerveren:
```bash
curl -fsSL https://supabase.link/setup.sh -o setup.sh   # futtatás előtt nézd át
sh setup.sh --ref self-hosted/v0.8.7 --project-dir supabase
cd supabase
```
A kulcsokat és jelszavakat a telepítő hozza létre a szerveren lévő `.env` fájlban. Ezt a fájlt jelszókezelőben is őrizd meg, repóba nem kerülhet.

A repóból másold a `supabase` mappába:
```bash
scp deploy/supabase/docker-compose.tipsterino.yml deploy/supabase/tipsterino.Caddyfile deploy/supabase/backup.sh <szerver>:supabase/
ssh <szerver> mkdir -p supabase/www
scp -r supabase/functions/sync-fixtures <szerver>:supabase/volumes/functions/
```
A `docker-compose.tipsterino.yml` tartalma: 8 karakteres legrövidebb jelszó, kikapcsolt belépési napló az adatbázisban, óránként 300 levél, korlátozott belépési próbálkozás, csak a szerverről elérhető adatbázis, és a weboldal kiszolgálása.

### A `.env` értékei
| Név | Érték |
| --- | --- |
| `SUPABASE_PUBLIC_URL` | `https://api.tipsterino.hu` |
| `API_EXTERNAL_URL` | `https://api.tipsterino.hu/auth/v1` |
| `PROXY_DOMAIN` | `api.tipsterino.hu` |
| `SITE_URL` | `https://tipsterino.hu` |
| `ADDITIONAL_REDIRECT_URLS` | `io.tipsterino://auth-callback/auth/callback,io.tipsterino://auth-callback/auth/callback/reset,https://tipsterino.hu/auth/callback,https://tipsterino.hu/auth/callback/reset` |
| `ENABLE_EMAIL_AUTOCONFIRM` | `false` |
| `ENABLE_ANONYMOUS_USERS`, `ENABLE_PHONE_SIGNUP` | `false` |
| `POOLER_TENANT_ID` | `tipsterino` |
| `DASHBOARD_PASSWORD` | hosszú, egyedi jelszó: a kezelőfelület az internetről is elérhető, és mindenhez hozzáfér |
| `SMTP_…` | lásd: Levelezés a Forpsinál |

### Az `.env.functions` fájl
```
API_FOOTBALL_KEY=<Pro csomag kulcsa>
FIXTURES_SYNC_SECRET=<hosszú véletlen szöveg>
```
Jogosultsága legyen `chmod 600`. Az ingyenes API-kulcs itt nem elég, mert a szerver 30 percenként frissít.

### Indítás
```bash
sh run.sh config add caddy        # HTTPS, magától megújuló tanúsítvánnyal
sh run.sh config add tipsterino   # a mi beállításaink
sh run.sh start
curl -I https://api.tipsterino.hu/auth/v1/   # 401 a jó válasz
```

## Levelezés a Forpsinál
Hozz létre egy külön postafiókot a rendszerleveleknek, például `noreply@tipsterino.hu`. A `.env` értékei:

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
- Próba: regisztrálj egy Gmail-címmel, és nézd meg, hogy a levél nem a levélszemétbe érkezik.

## Adatbázis és meccsletöltés
A migrációk a saját gépről futnak, SSH-alagúton át:
```bash
ssh -N -L 15432:127.0.0.1:5432 <szerver>     # egy másik ablakban maradjon nyitva
supabase db push --db-url 'postgresql://postgres.tipsterino:<POSTGRES_PASSWORD>@127.0.0.1:15432/postgres'
```
Utána a kezelőfelület SQL-szerkesztőjében, egyszer:
```sql
select vault.create_secret('http://api-gw:8000/functions/v1/sync-fixtures', 'fixtures_sync_url');
select vault.create_secret('<FIXTURES_SYNC_SECRET értéke>', 'fixtures_sync_secret');
```
A függvény módosítása után a mappáját újra át kell másolni, majd `sh run.sh restart functions`.

## Weboldal ugyanezen a szerveren
A `tipsterino.hu` és a `tipsterino.com` is ide kerül. A 80-as és a 443-as portot egyszerre csak egy program használhatja, ezért a weboldalt is a fenti Caddy szolgálja ki, a `tipsterino.Caddyfile` alapján. A feltöltés és a DNS leírása: `docs/setup/web_release.md`.

## Mentés és karbantartás
- **Mentés:** a szerver cronjában, naponta. A mentés 28 napig marad meg, mert a tájékoztató legfeljebb 30 napot ígér.
  ```
  0 3 * * * cd /home/<felhasználó>/supabase && ./backup.sh
  ```
- **Másolat a szerveren kívül:** a mentést más gépre is át kell másolni, különben a szerverrel együtt elveszhet. Ott is legfeljebb 30 napig maradhat meg.
- **Visszaállítás:** a béta indulása előtt egyszer ki kell próbálni. A két Vault-értéket új szerveren újra fel kell venni.
- **Naplók:** az `/etc/docker/daemon.json` fájlban `{"log-opts": {"max-size": "50m", "max-file": "3"}}`, különben korlátlanul nőnek.
- **Frissítés:** havonta, és biztonsági javításkor. Mentés után `sh update.sh --dry-run`, majd `sh update.sh`. Előtte olvasd el a [változáslistát](https://github.com/supabase/supabase/blob/master/docker/CHANGELOG.md).

## Kapcsolódások
- `docs/setup/beta_release.md`
- `docs/setup/fixtures_sync.md`
- `docs/setup/web_release.md`
- `docs/setup/website.md`
