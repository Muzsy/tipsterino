# Öltöző

Egy helyen cseréli a játékos az avatarját, a mezét, a kitűzött jelvényeit, a keretét és a címét (`/changing-room`). A profilkártyán lógó „Öltöző” tábláról nyílik, vagy ha a játékos a saját avatarjára vagy mezére koppint. Azért Öltöző a neve, mert a Beállításokban a „Kinézet” az oldal stílusát jelenti. Külön kapcsolója nincs: a polcok azokkal a funkciókkal együtt látszanak, amelyekhez tartoznak.

| Polc | Mikor látszik | Honnan van a holmi |
| --- | --- | --- |
| Avatar | mindig | a kinézet rajzai, a monogram és a megkapott ajándékok (`gifts.md`); alattuk a megvett sapkák, ha van (`shop.md`) |
| Mez | `own_shirt_enabled` | a saját terv, a megvett kész mezek, az Őskacsa mez (`shirts.md`, `shop.md`, `first_players.md`) |
| Jelvény, keret, cím | `level_rewards_enabled` | a szintek jutalmai (`xp_and_tasks.md`) |

## Működés
- Mentés gomb nincs: amire a játékos koppint, az rögtön rajta van, és az app elmenti (`outfitProvider`). Gyors koppintásoknál csak az utolsó állapot megy el. A mentés akkor is befejeződik, ha a játékos közben elhagyja az oldalt. Ha nem sikerül, visszakerül rá, ami a szerveren van, és üzenetet kap.
- Csak az megy a szerverre, ami változott: `setAvatar`, `wear_shirt`, `use_shop_item` (sapka), `set_look`.
- „Mez nélkül”: a mez nem látszik senkinek, de a saját terv megmarad. Törölni a mez tervezőjében lehet.
- Az első jelvény az avatarra kerül, a többi a név alá. A helyek között nincs lyuk, ezért az üres hely az első üres helyet jelenti (`pinBadge`).
- A legmagasabb keret vagy cím választása „mindig a legmagasabb”-ként mentődik, így a következő szinttel együtt nő.
- „Keverd!”: véletlenszerűen felöltöztet abból, ami a játékosé. A mellette megjelenő nyíl visszahozza az előzőt, a következő választásig.
- Ami későbbi szinten jár, abból a következő néhány lakattal látszik, és koppintásra megmondja a szintet.

## Szerver
Migráció: `20261230170000_changing_room.sql`, ellenőrzés: `supabase/sql_checks/shirts_checks.sql`.
- `shirts.is_worn`: hamis, ha a játékos nem viseli a saját tervét.
- `wear_shirt(p_code)`: `own`, egy megvett mez kódja, vagy `null`, ha semmilyen mezt nem kér.
- A `get_my_shirt()` azt is megadja, melyik mez van rajta (`worn`) és melyik kész mezei vannak meg (`ready`).
- A régebbi app hívásai változatlanul működnek.

## Rajzok
Minden kinézetnek saját öltözője van. A színek és formák a `RoomStyle`-ban vannak (`app/lib/src/shared/theme/room_style.dart`): vállfa, névtábla, a profilkártya táblája, polc, a holmik alja.
- **Háttér:** `scripts/changing_rooms/<kinézet>.svg`, 390×330. Az avatar közepe 116, 126, a mez 208 és 348 között lóg. Átrajzolás után futtasd: `node scripts/changing_rooms.mjs` (Playwright kell hozzá), ez készíti az `app/assets/looks/<kinézet>/room.webp` képet.
- **Ajándékdoboz:** `assets/looks/<kinézet>/play/gift.svg`. **Dobókocka:** `assets/play/dice.svg`, a Játékteremben `dice_pixel.svg`.

A böngésző minden képkockán az egész oldalt újrarajzolja, ezért a háttér és a kész mezek képek, nem rajzok. Rajzot futás közben képpé alakítani (`toImageSync`, `RenderingStrategy.raster`) nem jó: mezenként kb. 0,2 másodpercre megakasztotta az oldal megnyitását. Az avatarok és a mezek polcának sorai képkockánként jönnek be, hogy a megnyitás ne egyetlen hosszú képkocka legyen.
