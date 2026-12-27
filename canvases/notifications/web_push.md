# Értesítés bezárt oldalnál (Web Push)

## 🎯 Funkció
A böngésző szóljon üzenetről, barátkérésről, kihívásról és a csapatról akkor is, ha az oldal nincs nyitva.

## 🧠 Fejlesztési részletek
Szabványos Web Push külső szolgáltató nélkül: sor az adatbázisban, `send-push` Edge Function, service worker, kapcsoló a Beállításokban. Leírás: `docs/core_logic/push.md`.

### Kockázat / rollback
Kikapcsolva kerül be (`push_enabled` = 0), amíg az adatkezelési tájékoztató nem tartalmazza. Hiba esetén ugyanez a beállítás kapcsolja ki. A triggerek hibája nem akadályozhatja az üzenetet vagy a kihívást.

### DoD
- [ ] #1 Az adatbázis csak a még nem olvasott, még élő hírt küldi, beszélgetésenként egyet.
- [ ] #2 A szöveg csak a böngésző számára olvasható, az üzenet tartalma nincs benne.
- [ ] #3 Engedélyt csak a kapcsolóra koppintva kér; iPhone-on elmondja, mi kell hozzá.
- [ ] #4 Kijelentkezéskor és más belépésekor a böngésző nem kap többé értesítést.
- [ ] #5 A kiadáshoz nem kell kézi beállítás.

## 🧪 Tesztállapot
SQL-ellenőrzés, Deno- és widgettesztek, végponttól végpontig próba a CI-ban, kézi próba Chromiumban.

## 🌍 Lokalizáció
`settings_push`, `settings_push_info`, `settings_push_install`, `settings_push_blocked`; a szerver szövegei a `notification.ts` fájlban, magyarul és angolul.

## 📎 Kapcsolódások
- `docs/core_logic/push.md`
- `docs/core_logic/notifications.md`
