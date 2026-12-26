# Jelzés a kihívások fülein

## 🎯 Funkció
A Kihívások oldalon látszik, hogy a Nyitott vagy a Lezárt fülön van-e új esemény.

Nem cél: az események szövege, a listák élő frissítése.

## 🧠 Fejlesztési részletek
* Az ok: a menü jelzett, de az oldal az üres Nyitott fülön nyílt meg, miközben az új esemény a Lezárton volt.
* Mindkét fülön számláló: hány ottani kihívásban történt új.
* Ha nincs nyitott kihívás, de egy lezártban van új, a Lezárt fül nyílik meg. Ez egyszer, az adatok megérkezésekor dől el; utána csak a felhasználó vált.

## 🧪 Tesztállapot (DoD)
- [ ] #1 Számláló azon a fülön, ahol új esemény van
- [ ] #2 A Lezárt nyílik meg, ha csak ott van mit nézni
- [ ] #3 Minden más esetben a Nyitott nyílik meg

## 🌍 Lokalizáció
Nincs új szöveg.
