**PASS**

## Meta

- Task slug: `football_quiz_challenges`
- Canvas: `canvases/football_quiz_challenges.md`
- Goal: `codex/goals/canvases/fill_canvas_football_quiz_challenges.yaml`
- Dátum: 2027-01-02
- Kiadott forrás: `main`, `2afe972`
- Fókusz: játékszabályok, Supabase, Flutter, lokalizáció, értesítések

## Scope

- A Focikvíz meghívásos, 2–8 fős gyors játék. Az öt kérdést a szerver egyszer sorsolja ki. A nyelv a játékos beállítását követi.
- A meglévő közös XP- és TippDuck-keretből jár jutalom. A kérdésbank kezelése a meglévő adminfelületen történik.

## Változások

- Adatbázis: `20270102094555_football_quiz_challenges.sql` és `football_quiz_challenges_checks.sql`. A migráció kezeli a résztvevőket, a határidőt, az eredményt és a meglévő jutalomkönyvelést.
- Flutter: `app_router.dart`, a `football_quiz/` feature, `play_game.dart`, `play_games_provider.dart`, `play_game_tile.dart`, `shop.dart` és `penalty_providers.dart`. Meghívás, kérdések, eredmény és előzmények a Gyors játékok mellett.
- Értesítések: `user_event.dart`, `events_filter.dart`, `events_inbox_screen.dart`, `event_picture.dart`, `news_provider.dart`, `notice_host.dart`, illetve `notification.ts` és `send_test.ts`.
- Két nyelv: `app_en.arb`, `app_hu.arb` és a három generált lokalizációs Dart-fájl.
- QA és dokumentáció: `football_quiz_test.dart`, `play_hub_test.dart`, `docs/core_logic/{football_quiz,play_tab,shop}.md`, canvas, goal, checklist és riport.

## Verifikáció

- `./scripts/verify.sh --report codex/reports/football_quiz_challenges.md` → PASS. Az elemzés tiszta, 877 teszt sikeres.
- A migráció és a `supabase/sql_checks/football_quiz_challenges_checks.sql` átment a teszt VPS-en visszagörgetett tranzakcióban. A teszt ellenőrzi a részvételi jogosultságot, az öt kérdés HU/EN egyezését, a megoldások láthatóságát, a döntetlent, a lejáratot és a közös jutalomkeretet.
- A két érintett Flutter widgettesztfájl 18 tesztje átment. A magyar és angol kérdésnézet 320 képponton is ellenőrizve.
- `npx --yes deno test send_test.ts` a `supabase/functions/send-push` mappában → 2 teszt átment.
- `./scripts/vps_release.sh teszt` → `20270102T100219Z-2afe972`. A tesztoldali kihíváskapcsoló 1, a 24 órás határidő és a lezáró adatbázis-feladat aktív. A TippDuck-jóváírás a tesztoldali bolt tesztelői elérését követi.
- Chromium, 390 × 790, két tesztfiók. A magyar meghívás megjelent az angol játékos értesítései között. Mindkét fiók végigjátszotta ugyanazt az öt kérdést, lezárás után egyezett a megoldássorrend. A két jogosult fióknál 1–1 TippDuck jelent meg. A teszt ellenőrizte a pontszámot és az eredményhez tartozó XP-t.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2027-01-02T10:58:25+01:00 → 2027-01-02T11:03:09+01:00 (284s)
- parancs: `./scripts/check.sh`
- log: `/home/muszy/projects/tipsterino-vps/codex/reports/football_quiz_challenges.verify.log`
- git: `main@a71b00b`
- módosított fájlok (git status): 3

**git status --porcelain (preview)**

```text
?? codex/codex_checklist/football_quiz_challenges.md
?? codex/reports/football_quiz_challenges.md
?? codex/reports/football_quiz_challenges.verify.log
```

<!-- AUTO_VERIFY_END -->

## DoD → Evidence Matrix

| Pont | Bizonyíték |
| --- | --- |
| Meghívás, 2–8 játékos, határidő | `football_quiz_screen.dart`, `football_quiz_challenges_checks.sql` |
| Egyszer sorsolt, közös HU/EN kérdéssor, lezárás után megoldások | `football_quiz_game_screen.dart`, `football_quiz_challenges_checks.sql` |
| Győztes vagy holtverseny, meglévő közös jutalomkeret | `20270102094555_football_quiz_challenges.sql`, `football_quiz_challenges_checks.sql` |
| Játék fül, értesítések és böngészős push | `play_games_provider.dart`, `events_inbox_screen.dart`, `notification.ts`, `send_test.ts` |
| Tesztoldali kiadás | `20270102T100219Z-2afe972`, kétfiókos Chromium-ellenőrzés |

## Advisory notes

—
