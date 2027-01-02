# Focikvíz

A **Játék → Gyors játékok → Focikvíz** 2–8 fős baráti kihívás. A meghívás az Értesítések között, nyitott appban felugró jelzésként, böngészős engedély esetén pushként is megjelenik. A kihívások elérhetők a Játék fülről és a Focikvíz előzményeiből.

- Minden résztvevő ugyanazt az öt, egyenként négyválaszos kérdést és válaszsorrendet kapja, a saját nyelvén. Az indításkor a szerver egyszer sorsol, és a társaság számára új kérdéseket veszi előre. A játékosok egyszerre vagy eltérő időpontban válaszolhatnak a kihívás határidejéig.
- A helyes válasz egy pont. Legalább két végigjátszott kérdéssor kell az eredményhez. A legtöbb találat nyer, azonos legjobb pontszámnál holtverseny van. A szerver a végigjátszóknak a lezárás után adja vissza a helyes válaszokat és a magyarázatokat.
- A nap első gyorsjáték-győzelme közösen `penalty_first_win_xp` XP. Hetente az első `shop_penalties_per_week` végigjátszott gyors játékért `shop_penalty_points` TippDuck jár, a többi gyors játékkal közösen. A holtversenyhez nem tartozik győzelmi XP.
- A `football_quiz_answer_hours` alapértéke 24. A `football_quiz_enabled`, a `football_quiz_challenges_enabled` és a `football_quiz_machine_enabled` kapcsolók 0 értéke kikapcsolt, 1 értéke bejelentkezett, 2 értéke tesztelői elérést ad. A kihíváshoz az első kettő, a gép elleni játékhoz mindhárom szükséges. A korábbi RPC-k a kihívásra átállított játékosoknál lezárják az egyéni mód elérését.
- **Gép ellen:** naponta `football_quiz_machine_per_day` (alapérték 3), klubtagnak `member_football_quiz_machine_per_day` (alapérték 10) játék indítható (`start_football_quiz_machine()`). A szerver minden meccs elején kisorsolja a gép formáját (`1–3`), és a kérdés nehézsége (`difficulty` `1–3`) alapján dönti el a gép válaszát még a kérdés sorsolásakor. Minden megválaszolt kérdés után a megoldás és a magyarázat (`turns`, csak a már megválaszolt kérdésekre) helyben váltja a kérdéskártyát (mobilon a válaszlehetőségek felett `MoreLessLayout`-ban görgetés nélkül, `700px` feletti asztali nézetben pedig a többi gyors játékhoz igazodva kétoszlopos elrendezésben a válaszok mellett), a gép tippje és a helyes opció kiemelve; a játékos a kártya jobb alsó sarkában lévő `Következő` (az utolsó kérdésnél `Eredmény`) gombbal lép tovább. Ha öt kérdés után döntetlen az állás, **hirtelen halál** következik egy átvezető képernyővel: a szerver egy-egy új, a meccsben még nem szereplő kérdést ad hozzá, amíg különbség nem alakul ki (legfeljebb 10 ráadáskérdésig; ha addig is egyenlő, vagy elfogy a kérdésbank, döntetlennel zárul). A lezárás a többi gyors játék mintájára figurás eredményképernyőt és visszavágó gombot mutat, külön kérdésvisszanézés nélkül.
- Útvonalak: `/football-quiz` gép- és barátválasztás, előzmények; `/football-quiz/:gameId` meghívás, játék, hirtelen halál és eredmény. A `close-football-quiz-challenges` adatbázis-feladat percenként zárja a lejárt játékokat.

## Kérdések feltöltése

Az **Admin → Focikvíz** fülön egy 1–250 elemes JSON-tömböt lehet beilleszteni. A mentés a teljes csomag ellenőrzése után történik. A pozíciók 0-tól indulnak, a `correct` ugyanazt a lehetőséget jelöli mindkét nyelven. A megjelenítési sorrendet a szerver keveri. A `difficulty` értéke 1 és 3 közötti. A kategóriakód később tematikus válogatáshoz használható. A forrás HTTPS-hivatkozás.

```json
[
  {
    "id": "world_cup-2022",
    "category": "world_cup",
    "team_edition": 2022,
    "difficulty": 1,
    "source": "https://www.fifa.com/en/tournaments/mens/worldcup/articles/world-cup-champions-1982-2026-italy-argentina-germany-brazil-france-spain",
    "active": true,
    "correct": 0,
    "translations": {
      "hu": {
        "prompt": "Ki nyerte a 2022-es férfi-vb döntőjét?",
        "options": ["Argentína", "Franciaország", "Horvátország", "Marokkó"],
        "explanation": "Argentína 3–3 után tizenegyesekkel győzte le Franciaországot."
      },
      "en": {
        "prompt": "Who won the 2022 men’s World Cup?",
        "options": ["Argentina", "France", "Croatia", "Morocco"],
        "explanation": "Argentina beat France on penalties after a 3–3 draw."
      }
    }
  }
]
```

Új azonosító új kérdést hoz létre. Meglévő azonosító cseréjéhez küldd be a teljes új változatot. A kérdést `active: false` állapottal lehet kivonni a következő körökből. A már kiosztott kérdések a saját körükben megtartják az eredeti szöveget, sorrendet és helyes választ. A HU és EN ugyanazt a kérdésazonosítót használja, ezért a nyelvváltás nem nullázza az előzményeket.

### A kérdésbank letöltése

Az **Admin → Focikvíz → Kérdésbank letöltése (JSON)** gomb az aktív és a visszavont kérdéseket is letölti a `football-quiz-questions.json` fájlba. A fájl két nyelven tartalmazza a kérdésszöveget, a válaszokat és a magyarázatokat. A megoldás, a forrás, a nehézség és a beállított `team_edition` is benne van. A letöltéshez adminisztrátori jogosultság kell.

A tartalom ugyanazt a JSON-tömbformátumot használja, mint a feltöltés. Ha a kérdésbank már 250-nél több elemet tartalmaz, visszatöltéskor oszd szét legfeljebb 250 elemes tömbökre.

### Odaillő csapatválaszok

A csapatneves döntős kérdéseknél a válaszlehetőségek az adott torna négy legjobb csapatából jönnek. Ahol a torna akkori rendszere nem rendezett elődöntőt, a döntősök és a korabeli lebonyolítás alapján utánuk következő két csapat szerepel. Az 1992/93-as BL-ben ez a két csoportmásodik. A 2022-es vb esetében a lista Argentína, Franciaország, Horvátország és Marokkó.

Új csapatneves kérdéshez add meg a `team_edition` számot a `category` mellett. A BL-nél a döntő évét add meg. Az import ellenőrzi a négy csapatot mindkét nyelven, és azt is, hogy azonos sorszámnál ugyanaz a csapat szerepeljen. A mentett évjárathoz kapcsolt kérdések későbbi javításai is ellenőrzöttek. Az ismeretlen, megadott évjáratot visszautasítja. A megoldást továbbra is a szerkesztő ellenőrzi a forrás alapján.

Az évjárattábla a kezdőcsomag tornáit fedi le. A régi, évjárathoz nem kapcsolt kérdések továbbra is feltölthetők. Az eredményt vagy egyéb tényt kérő feladványhoz nem kell `team_edition`. A forrásból ellenőrzött új évjárat az adatbázisban bővíthető. [2022-es vb](https://www.fifa.com/en/articles/knockout-phase-possible-opponents-road-to-the-final-fifa-world-cup-qatar-2022) · [Eb-eredmények](https://en.wikipedia.org/wiki/UEFA_European_Championship#Results) · [BL-évadok](https://www.rsssf.org/tablese/ec1.html)

### Hihető rossz válaszok

- Az eredménykérdés nevezze meg a két csapatot a számpár sorrendjében. A lefújáskori eredménybe a hosszabbítás góljai beleszámítanak. A tizenegyespárbaj góljai külön eredményt alkotnak. Megismételt döntőnél a kérdés nevezze meg, melyik meccsre vonatkozik.
- A rossz eredmények a helyeshez közeli, az adott mérkőzésen elképzelhető számpárok legyenek. A kezdőcsomagban legfeljebb két gól a két csapat eltérésének összege. Kerüld a feltűnően különböző gólmennyiséget és az ugyanarra a kérdésre más értelemben helyes válaszokat.
- Olvasd végig a kérdést a négy válasszal mindkét nyelven. A kérdésben név szerint szereplő csapat ne legyen mechanikusan kizárható válasz.
- Az eredmények ellenőrzéséhez használható a [vb-döntők archívuma](https://www.rsssf.org/tablesw/worldcup.html), az [UEFA Eb-döntőinek összesítése](https://www.uefa.com/uefaeuro/history/news/0259-0e5e039dd8b6-ac24fc62a240-1000/) és a [BL-döntők archívuma](https://www.rsssf.org/tablese/ec1.html).

A kezdőcsomag 58 kérdése a FIFA és az UEFA döntőkről közölt adataiból készült. [FIFA 1930–1978](https://www.fifa.com/en/articles/world-cup-champions-1930-1978-uruguay-italy-germany-brazil-england-argentina) · [FIFA 1982-től](https://www.fifa.com/en/tournaments/mens/worldcup/articles/world-cup-champions-1982-2026-italy-argentina-germany-brazil-france-spain) · [Eb-döntők](https://www.uefa.com/uefaeuro/history/news/0259-0e5e039dd8b6-ac24fc62a240-1000/) · [BL-döntők](https://editorial.uefa.com/resources/0282-18407a7a3056-fed61d05639b-1000/ucl_202223_finals_md13.pdf)

## Adatkezelés

A szerver privát sémában tárolja a kiosztott köröket, a válaszokat, a pontszámot és a kérdésenkénti utolsó válasz idejét. A játékos csak a saját körén léphet. A kérdésbetöltés nem küldi a helyes választ, az értékelés csak a tipp rögzítésekor adja vissza. A játékosadatok a profil törlésével együtt törlődnek.
