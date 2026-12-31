# Napi kérdés

Naponta egy kérdés egy aznapi meccsről, mindenkinek ugyanaz. Nincs tétje; a helyes válasz XP-t ér, az egymást követő helyes válaszok sorozatot adnak.

## Be- és kikapcsolás
| `app_settings` kulcs | Mit állít |
| --- | --- |
| `daily_question_enabled` | 0 = ki (alapérték), 1 = be, 2 = csak a tesztelőknek. Kikapcsolva új kérdés nem készül, és az appban nem látszik |
| `daily_question_xp` | a helyes válasz XP-je, alapból 10 |

Bekapcsolás előtt az adatkezelési tájékoztatóba be kell kerülnie, hogy a válaszokat tároljuk, és a sorozatot a barátok látják.

## A kérdés
- Magyar idő szerint naponta egy (`daily_questions.day`). Lehetőleg esti, magyar idő szerint 18 óra után kezdődő meccsről szól, hogy napközben is lehessen válaszolni: az estiek közül az kerül sorra, amelynek a bajnoksága a meccslistában elöl áll, azon belül a későbbi kezdésű. Ha nincs esti meccs, a nap legkésőbb kezdődő meccse jön. Ha nincs olyan meccs, amely legalább egy óra múlva kezdődik, aznap nincs kérdés.
- A szerver csak a fajta kódját küldi, a szöveg az appban van, így minden nyelven megjeleníthető. Új fajtához appkiadás kell; a régebbi app az ismeretlen fajtát nem mutatja.
- A legrégebben feltett fajta jön. Félidei és statisztikai kérdés csak olyan bajnokságból készül, amelyhez az elmúlt 60 napban volt ilyen adat, és be van kapcsolva a `match_data_enabled`.

| `kind` | Válaszok | Miből dől el |
| --- | --- | --- |
| `both_score`, `three_goals` | `yes`, `no` | a rendes játékidő eredménye |
| `first_half_goal` | `yes`, `no` | félidei eredmény |
| `more_shots_on`, `more_corners` | `home`, `draw`, `away` | statisztika |
| `ten_corners` | `yes`, `no` | statisztika |

## Válasz és lezárás
- A válasz a kezdésig módosítható. Ha a meccset előrehozzák, az új kezdés számít.
- Kezdés után, ha a játékos nem válaszolt, a gombok helyett az látszik, hogy a mai kérdés lezárult. A napi kérdés napi feladatai és első lépése ugyanezt jelzik (`daily_question_closes_at()`).
- A `settle_daily_questions()` ötpercenként lezárja azt, amire a meccs már választ ad. A később javított statisztika a lezárt kérdést nem módosítja.
- Elmaradt meccsnél, vagy ha 36 óra múlva sincs adat, a kérdés érvénytelen (`void`), és a sorozatba nem számít. Statisztikai kérdésnél a hosszabbítás is ezt jelenti, mert a statisztika a hosszabbítást is tartalmazza.

## Sorozat
A legutóbbi hibás válasz óta adott helyes válaszok száma. **A kihagyott nap nem szakítja meg**, hogy senkit ne kényszerítsen napi belépésre. A barátok közül az öt leghosszabb sorozat látszik; privát profilé nem.

## Függvények
- `get_daily_question()`: a mai kérdés, a legutóbb megválaszolt, a saját sorozat és a barátoké. Kikapcsolva `null`.
- `answer_daily_question(p_question_id, p_answer)`: hibái `question_closed`, `invalid_answer`, `question_not_found`.

## Ellenőrzés
`supabase/sql_checks/daily_question_checks.sql`, `app/test/widget/daily_question_test.dart`
