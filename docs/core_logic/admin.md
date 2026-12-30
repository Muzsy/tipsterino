# Kezelőfelület

Az `/admin` oldalon, a Beállításokból nyílik, és csak a kezelőknek látszik. Hat fül: Jelentések, Felhasználók, Intézkedések, és csak az adminnak Beállítások, Bajnokságok és Kimutatás.

## Szerepek
| | Moderátor | Admin |
| --- | --- | --- |
| Jelentések elbírálása | igen, a róla szólót nem látja | igen |
| Figyelmeztetés, üzenet törlése, név cseréje | igen | igen |
| Felfüggesztés | legfeljebb 30 nap | határozatlan ideig is |
| Ki jelentett, e-mail-cím, egyenleg, utolsó belépés | nem | igen |
| TippCoin és TippDuck helyesbítése (jóváírás, levonás), fiók törlése, moderátor kijelölése, beállítások | nem | igen |

Admin ellen senki, moderátor ellen csak admin intézkedhet. Saját maga ellen senki.

**Az első admint a szerveren kell felvenni**, az app erre szándékosan nem képes:

```sql
insert into public.staff (user_id, role)
select id, 'admin' from public.profiles where nickname = '...'
on conflict (user_id) do update set role = 'admin';
```

Moderátort az admin jelöl ki a felhasználó oldalán.

## Új funkció csak a tesztelőknek
Az éles oldalon is kipróbálható egy új funkció úgy, hogy a játékosok nem látják:
1. A Felhasználók fülön a játékos oldalán: „Tesztelővé teszem”. A kezelők külön kijelölés nélkül is tesztelők.
2. A Beállítások fülön a kapcsoló állása: „Csak tesztelőknek”.
3. Ha rendben van, a kapcsoló „Be” állásba kerül. A tesztelő újratöltés után látja a változást.

Ezt az állást a `daily_question_enabled`, `badges_enabled`, `machine_enabled`, `match_data_enabled`, `club_crests_enabled`, `shop_enabled` és `ticket_rescue_enabled` is ismeri. Szándékosan nincs a `teams_enabled`, a `feed_enabled` és a `push_enabled` kapcsolónál, mert azok más játékosokat is érintenek (meghívó, a barátok tippjei, értesítés). Ezeket a próbaoldalon kell kipróbálni.

Tesztelői állásban is igaz:
- A tesztelő jelvénye és XP-je megmarad, és mások is látják, például a ranglistán.
- A mindenkinek közös feladatok között nincs olyan, amelyhez a funkció kell.

## Bajnokságok
Bajnokságonként három állás (`staff_list_leagues()`, `staff_set_league_state()`): bekapcsolva, tartalék (csak a kevés meccses napokat tölti fel, a küszöb a `fill_days_below` beállítás) és kikapcsolva. Bekapcsolás után legfeljebb fél óra múlva jelennek meg a meccsek. Ha a listában az oddsos meccsek száma tartósan 0, a forrás még nem ad oddsot: ilyenkor érdemes visszakapcsolni. A változás a Beállítások fül naplójában látszik.

## Kimutatás
Hányan jöttek vissza a regisztráció után másnap, a 7–13. és a 28–34. napon, és az elmúlt 7 napban hányan játszottak az egyes játékokkal (`staff_visit_stats()`).

- Kapcsoló: `visit_stats_enabled`, alapból 0. Bekapcsolni ott szabad, ahol az adatkezelési tájékoztató új szövege már kint van (Ákos 2026-12-28-án jóváhagyta). A játékok száma kikapcsolva is látszik, a visszatérés nem.
- Csak annyit tárolunk, hogy a játékos melyik napon nyitotta meg az oldalt (`visit_days`), 100 napig. Az admin játékosonként nem látja.
- Aki a gyűjtés kezdete előtt regisztrált, a visszatérésbe nem számít bele. A törölt fiókok kimaradnak, ezért a valódi arány kicsit rosszabb lehet.

## Értesítés új regisztrációról
Minden admin jelzést kap, amikor egy új játékos megerősíti az e-mail-címét. A megerősítetlen regisztrációról nem szólunk, mert azzal még nem lehet belépni.

- Az Értesítések oldalon regisztrációnként egy sor jelenik meg, koppintásra a játékos kezelői oldala nyílik meg. Nyitott oldalnál felugró jelzés is van.
- Bezárt oldalnál is szól, ha az admin a Beállításokban bekapcsolta (`docs/core_logic/push.md`). Ha sokan jönnek, óránként legfeljebb egy ilyen megy, amíg az admin meg nem nézi a korábbiakat.
- Moderátor nem kap jelzést. A sor a játékos nevét tartalmazza, az e-mail-címét nem, és a fiók törlésével eltűnik.
- Kapcsoló: `new_player_notice_enabled`, alapból 1.

## Szabályok
- A jogosultságot minden `staff_…` függvény elején a `require_staff()` ellenőrzi. A `staff` és a `staff_decisions` táblát a kliens nem éri el. Új kezelői függvénynél is ez legyen az első sor.
- Ugyanarról az üzenetről, profilról vagy csapatnévről szóló jelentések egy kártyán vannak, és együtt zárulnak le.
- Egy döntés több intézkedést is tartalmazhat. Vagy mind megtörténik, vagy egyik sem. A TippCoin és a TippDuck helyesbítése (`adjust_balance`, `adjust_points`) nem lehet egy döntésben, mert közös az összeg mezőjük.
- A TippDuck helyesbítéséről a játékos az appban nem kap jelzést, a TippCoinéról igen. Ki, mikor, mennyit és miért adott, az Intézkedések között marad meg.
- Az ÁSZF e-mailes értesítést ígér minden döntésről. Az app nem küld levelet: az admin az Intézkedések fülön kész szöveggel nyitja meg a levelezőjét, majd elküldöttnek jelöli. A moderátor döntése is itt várja az admint.
- Fióktörlés előtt kell levelet írni, mert a törléssel a cím és a döntések is eltűnnek.
- A felfüggesztés az `auth.users.banned_until` mező: a belépést és a token megújítását a Supabase utasítja el. A már kiadott token legfeljebb egy óráig él; addig triggerek tiltják az üzenetet, a csapatchatet, a barátkérést és a csapatnevet.
- A változatlan beállítást a szerver nem írja újra. A `feed_enabled` módosításának ideje számít (`docs/core_logic/match_feed.md`).
- A beállítások leírása az adatbázisból jön, ezért csak magyarul van meg, viszont új beállításhoz nem kell új app.

## Ellenőrzés
`supabase/sql_checks/staff_checks.sql`, `supabase/sql_checks/new_player_notice_checks.sql`, `supabase/sql_checks/tester_mode_checks.sql`, `app/test/widget/admin_test.dart`, `app/test/integration/admin_integration_test.dart`
