# Jelvények

Tartós jelek arról, mit ért el a játékos. Mindegyik egyszer szerezhető meg, egyszeri XP jár érte, és nem vész el. TippCoin nem jár érte.

## Be- és kikapcsolás
`app_settings.badges_enabled`: 0 = ki (alapérték), 1 = be, 2 = csak a tesztelőknek. A korábbi eredmények is számítanak, ezért bekapcsolás után a régi játékosok egyszerre több jelvényt is kaphatnak.

Bekapcsolás előtt az adatkezelési tájékoztatóba be kell kerülnie, hogy a megszerzett jelvényeket mások is látják a profilon.

A megszerzett jelvényekből a szinttől függően egy-három kitűzhető az avatarra, lásd `xp_and_tasks.md`.

## A készlet: `badges`
Az app a `code` alapján adja a nevet, a leírást és a képet, ezért új jelvényhez appkiadás kell; a régebbi app az ismeretlent nem mutatja. A `threshold`, az `xp` és az `is_enabled` kiadás nélkül módosítható, és a változás az `app_settings_log` táblába kerül. A leírás szövegében a 3-as odds és a négy gól rögzített: a `min_odds` és a `min_goals` módosításakor a szöveget is át kell írni.

| `metric` | Mit számol | Jelvények |
| --- | --- | --- |
| `hits` | eltalált meccsek, a feladatokéval azonos szabályokkal; `min_odds`, `min_goals`, `is_comeback` szűkíti | `first_hit`, `hits_25`, `hits_100`, `long_odds`, `goal_feast`, `comeback` |
| `tasks` | teljesített feladatok | `tasks_10`, `tasks_50` |
| `question_streak` | a valaha elért leghosszabb sorozat a napi kérdésben | `streak_3`, `streak_7`, `streak_15` |
| `challenge_wins` | megnyert kihívások | `challenge_wins_5` |

A `requires_setting` egy kapcsoló kulcsa: amíg az ki van kapcsolva, a jelvény nem szerezhető meg, és csak annál látszik, akinek már megvan.

**Tétért vagy a szelvények számáért nem járhat jelvény**, mert túlzott játékra ösztönözne.

## Odaítélés: `award_badges()`
Ötpercenként fut, egy perccel a feladatok után, azokra, akiknél az elmúlt napokban történt valami. A saját profil megnyitása is meghívja. Megszerzéskor XP (`xp_ledger`, `source = badge`) és egy `badge_earned` esemény készül.

## Olvasás: `get_badges(p_user_id)`
Saját magának mindet adja, a hiányzóknál a haladással. Másnál csak a megszerzetteket, és `null`, ha az illető elrejtette a statisztikáit, vagy a jelvények ki vannak kapcsolva.

## Ellenőrzés
`supabase/sql_checks/badges_checks.sql`, `app/test/widget/badges_test.dart`
