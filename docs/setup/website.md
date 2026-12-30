# A tipsterino.hu jogi oldalai

| Oldal | Forrás | Cím |
| --- | --- | --- |
| Impresszum | `site/pages/impresszum.html` | `/impresszum/` |
| ÁSZF | `site/pages/aszf.html` | `/aszf/` |
| ÁSZF angolul | `site/pages/en/terms.html` | `/en/terms/` |
| Adatkezelési tájékoztató | `site/pages/adatkezeles.html` | `/adatkezeles/` |
| Fióktörlés | `site/pages/fioktorles.html` | `/fioktorles/` |

Az angol oldalak a `site/pages/en/` mappában vannak, a keretük a `site/layout.en.html`. Az app az angol ÁSZF-et nyitja meg, ha nem magyar a nyelve (`AppLinks.termsFor`).

**A két ÁSZF együtt változik:** ami az egyikben módosul, a másikban is módosítani kell. Szándékos eltérés az angolban:
- 3. pont: ahol a nagykorúság 18 évnél később kezdődik, ott az a korhatár; és ne regisztráljon, akinek a helyi jog tiltja.
- 14. pont: a kötelező helyi védelem bármely országra szól; a békéltető testületek táblázata helyett link a magyar oldalra, az EU többi országának az Európai Fogyasztói Központ.
- 16. pont: a klubtagság egyelőre csak magyarországi számlázási címmel vehető. A külföldi eladás (`membership_abroad_enabled`) előtt ezt, az árat, a számlát és az eladót (Managed Payments) át kell írni.

Angolul még nincs meg az adatkezelési tájékoztató, a fióktörlési oldal és az impresszum. A külföldi indulás előtt kellenek.

## Az üzemeltető adatai
A repó nyilvános, ezért az üzemeltető neve, címe és e-mail-címe nincs benne. Másold le a `site/operator.example.json` fájlt `site/operator.json` néven (gitignore-ban van), és töltsd ki:

| Kulcs | Tartalom |
| --- | --- |
| `OPERATOR_NAME`, `OPERATOR_ADDRESS`, `CONTACT_EMAIL` | az üzemeltető adatai |
| `OPERATOR_REGISTRATION` | nyilvántartási szám, adószám; üresen a sor kimarad |
| `EMAIL_PROVIDER` | a megerősítő leveleket küldő (SMTP) szolgáltató cégneve és országa |
| `HOSTING_PROVIDER` | a szervert (VPS) adó szolgáltató neve, címe, elérhetősége és országa; ezen fut a weboldal és az adatbázis is |
| `EFFECTIVE_DATE` | a hatálybalépés napja, például `2027. január 15.`; ezt az angol oldal magától lefordítja |
| `EFFECTIVE_DATE_EN` | csak akkor kell, ha az `EFFECTIVE_DATE` nem dátum, hanem szöveg (indulás előtt): ugyanaz angolul, az „Effective from: ” folytatásaként. Ha megvan a dátum, törölni kell |
| `OPERATOR_REGISTRATION_EN`, `HOSTING_PROVIDER_EN` | ugyanaz angolul (például Germany); ha üres, az angol oldalon is a magyar szöveg áll |
| `MEMBERSHIP` | `true`, ahol a klubtagság megvehető: a szövegek csak ekkor írnak róla, és a nyilvántartási adat is kötelező |

## Elkészítés
```bash
./scripts/build_site.py --preview   # build/site-preview, a hiányzó adat kiemelve
./scripts/build_site.py             # build/site, hiányzó adatnál hibával leáll
```
A gyökérben (`/`) a böngészős alkalmazás fut. A kettőt együtt a `./scripts/build_web.sh` készíti el, a feltöltés leírása: `docs/setup/web_release.md`. A címeknek HTTPS-en, bejelentkezés nélkül kell megnyílniuk.

A klubtagságról szóló részeket a forrásban `{{#MEMBERSHIP}}…{{/MEMBERSHIP}}` jelöli, a helyettük álló mostani mondatokat `{{^MEMBERSHIP}}…{{/MEMBERSHIP}}`. A `membership_enabled` = 1 kapcsolóval együtt kell átállítani, és ha már vannak játékosok, 15 nappal előtte értesíteni kell őket.

## Amit a szövegek ígérnek
Ha ezek közül valami változik, a szöveget is módosítani kell:

- **Törlési kérelem e-mailben:** egy hónapon belül. A regisztrált címre küldött megerősítés után a kezelőfelületen (`/admin`, Felhasználók) kell törölni a fiókot; a többi adata ezzel együtt törlődik.
- **Jelentések:** lehetőleg 24 órán belül. **Panaszok:** 30 napon belül. **Intézkedések:** e-mailes értesítés indoklással; a moderátor nem láthat e-mail-címet, egyenleget és bejelentőt (`docs/core_logic/admin.md`).
- **Levelezés:** az ügy lezárása után 1 évvel törlendő.
- **Mentések:** legfeljebb 30 napig. **Naplók:** legfeljebb 1 évig. **Hibajelentések:** legfeljebb 90 napig.
- **Szerver:** az éles Supabase saját üzemeltetésű, bérelt szerveren (VPS) fut, amely az EU-ban van. Ezért a Supabase cég nem adatfeldolgozó. Ha mégis a felhős Supabase-t vagy EU-n kívüli szervert használnánk, a tájékoztató 5. pontját át kell írni.
- **Amit ezen a szerveren nekünk kell beállítani:** a mentések törlése 30 nap után, a naplóké legkésőbb 1 év után (`docs/setup/vps_supabase.md`, Karbantartás), titkosított kapcsolat (HTTPS), és a belépési napló kikapcsolása az adatbázisban (`GOTRUE_AUDIT_LOG_DISABLE_POSTGRES=true` az auth szolgáltatásnál), mert az `auth.audit_log_entries` táblában a fiók törlése után is megmaradna.
- **Sentry:** az adatok az EU-ban vannak (`docs/setup/web_release.md`).
- **Változás:** a lényeges módosításról és az egyenlegek nullázásáról 15 nappal előbb értesítés megy.
- **Ranglista:** csak bejelentkezett felhasználó látja, a privát profil csak a barátoknál szerepel. **XP:** nem váltható be, és nyeremény nem jár érte.
- **Postafiók:** a kapcsolati cím Gmail-fiók.

Új adat gyűjtésekor, új szolgáltatónál, valamint a csapatok és a fórum megjelenésekor az adatkezelési tájékoztatót és az ÁSZF-et is frissíteni kell. Módosításkor új `EFFECTIVE_DATE` kell.
