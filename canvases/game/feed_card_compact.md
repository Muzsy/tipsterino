# Tömör meccskártya a barátok tippjeivel

## 🎯 Funkció
Az 1, X és 2 doboza a leghosszabb avatarlistához igazodott, ezért a többi magas és üres volt.

## 🧠 Fejlesztési részletek
Az `OutcomeOdds` egy sorban mutatja az oddst, alatta az `OutcomeTippers` csak azokat a kimeneteleket, amelyekre valaki tippelt. A főoldal és az „Összes” oldal ugyanazt a `FeedCardView` kártyát használja.

### Kockázat / rollback
Csak megjelenítés. Visszavonás: a PR visszafordítása.

### DoD
- [ ] #1 Az odds doboza egy sor magas, bármennyien tippeltek.
- [ ] #2 A tippelők a kimenetelük mellett, egymás mellett látszanak; sok tippelőnél gomb nyitja ki a többit.
- [ ] #3 Hosszú névvel, 320, 390 és 760 képpont szélesen, mind a hat kinézetben, világosban és sötétben is elfér.

## 🧪 Tesztállapot
Widgettesztek, képernyőképek.

## 🌍 Lokalizáció
Új kulcs: `feed_more_people` (HU, EN).

## 📎 Kapcsolódások
- `docs/core_logic/match_feed.md`
