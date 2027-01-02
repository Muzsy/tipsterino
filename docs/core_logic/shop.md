# Bolt és TippDuck

A **TippDuck** a harmadik jutalom a TippCoin (tét) és az XP (szint) mellett: végigjátszott, tét nélküli közös játékért jár, és a boltban költhető el. A bolt dolgai mások előtt látszanak, de játékbeli előnyt nem adnak. Az egyetlen kivétel a VAR, amely TippCoint ad vissza; a ranglistát az sem érinti.

Nem változtatható szabályok: TippDuck és bolti tétel **pénzért és TippCoinért nem kapható**, nem küldhető, nem váltható be, nem jár le, és nincs véletlenszerű tartalom. Ezekre épül a fizetési szolgáltató hozzájárulása is.

## Be- és kikapcsolás
| `app_settings` kulcs | Alapérték | Mit állít |
| --- | --- | --- |
| `shop_enabled` | 0 | 0 = ki, 1 = be, 2 = csak a tesztelőknek |
| `shop_game_points` | 1 | TippDuck egy végigjátszott játékért |
| `shop_win_points` | 1 | ezen felül a győzelemért |
| `shop_challenges_per_week` | 3 | hetente ennyi kihívásért jár |
| `shop_same_friend_per_week` | 2 | ebből ennyi lehet ugyanazzal a baráttal |
| `shop_machine_per_week` | 3 | hetente ennyi gép elleni játékért jár |
| `shop_penalties_per_week`, `shop_penalty_points` | 3, 1 | hetente összesen ennyi végigjátszott gyors játékért (tizenegyespárbaj, Több vagy kevesebb?, Focikártya-csata, Focikvíz) ennyi jár, győzelemért sem több |
| `ticket_rescue_enabled` | 0 | VAR: 0 = ki, 1 = be, 2 = csak a tesztelőknek. A `shop_enabled` is kell hozzá |
| `ticket_rescue_price` | 30 | a VAR ára TippDuckban |
| `ticket_rescue_max_payout` | 300 | legfeljebb ennyi TippCoin jár vissza |
| `ticket_rescues_per_month` | 1 | havonta ennyiszer kérhető |
| `ticket_rescue_min_tips` | 3 | legalább ennyi tippes szelvényre |
| `ticket_rescue_days` | 7 | a szelvény utolsó meccsének kezdése után ennyi napig kérhető |

Az árak a `shop_items` táblában vannak, az `is_enabled` veszi ki a tételt a boltból. Akinek már megvan, annál marad. Minden változás az `app_settings_log` táblába kerül.

**A pontok neve** TippDuck, a jele egy sálas gumikacsa (2026-12-30 előtt „pacsi”). Az appban a név egyetlen szövegben van, az ARB-fájlok `shop_points` kulcsában; a többi szöveg ezt illeszti be, ezért új szövegbe se írd be a nevet. A jele a `DuckIcon`. A név a `site/pages` jogi szövegeiben és az `app_settings` leírásaiban szerepel.

**Bekapcsolás előtt** az ÁSZF és az adatkezelési tájékoztató új szövegét ki kell adni.

## Mikor jár TippDuck
- Lezárt kihívásért, a csapat heti meccséért (annak, aki tippelt) és a gép elleni játékért. Szelvényért, feladatért, belépésért, meghívásért nem.
- Ha minden meccs érvénytelen lett, nem jár.
- A heti határ magyar hétfőtől számít, a játék **vége** szerint. A határok miatt egy második fiók vagy egy megbeszélt eredmény nem ér többet, mint a sok játék.
- Az `award_shop_points()` ötpercenként adja, a játékok lezárása után, attól függetlenül: hibája a lezárást nem állítja meg, és a következő futás pótolja. Két napnál régebbi játékért nem jár, így bekapcsoláskor sincs visszamenőleges jóváírás.
- A `get_shop()` és a `get_shop_reward()` előbb a hívóét írja jóvá, ezért az azonnal látszik.

## Könyvelés
A `shop_ledger` minden mozgást egy végleges sorban tárol. Az egyenleg a legújabb sor `balance_after` értéke. Csak a `post_shop_points()` ír bele, játékosonként egyszerre egyet, és ugyanazzal a hivatkozással kétszer nem. Kézi jóváírás vagy levonás a kezelőfelületen, a felhasználó oldalán („TippDuck helyesbítése”, `docs/core_logic/admin.md`), vagy SQL-ből: `select public.admin_adjust_shop_points('<user_id>', 5);`

## Kínálat
| Fajta | Mit csinál |
| --- | --- |
| `emoji` | 6 saját rajzú emoji egy csomagban (`joy`, `mad`, `match`, `duck`). Egy lezárt kihívás után egyet lehet küldeni az ellenfélnek, a baráti és a csapatchatben akárhányat. Kettő (`free_1`, `free_2`) mindenkié. A chatben az emoji a `:joy_1:` szöveg; amelyik csomag nincs meg, azt a szerver nem engedi elküldeni |
| `challenge_card` | a kihívó kártyája a kihívás fejlécében |
| `celebration` | a győztes gólöröme a lezárt kihívás fejlécében. Az újabbak önálló jelenetek (`CelebrationScene`), ezek az eredmény fölött látszanak. Egyszer lejátszódik; kikapcsolt animációknál csak a vége látszik |
| `team_crest` | a csapat címere a heti meccsen. Bármelyik tag megveheti, az egész csapaté lesz (`team_items`), és akkor is marad, ha a vevő kilép. A kapitány választja ki, melyik van kint; az első vétel és a kapitány vétele rögtön kikerül. Csapat nélkül nem látszik a boltban |
| `shirt` | kész mez a játékos avatarja mellett (`docs/core_logic/shirts.md`), nem átszínezhető. A száma a saját mezé, annak híján a rajzhoz tartozó. A saját terv megmarad, és a bolti mez levétele után újra látszik; új terv mentése a bolti mezt leveszi. Csak akkor kapható, ha az `own_shirt_enabled` is be van kapcsolva, és csak annak látszik, akinél a bolt is |
| `hat` | sapka az avatarra. Bármelyikre jó, a monogramra is, és mindenhol látszik, ahol az avatar (`ProfileAvatar`). Csak annak látszik, akinél a bolt is. Az Öltözőben cserélhető |

Vétel után a kártya, a mez, a sapka és a gólöröm rögtön használatba kerül. A kártyát és a gólörömöt mindkét fél látja, és a most viselt számít, nem a kihívás idején viselt.

**Látványterv:** a boltban minden tétel képe a `ShopPreview`, ugyanazokkal a rajzokkal, amelyeket a játékosok a kihívásban vagy a csapatmeccsen látnak. A kártyák és a címerek színei minden kinézetben ugyanazok (`shop_colors.dart`), a rajzok a `shop_art.dart`, a gólörömök a `celebration_painter.dart` fájlban vannak. A gólöröm a boltban kártya nélkül, a saját színein látszik. Az állatos címerek a Noto Emoji rajzai (`app/assets/crests`, Apache 2.0), az emojik saját rajzok.

**Képek:** a sapkák, az újabb kártyák és a jelenetek rajzai a `scripts/shop_art` mappában vannak. Átrajzolás után futtasd: `node scripts/shop_art.mjs` (Playwright kell hozzá), ez készíti az `app/assets/shop` képeit. A sapka rajzán a karima közepe az (50, 16) pont, a karima 72 széles, a képkivágás `-24 -62 148 172`.

**Hol ül a sapka:** minden avatarnál a saját fején. A helyét és a szélességét a `hatSeatOf` adja meg (`friends/domain/avatar_head.dart`), a rajzokról mérve; ahol nincs fej (monogram, Letisztult), ott a kör tetején ül. Amelyik avatarnak van saját sisakja, sapkája vagy magas haja, annak sapkával a `_bare` végű rajza látszik, ezeket a `node scripts/bare_avatars.mjs` készíti. Átrajzolt vagy új avatarnál mindkettőt frissíteni kell.

**Kis avatar:** 28-as sugárig az avatar összehúzódik, hogy a sapka a helyén belül maradjon; nagyobbnál a sapka kilóg fölé, ezért ott helyet kell hagyni. Sapkával a keret csillagai alulra kerülnek.

**Új tétel:** egy sor a `shop_items` táblába migrációval, és az appban a `ShopProduct` neve, felirata és rajza (`StyledHeroBox`, `TeamCrest`), illetve a `ShopEmoji` rajzai (`app/assets/emoji/<kód>.svg`). Amit az app nem ismer, kihagyja.

## Időszakos kollekciók
A `shop_seasons` tábla sorai: `code`, az első alkalom első és utolsó napja (`starts_on`, `ends_on`, magyar idő szerint, az utolsó nap is benne van), `is_enabled`. A kollekció minden évben ugyanazokon a napokon magától visszajön. Egyszerre egy fut; ha kettő fedné egymást, a később kezdődő látszik.

A kollekció tételeinél a `shop_items.season` a kollekció kódja. Ezek csak az időszakban látszanak és vehetők meg. Ami valakinek megvan, az örökre az övé: az időszakon kívül is ott marad a polcán (`is_sold` hamis) és használható. A visszatérést az app kiírja, visszaszámláló nincs.

| Kollekció | Mikor | Tételek |
| --- | --- | --- |
| `snow` Havas meccs | jan. 8. – jan. 31. | kötött mez, bojtos sapka, kártya, hógolyózápor |
| `carnival` Karnevál | febr. 1. – febr. 28. | harlekin mez, bolondsapka, kártya, piñata |
| `finals` A döntők hónapja | máj. 10. – jún. 6. | arany mez, babérkoszorú, kártya, kupaemelés |
| `halloween` Halloween | okt. 4. – nov. 1. | csontvázas mez, boszorkánykalap, kártya, tökfej |

Tervezett, még nincs megrajzolva: Tavasz (márc. 8. – ápr. 4.), Strandfoci (jún. 21. – júl. 25.), Rajtol az idény (aug. 2. – aug. 29.), Karácsony (dec. 1. – jan. 6.). A témák nem kötődnek egy országhoz vagy valláshoz, és nincs bennük valódi klub vagy torna neve, jelképe.

**Új kollekció:** egy sor a `shop_seasons` és négy a `shop_items` táblába, az appban a `ShopSeason`. Amelyiket a szerver küldi, de az app nem ismeri, annak a kártyája nem jelenik meg.

A `shop_items.new_until` napjáig a tétel az „Új a boltban” részben is szerepel, fajtánként egy.

## VAR: vesztes szelvény mentése
Ha egy szelvény **egyetlen tippen** bukott el, a szelvény oldalán TippDuckért VAR kérhető. A rossz tipp úgy számít, mint az érvénytelen: a tét szorozva a nyertes tippek oddsaival jár vissza, legalább a tét, legfeljebb `ticket_rescue_max_payout`.

- A szelvény **vesztes marad**: a ranglista, a statisztika, a feladatok és az érmek nem változnak. Csak egy `rescue` típusú sor kerül a `coins_ledger` és a `shop_ledger` táblába, és egy sor a `ticket_rescues` táblába.
- Amíg van eldöntetlen tipp, az állapot `waiting`, mert még nem tudni, hogy egy tippen múlik-e.
- A havi határ magyar naptári hónapra szól.

## Függvények
- `get_ticket_rescue(p_ticket_id)`: `status` (`waiting`, `available`, `month_used`, `used`), `payout`, `price`, `balance`, `ends_at`, `next_at`; `null`, ha a szelvény nem menthető.
- `rescue_ticket(p_ticket_id, p_price)`: `rescued` és `payout`, vagy elutasítás `not_available`, `price_changed`, `not_enough` okkal. Ismételhető.
- `get_shop()`: `balance`, `game_points`, `win_points`, `week`, `season` (a futó kollekció és az utolsó napja), `next_season` (a következő és az első napja), `items`; kikapcsolva `null`.
- `get_hats(p_user_ids)`: a játékosok sapkái; `get_my_hats()`: a sajátok (`owned`) és a viselt (`worn`).
- `buy_shop_item(p_code, p_price)`: `bought`, vagy elutasítás `not_found`, `price_changed`, `not_enough` okkal. A `p_price` a látott ár. Ami már megvan, az ingyen „megvehető”, ezért a kérés ismételhető.
- `use_shop_item(p_kind, p_code)`: használatba veszi, `null` kóddal leveszi.
- `get_shop_reward(p_type, p_game_id)`: a játékért kapott TippDuck. `challenge`, `machine`, `penalty`, `more_less`, `card_battle`, `football_quiz` vagy `team_match`; az utóbbinál a forduló azonosítója kell.
- `send_challenge_phrase(p_challenge_id, p_phrase)`: emojit küld (a név régi). `sent`, vagy elutasítás `not_found`, `not_owned`, `already_sent` okkal.
- `get_challenge()`: a `style` mezőben `card`, `celebration`, `my_phrase`, `their_phrase` (a két emoji kódja); `null`, ha a hívónál nincs bolt.

## Az appban
A bolt a Profilból és a játékok végén a „+2 TippDuck” jelzésből nyílik (`/shop`), a kezdőlapon nincs. A gólörömök a polcon folyamatosan mennek, amíg a képernyőn vannak (`InView`). Hat polcfüle van: Most (a futó vagy a következő kollekció, az újdongságok és a VAR), Mezek, Sapkák, Kihívás, Emojik, Csapat. Egy polcon elöl van, ami csak most kapható, aztán az új, a végén a korábbi kollekciókból megvett. A fejléc kacsáján a kollekció sapkája van.

**Beváltás:** sikeres vétel és VAR után három kacsa a képernyőnek csapódik, szétlapul, lecsúszik, és szállnak a tollak (`showDuckSplash`), utána jelenik meg a megvett dolog. 2,75 másodperc, egy koppintás átugorja, csökkentett mozgásnál elmarad. A kacsát minden kinézet maga rajzolja: `duck`, `duck_small`, `duck_front` és `duck_flat` a kinézet `play` mappájában, a tollak színe a `LookStyle.duck` és `duckLine`.

## Ellenőrzés
`supabase/sql_checks/shop_checks.sql`, `supabase/sql_checks/shop_seasons_checks.sql`, `supabase/sql_checks/ticket_rescue_checks.sql`, `supabase/sql_checks/team_crests_checks.sql`, `app/test/widget/shop_test.dart`
