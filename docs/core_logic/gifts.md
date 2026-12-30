# Havi ajándék és klubtag jelvény

Minden hónapnak egy ajándéka van, felváltva egy avatar és egy gólöröm. Aki megkapta, azé marad. A klubtag jelvény a tagság hosszát mutatja a profilon. Egyik sem ad előnyt, pontot, XP-t, TippCoint vagy TippDuckot, és véletlen sincs benne: a következő hónapok ajándéka előre látszik.

## Be- és kikapcsolás
| `app_settings` kulcs | Alapérték | Mit állít |
| --- | --- | --- |
| `monthly_gifts_enabled` | 0 | az ajándékok és a jelvény. 0 = ki, 1 = be, 2 = csak a tesztelőknek |

Az ajándékok szövege az adatkezelési tájékoztatóban és a fióktörlési oldalon benne van. Bekapcsolás előtt ezeket az oldalakat is ki kell adni.

## Ki kapja
Aki abban a hónapban megnyitja az appot; ha a klubtagság be van kapcsolva, csak a klubtagok (`docs/core_logic/membership.md`). A hónap magyar idő szerint vált.

A tagság hónapjai a `club_months` táblában vannak, hónaponként egy sor. Ezt a fizetés írja, éves csomagnál előre is; a jövőbeli hónap még nem számít. A bétában üres, tehát jelvénye senkinek nincs. Aki tag volt egy hónapban, az akkor is megkapja annak az ajándékát, ha nem lépett be.

**Még nincs megépítve:** a terv szerint a kimaradt ajándék egy év múlva a boltban TippDuckért megszerezhető, legkorábban 2028 januárjában.

## Hol látszik
- **Kezdőlap:** kártya, amíg a játékos nem döntött az új ajándékról („Ez legyen az avatarom”, „Ezzel ünneplek” vagy „Elteszem későbbre”).
- **Profil → Kinézetem átalakítása → Ajándékaim** (`/gifts`): ami megvan, és az idei többi.
- **Avatar:** mindenhol, ahol a játékos avatarja, minden kinézetben ugyanaz a rajz. Az avatarválasztóban is ott van annak, akié.
- **Gólöröm:** a megnyert kihívás eredménye fölött, mindkét félnek. A bolt nem kell hozzá. Egyszerre egy van használatban: a bolti gólöröm és az ajándék leváltja egymást.
- **Jelvény:** csak a profilon, a név alatt, amíg tart a tagság. Bronz az első, ezüst a hatodik, arany a tizenkettedik hónaptól; a kihagyás előtti hónapok is számítanak. Elrejthető.

## Új ajándék
Egy sor a `monthly_gifts` táblába migrációval (`gift_<név>`, a hónap első napja), és az appban a `Gift` értékei közé, névvel az ARB-fájlok `gift_name` kulcsában.
- Avatar: `app/assets/gifts/<név>.svg`, négyzetes, körre vágva.
- Gólöröm: `<név>_back.svg` a háttér, a mozgó részek külön fájlban, 320×190-es rajzon a végső helyükön; a mozgás a `GiftScene`-ben. Kikapcsolt animációknál csak a vége látszik.
- Kis kép az Ajándékaim oldalra: `app/assets/gifts/small/<név>.webp`, a rajzokból készíti a `node scripts/gift_thumbnails.mjs` (Playwright kell hozzá). Új vagy átrajzolt ajándék után le kell futtatni. Az oldalon azért kép van és nem rajz, mert a böngésző görgetéskor minden képkockán az egész oldalt újrarajzolja, és a részletes rajzoktól akadozott.

Amit egy régebbi app nem ismer, azt kihagyja, az avatar helyén a név kezdőbetűi látszanak. **A sor 2027 júliusáig tart**, addig kell folytatni.

## Szerver
Migráció: `20261229220000_monthly_gifts.sql`, ellenőrzés: `supabase/sql_checks/gifts_checks.sql`. A táblákhoz a kliens nem fér hozzá. Fióktörléskor minden törlődik.

- `get_my_gifts()`: jóváírja, ami jár, és visszaadja az ajándékokat; kikapcsolva `null`.
- `use_gift(p_code, p_use)`: felveszi, `false` értékkel csak tudomásul veszi, gólörömnél le is veszi.
- `get_club_badge(p_user_id)`: a hónapok száma; `null`, ha most nem tag, elrejtette, vagy a két fél között letiltás van.
- `set_club_badge_hidden(p_hidden)`
- `get_challenge()`: a `gift_celebration` mező a győztes gólöröme.

A `profiles.avatar_key` mezőt a kliens maga írja, ezért trigger ellenőrzi, hogy `gift_` kezdetű avatart csak az vehessen fel, akié.

## Ellenőrzés
`supabase/sql_checks/gifts_checks.sql`, `app/test/widget/gifts_test.dart`
