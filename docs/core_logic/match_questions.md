# Meccskérdések

A kihívás és a heti csapatmeccs meccseiről feltett kérdések („Lesz gól az első félidőben?”). A helyes válasz pontot ad a tippek pontjához. Tét és külön jutalom nincs.

## Be- és kikapcsolás
| `app_settings` kulcs | Alapérték | Mit állít |
| --- | --- | --- |
| `match_questions` | 0 | ennyi kérdés jár egy új kihíváshoz és csapatmeccshez, legfeljebb 3; 0 = ki. Javasolt: 2 |
| `match_question_points` | 1 | a helyes válasz pontja |

Kikapcsolva új kérdés nem készül; a már feltettek végigmennek. Bekapcsolás előtt az adatkezelési tájékoztatóba be kell kerülnie, hogy ezeket a válaszokat is tároljuk.

## A kérdések
- A szerver a kihívás, illetve a forduló létrehozásakor sorsolja őket, különböző meccsekről és különböző fajtából. Mindenki ugyanazokat kapja, pontjuk ekkor rögzül.
- A fajták és a válaszok a napi kérdéséi (`docs/core_logic/daily_question.md`), ugyanazzal a feltétellel: félidei és statisztikai kérdés csak olyan bajnokságból készül, amelyhez van ilyen adat.
- A szerver csak kódot küld, a szöveg az appban van. A régebbi app az ismeretlen fajtát nem mutatja.
- Gólszerzős kérdés nincs, mert a játékoskereteket nem töltjük le.

## Válasz
- Egy koppintás, külön mentéssel; az első meccs zárásáig módosítható.
- Csapatmeccsen csak azé számít, aki a meccsekre is tippelt. Az „esélyesek” ellenfél nem válaszol, így pontot sem kap érte.
- A barát válasza a kihívásban csak az adott meccs kezdése után látszik. Csapatmeccsen mások válasza nem látszik.

## Lezárás
- A `settle_match_questions()` azt zárja le, amire a meccs már választ ad. A kihívás és a forduló megvárja a kérdéseit.
- Érvénytelen (`void`, 0 pont) a kérdés, ha a meccs érvénytelen, vagy ha 6 órával a kezdés után sincs hozzá adat. Az elkésett válasz (előrehozott meccsnél) nem számít.

## Függvények
- `answer_match_question(p_question_id, p_answer)`: igaz, ha elmentette. Rossz válasznál `22023` (`invalid_answer`).
- A `get_challenge()` és a `get_team_match()` válaszában `questions`: `id`, `kind`, `options`, `fixture_id`, `points`, `status`, `correct_answer`, `my_answer`, a kihívásban `their_answer` is.

## Ellenőrzés
`supabase/sql_checks/match_questions_checks.sql`, `app/test/widget/challenges_test.dart`, `app/test/widget/teams_test.dart`
