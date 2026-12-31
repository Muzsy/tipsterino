# Focikártya-csata

Gyors játék a gép vagy egy barát ellen, kb. három perc. Öt-öt csapatkártya, és körönként egy téma: lőtt gólok, forma vagy helyezés. A szabályokat és a kinézetet Ákos hagyta jóvá (2026-12-31). Tét, nevezési díj és nyeremény nincs, és ne is legyen (Stripe).

## Beállítások
| `app_settings` kulcs | Alapérték | Mit állít |
| --- | --- | --- |
| `card_battle_enabled` | 0 | 0 = ki, 1 = be, 2 = csak a tesztelőknek |
| `card_battle_machine_per_day` | 3 | naponta ennyi játék a gép ellen; barátok ellen korlátlan |
| `member_card_battle_machine_per_day` | 10 | ugyanez klubtagnak |
| `card_battle_answer_hours` | 24 | ennyi ideje van egy lépésre annak, aki nincs itt |
| `card_battle_invite_seconds` | 120 | legfeljebb ennyit várunk az itt lévő barátra |
| `card_battle_turn_seconds` | 15 | élőben ennyi idő van egy lépésre |

A `match_data_enabled` is kell hozzá, mert a számok a tabellából jönnek (`docs/core_logic/match_data.md`). A `more_less_min_matches` itt is érvényes: ennyi meccs alatt az előző szezon számaival megy.

**Bekapcsolás előtt** ki kell adni az adatkezelési tájékoztató új szövegét is, amely szerint a lapokat és a témákat tároljuk, és az ellenfél a letett lapokat látja. A szöveget Ákos 2026-12-31-én jóváhagyta.

## Szabályok
- **Osztás:** tíz csapat egyetlen bajnokságból. A tabellán szomszédos párokból mindenki egyet-egyet kap, így a két kéz nagyjából egyforma erős. Mindenki csak a saját lapjait látja.
- **Egy kör:** az egyik letesz egy lapot, és témát mond. A másik a témát látja, a lapot nem, és egy lappal válaszol. Az erősebb lap egy pontot ér. Felváltva mondanak témát, és egy témát mindenki csak egyszer mondhat.
- **Három pontig megy.** Egyforma számnál senki nem kap pontot, a következő kör eggyel többet ér.
- **Az ötödik kör** témája már az osztásnál látszik. Ott már csak egy-egy lap van; egyforma számnál a jobb helyezés dönt, így mindig van győztes.
- **Forma:** az utolsó öt bajnoki meccs pontjai. Szezon elején az előző szezon számai mennek, a forma helyett a győzelmek száma.
- **A gép** nem látja a játékos lapjait, és néha figyelmetlen.
- **Visszavágó:** a másik kezd.
- **Jutalom:** közös a többi gyors játékkal. A nap első győzelme `penalty_first_win_xp` XP, és hetente összesen `shop_penalties_per_week` gyors játékért jár TippDuck.

## Hogyan működik
Migráció: `20261231030000_card_battle.sql`. Táblák: `card_battles`, `card_battle_cards`, `card_battle_rounds`; közvetlenül nem olvashatók.

- `get_card_battle_options()`, `start_card_battle()`, `answer_card_battle()`, `play_battle_card()`, `get_card_battle()`, `get_card_battles()`. Az ismételt hívás nem változtat semmin. Elutasítás okai: `not_found`, `no_data`, `too_many_games`, `not_friends`, `already_open`, `declined_today`, `closed`.
- Az ellenfél lapja csak a kör végén jut el az appba.
- **Ha mindketten itt vannak,** élőben megy. Aki nem lép időben, helyette a szerver tesz le egy lapot.
- **Ha a másik nincs itt,** felváltva lépnek, és egy látogatásra válasz és új téma is jut. Az ellenfél a kihívó első lapja után kap értesítést. Aki nem lép időben, veszít; ha a meghívott el sem fogadta, eredmény nélkül zárul.
- Ha élőben mindketten elmennek, a játék felváltva folytatódik. A magukra hagyott játékokat a `close-card-battles` feladat zárja le percenként.
- Az idő hátralévő ezredmásodpercként jön (`ms_left`), mert egy telefon órája tévedhet.
- Események: `user_events`, `card_battle` típus. Zárt oldalnál push is megy.

## Az appban
`app/lib/src/features/card_battle/`. Útvonalak: `/card-battle` (bajnokság és ellenfél), `/card-battle/:battleId` (meghívás, játék, eredmény).

- A `CardBattleGameScreen` minden kör végét megmutatja, és csak utána lép tovább. Aki később jön vissza, előbb azt látja, mit válaszolt a másik.
- **Név a kártyán** (Ákos kérése): minden lapon a teljes csapatnév áll, rövidítés nincs. A hosszú név két sorba törik (`CardName`); ami így sem fér ki, annak a szokásos rövid alakja kell a `cardName()` függvénybe (Gladbach).
- **Telefonon görgetés nélkül** elér minden gomb: a `MoreLessLayout` az asztalnak a maradék helyet adja. A kézben lévő lapok a képernyő magasságához nőnek, hogy a csapatjel jól látsszon (Ákos kérése).
- **Egy koppintás a válasz** (Ákos kérése): ha a másik már mondott témát, a lapra koppintva azonnal leteszi, és a kör magától megy tovább. Aki témát mond, előbb lapot választ, aztán témát.
- A kinézetek különbségei (`CardPaper`, `CardBattleScene`): a kártya papírja, a jelkép, a kéz, és ahogyan a vesztes lap leválik, összecsuklik, elpattan, összelapul, villog vagy elhalványul. Kikapcsolt animációnál minden azonnal kész.
- A játékosok és a pálya képei a „Több vagy kevesebb?” képei.

## Ellenőrzés
`supabase/sql_checks/card_battle_checks.sql`, `app/test/widget/card_battle_test.dart`, `app/test/unit/card_battle_test.dart`
