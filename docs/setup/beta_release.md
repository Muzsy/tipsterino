# Zárt béta kiadása Androidra

Az alkalmazás és a build elő van készítve. Az alábbi lépésekhez fiók, fizetés vagy visszavonhatatlan döntés kell, ezért ezeket a projekt tulajdonosa végzi.

## 1. Appazonosító
Az appazonosító `hu.tipsterino.app` (`app/android/app/build.gradle.kts`), a `tipsterino.hu` domain alapján. **Az első áruházi feltöltés után nem módosítható.**

A levelekben lévő linkek ettől független, saját címet használnak (`io.tipsterino://auth-callback`), ezért a Supabase beállításai nem változnak.

## 2. Aláíró kulcs
```bash
keytool -genkeypair -v -keystore upload.jks -alias upload \
  -keyalg RSA -keysize 4096 -validity 10000
base64 -w0 upload.jks   # ez lesz az ANDROID_KEYSTORE_BASE64
```
A fájlt és a jelszót jelszókezelőben is őrizd meg. Repóba egyik sem kerülhet. Saját gépen az `app/android/key.properties` (gitignore-ban van) teszi lehetővé az aláírt buildet:
```
storeFile=upload.jks
storePassword=...
keyAlias=upload
keyPassword=...
```
A `storeFile` útvonala az `app/android` mappához képest értendő.

## 3. Két Supabase-projekt
Egy teszt (`staging`) és egy éles (`production`) projekt kell, külön kulcsokkal. Mindkettő **európai uniós régióban** készüljön, mert az adatkezelési tájékoztató ezt ígéri. Mindkettőnél:

1. `supabase link --project-ref <azonosító>`, majd `supabase db push`.
2. `supabase functions deploy sync-fixtures`, utána a titkok a `docs/setup/fixtures_sync.md` táblázata szerint. Távoli projektbe Pro API-Football-kulcs kell.
3. Authentication, URL Configuration: a két visszatérési cím a `docs/setup/supabase_configuration.md` 4. pontjából.
4. Authentication, Email: a megerősítés bekapcsolva, legalább 8 karakteres jelszó.
5. **Saját SMTP.** A beépített levelezés csak a Supabase-szervezet tagjainak küld, óránként 2 levelet ([forrás](https://supabase.com/docs/guides/auth/auth-smtp)). Enélkül a tesztelők nem tudnak regisztrálni. A beállítás lentebb.

6. Authentication, Audit Logs: a „Write audit logs to the database” kikapcsolva. Különben a napló a fiók törlése után is az adatbázisban marad ([leírás](https://supabase.com/docs/guides/auth/audit-logs)).

A teszt- és az éles projekt `service_role` kulcsa sehol sem kell a buildhez.

### Levelezés a Forpsinál
A `tipsterino.hu` levelezése a Forpsinál lesz. Hozz létre egy külön postafiókot a rendszerleveleknek, például `noreply@tipsterino.hu`, majd mindkét Supabase-projektben, az Authentication, Emails, SMTP Settings oldalon:

| Mező | Érték |
| --- | --- |
| Sender email | `noreply@tipsterino.hu` |
| Sender name | `Tipsterino` |
| Host | `smtp.forpsi.com` |
| Port | `587` (TLS), vagy `465` (SSL) |
| Username | a teljes e-mail-cím |
| Password | a postafiók jelszava, csak ide és a jelszókezelőbe |

- A feladó domainjének egyeznie kell a belépő postafiók domainjével ([Forpsi](https://support.forpsi.com/kb/a3898/konfigurace-smtp-serveru-autorizace.aspx)).
- A Forpsi percenként 250, óránként 1000 levelet enged ([Forpsi](https://support.forpsi.com/kb/a3900)). A Supabase saját SMTP-vel is óránként 30-cal indul, ezt az Authentication, Rate Limits oldalon lehet emelni.
- Az SPF-, DKIM- és DMARC-rekordot a Forpsi új tárhelynél magától beállítja, ha a domain az ő névszervereit használja ([Forpsi](https://support.forpsi.com/kb/a4558/odeslane-emaily-padaji-u-prijemce-do-spamu-nebo-se-vubec-nedoruci.aspx)). Más névszervernél kézzel kell felvenni őket. Domainenként csak egy SPF-rekord lehet.
- Próba: regisztrálj egy Gmail-címmel, és nézd meg, hogy a levél nem a levélszemétbe érkezik.

## 4. Hibajelentés
Az app a Sentryt használja. A Sentry-szervezet az EU-ban tárolja az adatokat; ezt a létrehozásakor kell kiválasztani. A `SENTRY_DSN` titok nélkül kikapcsolva marad, és semmit sem küld. Elküldött adat: a hiba, a hívási lánc, az eszköz típusa és az app verziója. A felhasználó adatait és a naplósorokat nem csatolja, a kapcsolati hibákat kihagyja. A szerver hibaüzenete ritkán tartalmazhat beírt értéket. A Sentry projektjében kapcsold ki az IP-cím tárolását (Security & Privacy). A használatát az adatkezelési szabályzatban és a Google Play adatbiztonsági űrlapján is fel kell tüntetni.

## 5. GitHub-beállítások
Settings, Environments: `staging` és `production`. Mindkettőben:

| Típus | Név | Kötelező |
| --- | --- | --- |
| Secret | `SUPABASE_URL`, `SUPABASE_ANON_KEY` | igen |
| Secret | `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS` | igen |
| Secret | `SENTRY_DSN` | nem |
| Variable | `TERMS_URL`, `PRIVACY_URL`, `CONTACT_EMAIL` | az áruházhoz igen |

A `TERMS_URL` értéke `https://tipsterino.hu/aszf/`, a `PRIVACY_URL` értéke `https://tipsterino.hu/adatkezeles/`. Az oldalakról: `docs/setup/website.md`.

A csomag az Actions, „Android release”, Run workflow gombbal készül, és a futás oldaláról tölthető le.

## 6. Google Play
- Adatkezelési szabályzat nyilvános címen. Ez, az ÁSZF és a fióktörlési oldal a `tipsterino.hu` alá kerülhet.
- Nyilvános oldal, ahol a fiók törlése az app nélkül is kérhető, az app nevével ([követelmény](https://support.google.com/googleplay/android-developer/answer/13327111?hl=en)).
- 2023. november 13. után nyitott személyes fejlesztői fióknál az éles kiadás előtt legalább 12 tesztelő kell, 14 egymást követő napon át ([követelmény](https://support.google.com/googleplay/android-developer/answer/14151465?hl=en)). Magához a zárt teszthez ez nem kell.
- Új appnak Android 16-ot (API 36) kell céloznia ([követelmény](https://support.google.com/googleplay/android-developer/answer/11926878?hl=en-GB)). A Flutter 3.41.5 ezt állítja be.

## 7. Verziócímke
A csomagot arról a commitról kell készíteni, amelyiket a címke jelöli:
```bash
git tag -a v1.0.0-beta.1 -m "Első zárt béta" && git push origin v1.0.0-beta.1
```
A felhasználónak látszó verzió az `app/pubspec.yaml` `version` sorából jön, a build száma a GitHub-futás sorszáma.

## Ellenőrzés a tesztelőknek küldés előtt
1. Regisztráció, megerősítő levél, belépés.
2. Jelszó-visszaállítás a levélben kapott linkkel.
3. Napi bónusz, szelvény leadása, elszámolás egy valódi meccs után.
4. Üzenet jelentése, majd a sor megkeresése a `public.reports` táblában.
5. Fióktörlés, majd újraregisztrálás ugyanazzal a névvel.
