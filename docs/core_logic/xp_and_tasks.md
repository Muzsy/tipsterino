# XP, szintek és feladatok

Az XP a TippCointól független: nem költhető el, nem váltható be, és a ranglistába sem számít bele. A kliens csak olvassa.

## Olvasás: `get_tasks()`
Csak bejelentkezve hívható. Hívás előtt a saját haladást is frissíti, így a most leadott szelvény azonnal látszik.

| Mező | Tartalom |
| --- | --- |
| `xp`, `level` | összes XP és a szint |
| `level_xp`, `next_level_xp` | a mostani és a következő szint XP-határa |
| `tasks` | a mai és e heti feladatok: `id`, `period` (`day`, `week`), `title_hu`, `title_en`, `progress`, `target`, `xp`, `completed`, `ends_at`, `closes_at`, `metric`, `is_shared`. A `closes_at` a napi kérdés napi feladatainál a kérdés lezárása: utána a feladat aznap már nem teljesíthető, az app ezt kiírja, és nem ajánlja. Egyébként `null`, akkor is, ha a leadott válasz még az eredményre vár. A `metric` alapján nyitja meg az app azt a helyet, ahol a feladat teljesíthető (`TaskCard`); új mércét ott is fel kell venni, addig a kártya nem kattintható |

A szint a `get_profile()` válaszában is benne van (`level`), és ugyanaz látja, aki a statisztikát.

## XP: `xp_ledger`
- Egy sor egy jóváírás, a forrásával (`source`, `reference_id`). Ugyanaz a forrás egy felhasználónak egyszer írható jóvá.
- Forrás lehet feladat (`task`), megnyert kihívás (`challenge`), megnyert csapatmeccs (`team_match`), helyes napi válasz (`daily_question`), a gép ellen megnyert forduló (`machine`), első lépés (`first_step`) és jelvény (`badge`, lásd `docs/core_logic/badges.md`).
- A sorok nem módosíthatók; csak a fiók törlésével tűnnek el.
- A szint határa `xp_level_step × szint × (szint − 1) / 2`, 100-as lépéssel 0, 100, 300, 600, 1000 XP. A lépés módosítása mindenki szintjét újraszámolja.

## Szintjutalmak
- A `level_rewards` tábla mondja meg, melyik szint mit ad: keret és cím (`frame`), keretszín (`color`), reakció (`reaction`) vagy még egy kitűzhető jelvény (`pin`). A 20. szintig minden szint ad valamit, utána minden ötödik.
- **A szinteknek nincs vége.** Az utolsó keret fölött a keretre rákerül a szint, a cím pedig tízszintenként új sorszámot kap.
- Bővítés 100-ig és tovább: új sorok a `level_rewards` táblába, migrációval. Új `code` előtt az appnak is ismernie kell (`LevelFrameKind`, `FrameColor`, `TipReaction`), mert a régi app az ismeretlen jutalmat kihagyja.
- A játékos választ (`set_look`), a szerver a `profile_looks` táblában tárolja. Választás nélkül a legmagasabb keret és cím látszik.
- Másokét a `get_looks` adja, egy hívással a képernyő összes avatarjához. Aki a szintet nem láthatja, az ezt sem.
- Szintlépéskor `level_up` esemény készül.
- TippCoin nem lehet jutalom.
- Kapcsoló: `level_rewards_enabled`, alapból 0, 2 = csak a tesztelőknek.
- Az összes XP és a következő szintig hiányzó XP a Feladatok oldalon és a saját Szintjutalmak ablakban látszik (`LevelProgress`). A saját profilkártya alján a labda és a hiányzó XP van (`ProfilePitch`), koppintásra a Szintjutalmak nyílik. Ha a játékos szintet lépett, mióta a kártyát utoljára látta, a labda bemegy a kapuba, és a következő szint elölről indul; ez csak addig él, amíg az app nyitva van. Másnak csak a szintje látszik.
- Az oldal kinézete nem szintjutalom, az a Plusz csomagé. XP-t venni nem lehet.

## Feladatok: `tasks` és `task_rounds`
- A `tasks` a készlet, a `task_rounds` az, amit egy adott napon vagy héten mindenki megkap. Új feladat felvétele egy új sor, appkiadás nélkül.
- Naponta és hetente 3-3 feladat indul (`tasks_per_day`, `tasks_per_week`), magyar idő szerinti éjfélkor. Az kerül sorra, amelyik a legrégebben volt. A napi készlet 15 feladat, ebből kettő a napi kérdéshez tartozik. Ha az időszakban nincs meccs, találatot kérő feladat nem indul.
- Módosítás azonnal hat, a futó feladatra is, és bekerül az `app_settings_log` táblába. `is_enabled = false` a futó feladatot is elrejti.
- **Tétért vagy a szelvények számáért nem járhat jutalom**, mert túlzott játékra ösztönözne.

| `metric` | Mit számol |
| --- | --- |
| `ticket_leagues` | bajnokságok száma a legjobb szelvényen |
| `matches` | különböző meccsek a leadott szelvényeken |
| `leagues` | különböző bajnokságok a leadott szelvényeken |
| `active_days` | hány napon adott le szelvényt |
| `hits` | eltalált meccsek |
| `challenges` | indított vagy elfogadott kihívások |
| `games` | kihívások, gép elleni fordulók és csapatmeccsek, amelyekben játszott |
| `game_hits` | eltalált meccsek ezekben a játékokban |
| `question_answers`, `question_hits` | megválaszolt, illetve eltalált napi kérdések |

Az `outcome` és a `min_odds` szűkítés: csak az ilyen tipp számít. Találatnál a `min_goals` a meccs gólszámát szűkíti, az `is_comeback` pedig azokra a meccsekre, amelyeket nem a félidőben vezető csapat nyert meg.

A `requires_setting` egy kapcsoló kulcsa: a feladat csak akkor kerül sorra, ha az be van kapcsolva. A már futó forduló a kikapcsolás után is végigmegy.

### Tét nélküli tippek és a heti közös feladat
Kapcsoló: `free_tips_in_tasks`, alapból 0, 2 = csak a tesztelőknek.
- Bekapcsolva a `matches`, `leagues`, `active_days` és `hits` a kihívásban, a csapatmeccsen és a gép ellen adott tippet is számolja. A `ticket_leagues` továbbra is csak szelvényből teljesíthető. A `hits` mércéjű jelvényekre ugyanez igaz.
- Minden játék tippjei egy nézetben vannak: `all_tips`. Új játékot ide kell felvenni.
- 1-es állásnál, ha a gép elleni játék is be van kapcsolva, a heti feladatok egyike mindig közös (`tasks.is_shared`). Ezek barát nélkül, a gép ellen is teljesíthetők, ezért a csak baráttal teljesíthető `weekly_challenge` ilyenkor nem kerül sorra. A 2-es állás a közös feladatot nem indítja el, mert a heti készlet mindenkinek ugyanaz.
- A kihívásban adott tipp csak akkor lehet találat, ha a másik fél is játszott.

### Találatok
- A meccs a leadáskor ismert kezdése szerinti napba és hétbe számít, akkor is, ha az eredmény éjfél után érkezik. A lejárt feladatot ezért a halasztási várakozás (`postponed_wait_hours`) után még egy napig figyeljük.
- Ha valaki ugyanarra a meccsre többféle kimenetelt tippelt, az nem találat: különben minden kimenetel megjátszása biztos XP lenne. Bekapcsolt `free_tips_in_tasks` mellett ez a különböző játékokban adott tippekre is igaz.

## Első lépések: `first_steps`
Egyszeri feladatok az új játékosnak a főoldalon és a Feladatok oldalon, ebben a sorrendben: játék a gép ellen, barát, kihívás, csapat, napi kérdés, első szelvény, értesítés. Mindegyik egyszer ad XP-t.
- Kapcsoló: `first_steps_enabled` (0 = ki, alapérték; 1 = be; 2 = csak a tesztelőknek). A regisztráció után `first_steps_days` (30) napig látszanak.
- A gép, a csapat, a napi kérdés és az értesítés lépése csak akkor jelenik meg, ha a saját kapcsolójuk is be van kapcsolva.
- Az új játékosnak induló útmutató ide vezet: `docs/core_logic/guide.md`.
- A `get_tasks()` írja jóvá és adja vissza (`first_steps`), ezért külön ütemezett feladat nincs. Teljesítéskor `task_completed` esemény készül, `first_…` kóddal.
- A játékos elrejtheti (`hide_first_steps()`); a teljesített lépésért ezután is jár az XP. Ha mind kész, magától eltűnik.
- Az értesítéshez a böngésző engedélyt kér, de csak a Beállítások kapcsolójánál; a lépés oda visz.
- Új lépéshez migráció kell: a `first_step_done()` tudja, mi számít késznek.

## Jóváírás: `award_tasks()`
- Ötpercenként fut, egy perccel az elszámolás után, és minden `get_tasks()` híváskor. Mindig a leadott tippekből számol újra, ezért ismételhető, és egy kimaradt futást a következő pótol.
- Nem része a szelvényleadásnak és az elszámolásnak: hibája TippCoint nem érinthet.
- Teljesítéskor egy `task_completed` esemény készül (`docs/data_model/user_events_table_doc.md`).

## Bővítés csapatokra
A `tasks.scope` ma csak `personal`. A közös célú feladat új `team` értékkel jön, a csapat XP-je pedig az `xp_ledger` soraiból összegezhető a tagság időszakára.

## Ellenőrzés
`supabase/sql_checks/xp_and_tasks_checks.sql`, `supabase/sql_checks/free_tips_in_tasks_checks.sql`, `supabase/sql_checks/first_steps_checks.sql`
