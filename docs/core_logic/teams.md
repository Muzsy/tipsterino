# Baráti csapatok

3–10 fős, meghívásos csapat. Egyszerre mindenki egy csapat tagja lehet.

## Kapcsoló
A csapatok alapból rejtve vannak. Bekapcsolás a kezelőfelületen: `app_settings`, `teams_enabled` = 1. Az app a `get_app_settings()` válaszából tudja, hogy megmutassa-e őket. Kikapcsolva minden csapatfüggvény `teams_disabled` (`55000`) hibát ad, a csapatmeghívó pedig ismeretlen kódként viselkedik; a meglévő adat megmarad. Az ütemezett feladatok sem indítanak fordulót és nem cserélnek kapitányt; csak egy már elindult forduló elszámolása fut végig.

## Függvények
| Függvény | Ki hívhatja | Feladat |
| --- | --- | --- |
| `get_team()` | bejelentkezett | a saját csapat és a tagjai, csapat nélkül `null` |
| `create_team(név)` | bejelentkezett | `created`, vagy `rejected`: `invalid_name`, `in_team`, `rate_limited` |
| `join_team(kód)` | bejelentkezett | `joined`, `member`, `in_team`, `full`, `invalid` vagy `rate_limited` |
| `leave_team()` | tag | kilépés |
| `get_team_invite_code()` | tag | a saját csapatkódja |
| `list_team_invitees(keresés)` | tag | a barátok, kereséssel legfeljebb 20 játékos, akinek a felhasználóneve tartalmazza a szöveget (legalább 2 karakter); `state`: `free`, `invited`, `member`, `unavailable` |
| `invite_to_team(felhasználó)` | tag | `invited`, vagy `rejected`: `no_team`, `member`, `unavailable`, `full`, `rate_limited` |
| `list_team_invitations()` | bejelentkezett | a saját, megválaszolatlan meghívások |
| `answer_team_invitation(meghívás, elfogadja)` | a meghívott | `joined`, `declined`, `in_team`, `full` vagy `invalid` |
| `get_team_match(forduló)` | bejelentkezett | a csapat heti meccse, forduló nélkül a legutóbbi; ha nincs, `null` |
| `list_challengeable_teams()` | tag | a kihívható csapatok, legfeljebb 50: név, címer, létszám, mérleg, `is_challenged` |
| `get_team_challenges()` | bejelentkezett | a következő ellenfél, a kapott kihívások és a csapat beállítása; csapat nélkül `null` |
| `challenge_team(csapat)` | tag | `sent`, `accepted`, ha az a csapat már kihívta őket, vagy `rejected`: `no_team`, `too_small`, `has_opponent`, `unavailable`, `limit` |
| `answer_team_challenge(kihívás, elfogadja)` | tag | `accepted`, `declined`, `too_small` vagy `invalid` |
| `submit_team_tips(forduló, tippek)` | tag | `saved`, vagy `rejected`: `not_found`, `closed`, `next_round` |
| `list_team_matches(darab, előtte)` | bejelentkezett | a csapat lezárt meccsei, a legújabb elöl |
| `get_team_messages(darab, előtte)` | bejelentkezett | a chat, a legújabb elöl, `seq` szerint lapozva |
| `send_team_message(szöveg)` | tag | `sent`, vagy `rejected`: `no_team`, `invalid`, `rate_limited` |
| `unread_team_message_count()`, `mark_team_chat_read(seq)` | bejelentkezett | olvasatlan üzenetek |
| `delete_team_message(üzenet)` | kapitány | `false`, ha nem lehet |
| `rename_team(név)`, `remove_team_member(tagság)`, `hand_over_team(tagság)`, `reset_team_invites()`, `set_team_listed(látszik)` | kapitány | `false`, ha nem lehet |

## Szabályok
- **Név:** 3–30 karakter. Nem egyedi, mert csapatot nem lehet név szerint keresni; a kihívható csapatok listáján a létszám és a mérleg különböztet meg.
- **Tagság:** a `team_members` egy sora egy ott töltött időszak. Kilépéskor megmarad, így a korábbi hetek eredménye nem változik.
- **Meghívás az appban:** bármelyik tag meghívhat bárkit, barátot vagy név szerint keresett játékost, privát profilút is, ahogy a barátkérésnél. Nem barátból naponta `team_stranger_invites_per_day` hívható. A meghívás `team_invitation_days` napig él; véget ér akkor is, ha a meghívó kilép, tiltás kerül a meghívott és egy tag közé, vagy a meghívott csapatba lép.
- **Elutasítás:** `team_invite_again_days` napig a csapat és a meghívó sem hívhatja újra. A csapat ebből semmit nem lát, a játékos továbbra is „meghívva” marad. Azt sem mondjuk meg, ha valaki másik csapat tagja.
- **Meghívólink:** annak való, akinek még nincs fiókja. Minden tagnak saját kódja van, a link oldala ezért tudja, ki hív. Kilépéskor a kód megszűnik. A `reset_team_invites()` minden linket érvénytelenít.
- **Eltávolított tag** csak a kapitány meghívására vagy linkjével térhet vissza.
- **Kapitány:** az alapító. Ha kilép vagy törli a fiókját, az az aktív tag követi, aki az utolsó négy fordulóban a legtöbbször tippelt, egyenlőségnél a legutóbb aktív. Ha `team_idle_days` napja tétlen, naponta egyszer ugyanígy cserélődik, de csak aktív tagra.
- **Tétlenség:** az utolsó szelvény, bónusz, kihívás, csapattipp és csatlakozás számít (`last_active_at()`). A tétlen tag „pihen”, senkit nem dob ki a rendszer.
- **Üres csapat** bezárul, és a neve törlődik.
- **Tiltás:** akit a csapat bármelyik tagja letiltott, vagy aki letiltotta valamelyiküket, annak a link érvénytelen. Csapaton belüli tiltásnál a másik név és azonosító nélkül látszik. A műveletek ezért a tagság azonosítóját kérik.
- **Regisztráció** csapatkóddal: a megerősítés után a felhasználó a csapatba kerül, barátkérés nem készül, és az app a csapat oldalán folytatódik. Ha közben a csapat megtelt, a meghívó oldala nyílik meg.
- **Értesítés** (`team`): `captain`, ha valaki kapitány lett, `removed`, ha eltávolították.

## Heti csapatmeccs
- **Indulás:** kedd 10 órától, amint van öt meccs péntek és vasárnap között (`team_round_matches`). Péntektől három is elég (`team_round_min_matches`), mert a meccsforrás csak a közeli napokat ismerheti. Bajnokságonként a legnyitottabb meccs kerül be először. Az oddsok az induláskor rögzülnek.
- **Tippelés:** mindenki minden meccsre, tét nélkül, az első meccs zárásáig módosítható. Hogy ki tippelt, a csapat látja; hogy mit, csak a kezdés után. Az ellenfélnek csak a pontja látszik.
- **Pont:** egy találat az oddsát éri. A csapat eredménye a tippelők átlaga, de legalább hárommal osztva (`team_min_tippers`), így egy-két ember nem nyerhet a többiek helyett. Aki nem tippel, nem ront az átlagon.
- **Párosítás:** előbb az egymás kihívását elfogadó csapatok, utána a legalább háromfős, nem pihenő csapatok közül az, amelyikkel a legrégebben játszott, azon belül a hasonló létszámú.
- **Pár nélkül** (`field`) az ellenfél a többi csapat összes tippelőjének átlaga. Ha ők háromnál kevesebben vannak, a mindig esélyesre tippelő sor (`favourites`).
- **Később alapított vagy visszatérő csapat** pár nélkül játszik, ha a tippelés még nyitva van.
- **Csapatváltás:** aki az indulás óta más csapatban is volt, a következő fordulótól tippelhet. A leadott tipp a régi csapaté marad.
- **Lezárás:** ha minden meccs eldőlt, a halasztás szabálya a szelvényével azonos. Törölt meccs senkinek nem ad pontot. Ha egyik oldalon sem tippelt senki, a meccs törlődik.
- **Meccskérdések:** a tippek mellett pontot adhatnak, lásd `docs/core_logic/match_questions.md`.
- **Jutalom:** a győztes csapat tippelői XP-t kapnak (`team_win_xp`). TippCoin nem mozog.

## Csapatok kihívása
Kapcsoló: `team_challenges_enabled`, alapból 0. Bekapcsolni ott szabad, ahol az ÁSZF és a tájékoztató új szövege már kint van. Tesztelői állása nincs, mert más csapatokat is érint.
- **Mire szól:** a következő fordulóra, így heti egy csapatmeccs marad. A `team_challenges` tábla mindig csak a következő fordulóról szól, az indulás kiüríti.
- **A listán** a legalább háromfős, aktív csapatok vannak, amelyeknek még nincs ellenfele, és amelyeket a kapitányuk nem vett le (`teams.is_listed`). Elöl a már kihívottak, utána a hasonló létszámúak.
- **Kihívni és válaszolni** bármelyik tag tud (Ákos döntése, 2026-12-29). Egy csapatnak `team_open_challenges` válaszra váró kihívása lehet. Az első elfogadás dönt, a két csapat többi nyitott kihívása törlődik. Az elfogadás nem vonható vissza.
- **Elutasítás:** a kihívó nem kap róla hírt, a csapat csak eltűnik a listájáról, és a fordulóig nem hívható ki újra.
- **Mit lát egy idegen:** név, címer, létszám, mérleg. A tagokat és azt, hogy ki küldte a kihívást, nem.
- **Ha indulásra** valamelyik csapat három fő alá csökken vagy megszűnik, a másikat a rendszer párosítja.
- **Hírek:** a kapott és az elfogadott kihívásról minden tag értesítést kap a harang alatt (`challenged`, `challenge_agreed`), és a chatbe is bejegyzés kerül. Bezárt oldalnál nem megy értesítés.

## Csapatchat
- **Ki látja:** a mostani tagok, a csatlakozásuk óta írt üzeneteket. A letiltott pár egyik tagja sem látja a másik üzeneteit.
- **Élő frissítés:** a `team_messages` táblából a kliens csak az azonosítót és a csapatot olvashatja. A realtime ezért csak azt jelzi, hogy változott valami; a tartalom mindig a `get_team_messages()` válasza. Belépéskor, kilépéskor és a csapatmeccs változásakor is kerül bejegyzés a chatbe, ezért a jelzésre a csapat és a heti meccs is újra betöltődik.
- **Események** ugyanitt: `joined`, `left`, `round` (indul a forduló), `match` (vége egy meccsnek, és ki találta el), `result` (a csapatmeccs vége), `challenge_…` (a csapatkihívás lépései). Olvasatlannak nem számítanak.
- **Olvasottság:** a saját üzenet sarkában egy pipa az elküldött, kettő az olvasott, mellette az, hányan olvasták (`read_by`). Csak szám, név nélkül. Az számít, aki az üzenet írásakor már tag volt; a letiltott pár egymásét nem látja. A chat csak akkor számít olvasottnak, ha látszik is: takart oldalon vagy rejtett lapon nem (`ReadsMessages`). A baráti chatben ugyanez a `messages.read_at` alapján működik, szám nélkül.
- **Korlát:** legfeljebb 2000 karakter, percenként 20 üzenet.
- **Törlés:** csak a kapitány törölhet, a helye megmarad. A jelentés a szöveg másolatát őrzi.
- **Megőrzés:** a fiókkal együtt a saját üzenetek, a csapat bezárásával az egész chat törlődik.

## Képernyők
Kikapcsolt állapotban egyik sem látszik (`teamsEnabledProvider`), és közvetlen címről sem nyílik meg (`TeamsGate`).
- **Főoldal** (`TeamBlock`): a heti csapatmeccs, ha van. Bekapcsolt `play_hub_enabled` mellett csak tippelésig és az eredménnyel (`docs/core_logic/play_tab.md`). **Profil:** „Csapatom” sor.
- **`/team`**: csapat nélkül alapítás, csapattal a heti meccs eredményjelzője, minden tag az avatarjával (ki tippelt már, a kezdés után ki mennyit hozott), az eddigi mérleg, a chat és a meghívás.
- **`/team/tips`**: a hét meccsei, tippelés, majd a kezdés után mindenki tippje.
- **`/team/opponents`**: kihívható csapatok, a kapitánynak a listáról levétel kapcsolója is.
- **`/team/members`**: tagok, kilépés, a név jelentése; a kapitánynak átnevezés, átadás, eltávolítás.
- **`/team/invite`**: a saját csapatlink. Megnyitni a `/meghivo/<kód>` oldalon lehet.
- **`/team/chat`**: üzenetek és csapathírek. Hosszú nyomásra jelentés, a kapitánynak törlés is. Az olvasatlan üzenetek száma a csapat oldalán és az értesítések közt (egy közös sorban) látszik; a profil fület pötty, az új üzenetet felugró jelzés mutatja.
- A `team` típusú értesítések a csapat oldalára visznek, és annak megnyitása olvassa el őket.

## Ellenőrzés
`supabase/sql_checks/teams_checks.sql`, `supabase/sql_checks/team_matches_checks.sql`, `supabase/sql_checks/team_chat_checks.sql`, `supabase/sql_checks/team_challenges_checks.sql`, `app/test/widget/teams_test.dart`
