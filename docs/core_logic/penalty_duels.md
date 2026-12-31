# Tizenegyespárbaj

Gyors játék barát vagy a gép ellen, kb. egy perc. Öt lövés, öt vetődés felváltva: balra, középre vagy jobbra. Gól, ha a kapus máshová vetődik. A játékról és a jutalmáról Ákos döntött (2026-12-30). Tét, nevezési díj és nyeremény nincs, és ne is legyen (Stripe).

## Beállítások
| `app_settings` kulcs | Alapérték | Mit állít |
| --- | --- | --- |
| `penalty_duels_enabled` | 0 | 0 = ki, 1 = be, 2 = csak a tesztelőknek |
| `penalty_machine_per_day` | 3 | naponta ennyi párbaj a gép ellen; barát ellen korlátlan |
| `member_penalty_machine_per_day` | 10 | ugyanez klubtagnak |
| `penalty_first_win_xp` | 5 | a nap első győzelme, bárki ellen; közös a többi gyors játékkal (`docs/core_logic/more_less.md`, `docs/core_logic/card_battle.md`) |
| `penalty_answer_hours` | 24 | az előre leadott lövésekre ennyi idő van válaszolni |
| `penalty_invite_seconds` | 120 | élő meghívás ennyi ideig él |
| `penalty_turn_seconds` | 10 | élőben ennyi idő van választani |
| `penalty_refusals_per_friend` | 3 | ennyi elutasítás után aznap nem hívható |
| `shop_penalties_per_week`, `shop_penalty_points` | 3, 1 | TippDuck, `docs/core_logic/shop.md` |

**Bekapcsolás előtt** ki kell adni az adatkezelési tájékoztató új szövegét is, amely szerint a barátok látják, ki van éppen itt (`player_presence`). A szöveget Ákos 2026-12-31-én jóváhagyta.

## Három mód
- **Gép ellen (`machine`):** nincs időkorlát. A gép lövését a szerver a kör elején eldönti, vetődésnél csak a súgást és a korábbi lövéseket ismeri.
- **Élőben (`live`):** csak olyan baráttal, aki itt van. A hívó várakozik, a másiknak felugró jelzés szól. Körönként 3 másodperc szünet és 10 másodperc választás; aki nem választ, az középre megy. Ha egy percig egyik sem választ, a párbaj félbeszakad.
- **Előre leadva (`sent`):** a barát nincs itt. A hívó öt lövést és öt vetődést ad le, a barát 24 órán belül végigjátssza. A hívó a végéig semmit nem lát, utána visszanézheti.

Döntetlennél gép ellen és élőben hirtelen halál jön, legfeljebb a 30. körig; előre leadottnál marad a döntetlen.

**Súgás:** lövés előtt a lövő mondhat egy irányt a kapusnak, igazat vagy hamisat. Nem kötelező, és előre leadottnál nincs.

## Hogyan működik
Migráció: `20261231000000_penalty_duels.sql`. Táblák: `penalty_duels`, `penalty_kicks`, `player_presence`; közvetlenül nem olvashatók.

- Mindent a szerver dönt el. Az ellenfél választását az app csak a kör lezárása után kapja meg, így nem lehet előre megnézni.
- `get_penalty_opponents()`, `start_penalty_duel()`, `answer_penalty_duel()`, `hint_penalty()`, `choose_penalty()`, `get_penalty_duel()`, `get_penalty_duels()`. Az ismételt hívás nem változtat semmin. Elutasítás okai: `not_found`, `too_many_games`, `not_friends`, `already_open`, `declined_today`, `not_here`, `closed`.
- Élőben az app másodpercenként kérdez (`get_penalty_duel()`), és az idő múlását is ez a hívás dönti el. A magukra hagyott párbajokat a `close-penalty-duels` feladat zárja le percenként.
- **Itt van:** a nyitott app fél percenként jelez (`report_presence()`, `presenceProvider`), ha bármelyik gyors játék be van kapcsolva. Csak a barát látja, csak igen vagy nem formában; a sor perceken belül törlődik.
- Események: `user_events`, `penalty` típus, `invited`, `invited_live`, `won`, `lost`, `draw`, `expired` kóddal. Zárt oldalnál push is megy.

## Az appban
`app/lib/src/features/penalty/`. Útvonalak: `/penalty` (ellenfél választása), `/penalty/send/:friendId`, `/penalty/:duelId`. A `PenaltyDuelScreen` az új rúgásokat egyenként játssza le, és csak utána kérdezi a következőt. A rúgás mozgása a `PenaltyScene` része: a kapus vetődéskor teljesen elhagyja a kapu közepét, különben egy középre lőtt gól átmenne rajta (Ákos észrevétele, 2026-12-31).

## Ellenőrzés
`supabase/sql_checks/penalty_duels_checks.sql`, `app/test/widget/penalty_test.dart`, `app/test/widget/notices_test.dart`, `supabase/functions/send-push/send_test.ts`
