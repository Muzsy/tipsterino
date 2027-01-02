# Focikvíz 4 mp-es automatikus továbbhaladás és görgetésmentes párbaj

A Focikvíz gép elleni módjában a válasz kiválasztása után ne legyen „Következő kérdés” / „Eredmény” gomb és ne kelljen görgetni:

- **Görgetésmentes elrendezés:** `MoreLessLayout`-tal a négy válaszlehetőség alul fixen elfér, a felette lévő kártya pedig megkapja a maradék helyet.
- **4 másodperces megoldáskártya:** válasz után a felső kártya helyben átvált a megoldásra (`Helyes!` / `Nem talált` + magyarázat + 4 mp-es sáv), a négy válaszlehetőség alatta színnel és a gép jelvényével kiemelve marad, majd 4 másodperc múlva automatikusan jön a következő kérdés (vagy a ráadás átvezetője, illetve az eredményképernyő).
- **Tisztább eredményképernyő:** a végén eltűnik a *Kérdések visszanézése* blokk, pontosan a *Focikártya-csata* és *Több vagy kevesebb?* eredményképernyője mintájára.
