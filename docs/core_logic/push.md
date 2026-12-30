# Értesítés bezárt oldalnál (Web Push)

A böngésző akkor is szól új üzenetről, barátkérésről, kihívásról, csapatmeghívásról és csapatchatről, ha az oldal nincs nyitva. Külső szolgáltató (például Firebase) nem kell hozzá: a szerverünk közvetlenül a böngésző gyártójának kiszolgálójához küld (Apple, Google, Mozilla, Microsoft), a szöveget pedig csak a felhasználó böngészője tudja visszafejteni.

## Állapot
Bekapcsolva, Ákos 2026-12-27-én jóváhagyta az adatkezelési tájékoztató szövegét. Ha a `push_enabled` beállítás 0, a kapcsoló nem látszik, és a szerver semmit nem gyűjt vagy küld.

## Bekapcsolás
Beállítások, „Értesítés bezárt oldalnál is”. A böngésző csak erre a koppintásra kérdez, magától sehol nem kérünk engedélyt. Eszközönként külön kapcsolható.

| Hol | Feltétel |
| --- | --- |
| iPhone, iPad | legalább iOS 16.4, és az oldalt a kezdőképernyőről kell megnyitni; böngészőben a kapcsoló helyén ennek a leírása van |
| Android, számítógép | a mai Chrome, Edge és Firefox, valamint Safari 16-tól |

Kijelentkezéskor, fióktörléskor és más belépésekor az adott böngésző feliratkozása megszűnik.

### Árva feliratkozás
Ha valaki az iPhone-on törli az ikont, a feliratkozás csak a telefonon szűnik meg. Az újra kitett oldal új címet kap, a régiről pedig az app már nem tud. Az Apple a régi címre is elfogadja a küldést, és szándékosan nem árulja el, mikortól jelzi megszűntnek ([Apple](https://developer.apple.com/forums/thread/780156)). Két értesítés ettől nem jelenik meg.

Ezért a böngésző minden megnyitáskor jelzi, hogy él (`confirm_push_subscription()`, `seen_on`). Amelyik 30 napja néma, miközben a játékos egy másik böngészőben megnyitotta az oldalt, törlődik. Ha mégis használatban van, a következő megnyitáskor magától visszakerül. Az egyetlen böngészőt a némaság nem törli.

## Hogyan működik
1. Egy új sor (`messages`, `friends`, `user_events`, `team_invitations`, `team_messages`) triggere sort tesz a `push_queue` táblába, ha a címzettnek van feliratkozott böngészője.
2. Az új sor elindítja a `send-push` függvényt. Az 5 másodpercet vár, majd a `claim_pushes()` csak azt adja oda, amit a felhasználó közben nem olvasott el.
3. A függvény a böngésző nyelvén megírja a szöveget (`notification.ts`), titkosítja és elküldi (`web_push.ts`, RFC 8291 és 8292). A megszűnt böngészőket törli.
4. Az `app/web/push-worker.js` megjeleníti, koppintásra pedig megnyitja a beszélgetést, a kihívást vagy a csapatot.

- Az üzenet szövege soha nincs benne, mert a zárolt képernyőt más is láthatja.
- Egy beszélgetésről vagy a csapatchatről egy értesítés megy, a következő csak olvasás után vagy egy nap múlva. Az új a régi helyére kerül; mivel a `tag` ezt nem minden iPhone-on oldja meg ([WebKit](https://bugs.webkit.org/show_bug.cgi?id=258922)), a `push-worker.js` a régit előbb be is zárja.
- Ami egy órán belül nem ment el, törlődik. A `retry-push` feladat percenként pótolja a kimaradtakat. A sikertelen küldést nem ismételjük.
- Új nyelv: a `notification.ts` `TEXTS` táblájába is fel kell venni, addig angolul megy.
- A mentett cím csak a négy gyártó kiszolgálója lehet, mert a szerver oda küld kérést.

## A saját játékról
Külön kapcsoló: `game_push_enabled` (0 = ki, 1 = be, 2 = csak a tesztelőknek), alapból 0. Bekapcsolni ott szabad, ahol az adatkezelési tájékoztató új szövege már kint van (Ákos 2026-12-28-án jóváhagyta). Ha be van kapcsolva, a Beállításokban a fő kapcsoló alatt két újabb jelenik meg, mindkettő kikapcsolva indul, és a felhasználó minden eszközére érvényes (`push_preferences`):

- **Lezárult szelvény:** az együtt lezárult szelvényekről egy értesítés megy, összeg nélkül.
- **Emlékeztető:** naponta legfeljebb egy, magyar idő szerint 9 és 21 óra között, és csak ha még lehet és nem tippelt. Sorrend: csapatmeccs, gép elleni forduló és baráti kupa a zárás előtti 24 órában, napi kérdés az utolsó 3 órában (`due_reminder()`). Küldés előtt a szerver újra megnézi, hogy időszerű-e.

Új fajta csak a már kint lévő `send-push` függvénnyel együtt jelenhet meg.

## Az adminoknak
Új regisztrációról, külön kapcsoló nélkül: `docs/core_logic/admin.md`.

## Beállítás
| Hol | Név | Mi |
| --- | --- | --- |
| `.env.functions` | `PUSH_PUBLIC_KEY`, `PUSH_PRIVATE_KEY` | az oldal kulcspárja |
| `.env.functions` | `PUSH_SUBJECT` | az oldal címe, a gyártók ezen érnek el |
| `.env.functions` | `SEND_PUSH_SECRET` | közös jelszó az adatbázissal |
| Vault | `send_push_url`, `send_push_secret`, `push_public_key` | ugyanezek az adatbázisnak |

A szerveren mindet a `./scripts/vps_release.sh` hozza létre. Meglévő kulcsot nem cserél, mert új kulccsal minden feliratkozás megszűnne.

Helyben: `./scripts/push_keys.sh supabase/functions/.env`, majd a stack újraindítása. Valódi böngészőhöz a három Vault-értéket is be kell írni, lásd `scripts/check_push.sh`.

## Ellenőrzés
- `supabase/sql_checks/push_checks.sql`: jogosultságok, mikor mi megy ki
- `./scripts/check_functions.sh`: titkosítás az RFC példájával, aláírás, szövegek
- `./scripts/check_push.sh`: üzenettől a visszafejtett értesítésig, egy színlelt böngészővel
- `app/test/widget/push_test.dart`: a kapcsoló
