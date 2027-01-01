# Focikvíz

A **Játék → Gyors játékok → Focikvíz** öt, egyenként négyválaszos kérdést ad. A választ rögtön értékeli, magyarázatot mutat, a végén összesíti a pontszámot. A befejezetlen kör újranyitáskor folytatható. A válogatás a még meg nem válaszolt kérdéseket veszi előre, majd a legrégebben megválaszoltakat.

A `football_quiz_enabled` kapcsoló 0 állásban kikapcsolt, 1 állásban elérhető a bejelentkezett játékosoknak, 2 állásban elérhető a tesztelőknek. A migráció 0 értékkel hozza létre. A plakáthoz a Játék fül és a játékközpont kapcsolója is szükséges.

## Kérdések feltöltése

Az **Admin → Focikvíz** fülön egy 1–250 elemes JSON-tömböt lehet beilleszteni. A mentés a teljes csomag ellenőrzése után történik. A pozíciók 0-tól indulnak, a `correct` ugyanazt a lehetőséget jelöli mindkét nyelven. A megjelenítési sorrendet a szerver keveri. A `difficulty` értéke 1 és 3 közötti. A kategóriakód később tematikus válogatáshoz használható. A forrás HTTPS-hivatkozás.

```json
[
  {
    "id": "world_cup-2022",
    "category": "world_cup",
    "difficulty": 1,
    "source": "https://www.fifa.com/en/tournaments/mens/worldcup/articles/world-cup-champions-1982-2026-italy-argentina-germany-brazil-france-spain",
    "active": true,
    "correct": 0,
    "translations": {
      "hu": {
        "prompt": "Ki nyerte a 2022-es férfi-vb döntőjét?",
        "options": ["Argentína", "Franciaország", "Brazília", "Németország"],
        "explanation": "Argentína 3–3 után tizenegyesekkel győzte le Franciaországot."
      },
      "en": {
        "prompt": "Who won the 2022 men’s World Cup?",
        "options": ["Argentina", "France", "Brazil", "Germany"],
        "explanation": "Argentina beat France on penalties after a 3–3 draw."
      }
    }
  }
]
```

Új azonosító új kérdést hoz létre. Meglévő azonosító cseréjéhez küldd be a teljes új változatot. A kérdést `active: false` állapottal lehet kivonni a következő körökből. A már kiosztott kérdések a saját körükben megtartják az eredeti szöveget, sorrendet és helyes választ. A HU és EN ugyanazt a kérdésazonosítót használja, ezért a nyelvváltás nem nullázza az előzményeket.

A kezdőcsomag 58 kérdése a FIFA és az UEFA döntőkről közölt adataiból készült. [FIFA 1930–1978](https://www.fifa.com/en/articles/world-cup-champions-1930-1978-uruguay-italy-germany-brazil-england-argentina) · [FIFA 1982-től](https://www.fifa.com/en/tournaments/mens/worldcup/articles/world-cup-champions-1982-2026-italy-argentina-germany-brazil-france-spain) · [Eb-döntők](https://www.uefa.com/uefaeuro/history/news/0259-0e5e039dd8b6-ac24fc62a240-1000/) · [BL-döntők](https://editorial.uefa.com/resources/0282-18407a7a3056-fed61d05639b-1000/ucl_202223_finals_md13.pdf)

## Adatkezelés

A szerver privát sémában tárolja a kiosztott köröket, a válaszokat, a pontszámot és a kérdésenkénti utolsó válasz idejét. A játékos csak a saját körén léphet. A kérdésbetöltés nem küldi a helyes választ, az értékelés csak a tipp rögzítésekor adja vissza. A játékosadatok a profil törlésével együtt törlődnek.
