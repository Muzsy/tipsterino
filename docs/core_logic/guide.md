# Útmutató új játékosoknak

Az első belépés után pár rövid lépésben, a valódi képernyőkön mutatja be az appot. A háttér elsötétül, csak az marad világos, amiről a lépés szól.

| Lépés | Képernyő | Amire mutat |
| --- | --- | --- |
| `welcome` | `/home` | – |
| `play` | `/play` | Új játék, Játék fül |
| `friends` | `/play` | Barátok ikon a fejlécben |
| `team` | `/team` | a csapatok bemutatása; csak bekapcsolt `teams_enabled` mellett |
| `shop` | `/shop` | a pontok doboza; csak annak, aki a boltot látja (`shop_enabled`). A pontok nevét a `shop_points` kulcs adja |
| `ticket` | `/matches` | az első meccs, Meccsek fül |
| `start` | `/home` | Első lépések; innen egy gombbal gép elleni játék indítható, ha aznap még lehet |

## Szabályok
- **Kapcsoló:** `guide_enabled` (0 = ki, alapérték; 1 = be; 2 = csak a tesztelőknek). Csak bekapcsolt `play_hub_enabled` mellett hat.
- **Magától** csak annak indul el, aki a kapcsoló legutóbbi átállítása után regisztrált (`is_guide_due()`), és csak a kezdőlapon, hogy meghívót vagy játékot ne szakítson félbe. Aki már játszik, annál nem ugrik fel, a tesztelőknél sem: ők a Beállításokból indítják.
- **Kihagyható** minden lépésnél, Escape-pel is. A befejezést és a kihagyást a `guide_seen` tábla őrzi (`mark_guide_seen()`), ezért másik eszközön sem jön elő újra.
- **Újraindítás:** Beállítások, „Útmutató”.
- Közben az alatta lévő képernyő nem használható.

## Bővítés
Új lépés: `GuideStep`, a szövege a `GuideCard`-ban. Amire mutat, azt a képernyőn `GuideTarget` jelöli. Ha a megjelölt elem épp nincs a képernyőn, a lépés kiemelés nélkül jelenik meg.

## Ellenőrzés
`supabase/sql_checks/guide_checks.sql`, `app/test/widget/guide_test.dart`
