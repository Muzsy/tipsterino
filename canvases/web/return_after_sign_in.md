# Belépés után vissza a megnyitott oldalra

## 🎯 Funkció
Ha egy vendég védett címet nyit meg (például megosztott linkről), belépés után oda jusson, ne a kezdőlapra.

## 🧠 Fejlesztési részletek
A router a belépéshez a kért címet a `from` értékben viszi tovább. Belépés után az app bármely oldala lehet cél, a belépési oldalak és az idegen címek nem. Kijelentkezés után a belépés a kezdőlapra visz, mert más is beléphet ugyanazon az eszközön.

### Kockázat / rollback
Csak a router változik. Visszavonás: a PR visszafordítása.

### DoD
- [ ] #1 Vendégként megnyitott védett cím belépés után megnyílik, a paramétereivel együtt.
- [ ] #2 A `from` nem vihet idegen címre és belépési oldalra.
- [ ] #3 Kijelentkezés után a belépés a kezdőlapra visz.

## 🧪 Tesztállapot
Widgettesztek.

## 🌍 Lokalizáció
Nem érinti.

## 📎 Kapcsolódások
- `docs/architect/routing_integrity.md`
