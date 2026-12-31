# Tipsterino – Stílusszabály

Az app kinézete két részből áll:

* **Közös:** az elrendezés, az elemek és a viselkedésük. Minden kinézetben ugyanaz.
* **Kinézetenként cserélhető:** a színek, a betűk, a sarkok és a rajzok.

A felhasználó a beállításokban választ kinézetet, és külön azt, hogy világos vagy sötét legyen, vagy kövesse az eszközt. Az alapértelmezett a Matricás.

| Kinézet | Hangulat | Fő színek | Címek / szöveg | Sarkok (kártya / gomb) | Csapat rajza | Avatarok |
| --- | --- | --- | --- | --- | --- | --- |
| Matricás (`stickers`) | matricagyűjtés | sárga, kék, piros | Baloo 2 / Nunito Sans | 20 / 14 | mez | állatok |
| Lelátó (`stands`) | esti meccs a lelátón | petrol, korall, halványsárga | Barlow Condensed / Barlow | 14 / 10 | bojtos sapka | szurkolók |
| Gombfoci (`buttons`) | gombfoci a szőnyegen | posztózöld, piros, barna | Rokkitt / Cabin | 16 / 24 | gomb | mintás gombok |
| Képregény (`comic`) | képregény, vastag fekete vonalak | lila, pink, sárga, világoskék | Kanit / Comic Neue | 6 / 6 | zászló | álarcos hősök |
| Játékterem (`arcade`) | régi játékgép | sötétlila, neonzöld | Jersey 15 / Chakra Petch | 0 / 0 | pixeles mez | pixelfigurák |
| Letisztult (`calm`) | visszafogott, felnőttes | szürke, borvörös | Bricolage Grotesque / Figtree | 18 / 24 | kis lobogó | sporteszközök |

A pontos értékek egyetlen helyen vannak: `app/lib/src/shared/theme/looks/`. Itt szándékosan nem ismételjük őket.

## Színek

Képernyőn nincs színkód, csak szerep. `final palette = AppSkin.of(context).palette;`

| Szerep | Mire való |
| --- | --- |
| `ground`, `card`, `raised` | háttér, kártya, kártyából kiemelkedő felület |
| `ink`, `muted` | szöveg, mellékes szöveg |
| `line`, `cardBorder` | mező és gomb széle, elválasztó |
| `primary` / `onPrimary` | a képernyő fő gombja és a kiválasztott odds |
| `link` | koppintható szöveg, ikon, haladás. A `primary` szövegnek nem jó, mert a Lelátóban világos háttéren nem olvasható |
| `accent` / `onAccent` | második felhívás, például a napi bónusz |
| `hero` / `onHero` / `heroFigure` | képernyőnként legfeljebb egy kiemelt doboz és benne a nagy szám |
| `tint` | a saját sor, a saját üzenet, a szelvénysáv |
| `success`, `error` | nyert és elérhető, vesztett és hiba |
| `bar`, `nav` | címsor és oldalsó menü, alsó menü |

Szöveg és háttere között legalább 4,5:1 a kontraszt. Ezt minden kinézetre a `look_test.dart` ellenőrzi. Szín egyedül nem hordoz jelentést, mindig van mellette szó.

## Szöveg

* `titleLarge`: blokk címe. `titleMedium`: csapat, szám a kártyán. `titleSmall`: kiemelt sor.
* `bodyMedium`: alap (16). `bodySmall`: mellékes (14). Ennél kisebb szöveg csak menüben és mezőcímként van.
* Egy oldal címe egyszer szerepel, a címsorban.
* Dátum és idő csak a `date_labels.dart` függvényeivel írható ki (`loc.dateTime`, `loc.time`, `loc.day`, `loc.fullDay`). A sorrendet, a szavakat és a 12 vagy 24 órás kijelzést az app nyelve adja, ezért új nyelvhez nem kell hozzányúlni.

## Elrendezés

* Közök: 4, 8, 12, 16, 24.
* Keskeny ablakban alul, 840 képponttól oldalt van a menü. Belépés után minden oldalon látszik, a barátoknál, a csevegésnél és a kihívásoknál is. Az alsó menü feliratai együtt kisebbek lesznek, ha a leghosszabb nem fér el egy sorban, ezért új nyelvben is rövid szót válassz.
* A főoldal és a meccsek legfeljebb 1240 széles, és egymás mellé teszi a blokkokat. Minden más oldal legfeljebb 760, az űrlapok 480.
* Gomb közvetlenül az után jön, amire vonatkozik, nem az ablak alján. A legkisebb koppintható méret 48.
* Széles ablakban a címsor a háttér színét kapja (`PlainAppBar`), hogy ne maradjon félbevágott sáv.

## Elemek

| Elem | Hol |
| --- | --- |
| `LookBanner`, `LookPanel` | a kinézet széles és álló képe, csak díszítés |
| `showAppSheet()` | alulról feljövő ablak címmel és bezárás gombbal. Hosszabb tartalomhoz mindig ezt használd: a teljes ablak fölött nyílik, ezért széles ablakban a menüre kattintva is bezárul |
| `ProfileHeader` | a kinézet képe a kezdőlapon, rajta a profilkártyával; leírása: `docs/core_logic/home_highlights.md` |
| `TeamPicture`, `TeamPairPicture` | csapat rajza, mindig a neve mellett |
| `ProfileAvatar`, `AvatarChoices` | avatar és a választó |
| `CoinIcon` | TippCoin jele |
| `DuckIcon` | a TippDuck jele, a bolt pontjaié |
| `showDuckSplash()` | a beváltott TippDuckok a képernyőnek csapódnak; csak akkor, amikor a játékos elkölti őket |
| `FirstPlayerCard`, `FirstPlayerBadge`, `IceBlock` | az Őskacsa jelvénye és jégtömbje; leírásuk: `docs/core_logic/first_players.md` |
| `Pokeable`, `BannerWordsLayer`, `DucklingParade` | elrejtett meglepetések; leírásuk: `docs/core_logic/surprises.md` |
| `HeroBox` | a kiemelt doboz |
| `StyledHeroBox` | kiemelt doboz a boltban vett kihíváskártyával és gólörömmel; leírása: `docs/core_logic/shop.md` |
| `ChangingRoomSign` | a profilkártyán vállfán lógó tábla, az Öltöző bejárata; a kinézet `RoomStyle.sign` formájával |
| `ShelfItem` | egy holmi az Öltöző polcán; a színe és a formája a `RoomStyle`-ból jön, leírása: `docs/core_logic/changing_room.md` |
| `SectionTitle` | blokk címe, mellette hivatkozással |
| `ProgressSegments` | haladás lépésenként, a regisztrációnál |
| `PitchProgress` | feladat, kihívás és a Szintjutalmak ablak haladása: labda a kapu felé |
| `RobotPicture` | a gép, minden kinézetben másképp; ikon helyett mindig ez |
| `SceneGround`, `SceneCanvas` | rajzos jelenet háttere és vászna a Játék fülön és a Klubtagság oldalon, a kinézet `friendScene`, `machineScene` és `cupScene` színeivel |
| `ScenePoster`, `SceneTile`, `ScenePanel` | kártya a saját színén rajzzal, kártya fölül képpel, és doboz a kinézet mintájával. `CardGrid` teszi őket egymás mellé |
| `FriendScene`, `CupScene` | két játékos egymás ellen, illetve három kupa |
| `ScoreboardPanel`, `ScoreboardSides` | eredményjelző egy játék oldalán: a két oldal képe, köztük az állás vagy a kinézet `versusAsset` rajza. Győzelemnél `PaperRain` hullik rá; ez egyszerűbb, mint a boltban vehető gólörömök, hogy azoknak legyen értelme |
| `PenaltyScene`, `PenaltyFigure`, `PenaltyFigures` | a kapu a labda mögül nézve, és az avatarból rajzolt játékosok (`features/penalty`) |
| `MoreLessScene`, `MoreLessFigure` | két halom egymás mellett, köztük a játékos (`features/more_less`); a gombok és a táblák színe a kinézet `moreScene`, `lessScene` és `pileSign` színe |
| `CardBattleScene`, `ClubCardView`, `HandCard` | két kártya az asztalon, mögöttük a játékosok, és a lapok a kézben (`features/card_battle`); a papír és a színek a `CardPaper` osztályban vannak |
| `MachineScene`, `SpeechBubble` | a játékos és a robot, amelyik mond is valamit |
| `Podium` | a Ranglista első három helye; azonos helyezés azonos magasságú fokon áll |
| `TeamSquad` | a csapat minden tagja az avatarjával: ki tippelt már, és mennyit hozott |
| `ProfilePanel` | a profil teteje: név, szint, jelvények, alattuk a pályán álló avatar és mez; a sajáton az Öltöző táblája és az XP (`ProfilePitch`) |
| `ProfilePitch` | a profilkártya alja: kinézetenként más pálya (`AppLook.pitchAsset`), rajta a labda a következő szint kapuja felé; szintlépéskor gól |
| `StatsCard` | a profil statisztikája: a szám körvonallal, matricaként ül a rajzon, alatta a jelentése. A hosszú szám kisebb lesz, hogy kiférjen |
| `MessageView` | üres oldal és hiba: rajz a kinézet szereplőivel, szöveg, és ha van következő lépés, gomb. A rajzot a `MessageScene` választja ki. Betöltési hibához mindig a `MessageView.error` kell |
| `TicketPaper`, `TicketTeams`, `TipMark` | szelvény alakú kártya pecséttel, rajta a csapatok, és hogy bejött-e a tipp |
| `EventPicture` | az Értesítések sorának rajza; új eseménytípushoz itt kell képet választani |
| `RingedAvatar` | avatar rajzos háttéren: a fehér gyűrűtől az azonos színű keret is látszik |
| `PlayerName` | név keskeny helyen: a hosszú szó kisebb betűt kap, nem törik ketté |
| `PopIn` | rajz, amely beugrik a helyére |
| `NewsBadge` | új dolgok száma egy ikonon |
| `NotificationsBell` | harang a fő oldalak fejlécében, az olvasatlanok számával |
| `NoticeHost` | felugró jelzés a képernyő tetején, ha más felhasználótól érkezett valami. Alul a beszélgetés szövegmezőjét takarná. A saját művelet visszajelzése `SnackBar` marad |
| `GuideHost`, `GuideTarget` | az új játékosok útmutatója a képernyők fölött, és amire mutat; leírása: `docs/core_logic/guide.md` |
| `AppUpdateBar` | keskeny sáv a fő oldalak alján, ha a weboldalnak új kiadása van. Nem takar ki semmit, és elrejthető |
| `AuthPage` | belépés előtti oldalak kerete |

## Logó

A kacsintó labda sárga lapon, mellette a név. Minden kinézetben ugyanaz, csak a név színe igazodik a háttérhez. Az appban mindig az `AppLogo` rajzolja.

* **Rajzok:** `app/assets/brand/`: `icon.svg`, `wordmark.svg` és sötét háttérre a `wordmark_on_dark.svg` (az „i” pontjai sárgák). Az `app/web/favicon.svg` ugyanaz a labda vastagabb vonalakkal, 40 képpontig ezt használjuk.
* **Színek:** sárga `#FFD02E`, sötétkék `#14204A`, fehér. Ezek a kinézettől függetlenek.
* **Név:** körvonallá alakított Baloo 2 ExtraBold. Az „i” pontja maradjon kerek: vonal vagy csillag külföldön ékezetnek (í, î) látszana.
* **Ikonfájlok:** a rajzból készült PNG-k az `app/web/`, `app/android/`, `app/ios/`, `app/macos/` és `app/windows/` mappában. Ha a rajz változik, mindet újra kell készíteni. Az `app/web/index.html` fájlban is van belőle egy beépített példány. Az iOS-ikonban és az `apple-touch-icon.png` fájlban nincs átlátszóság és lekerekítés, mert azt a rendszer adja. Az androidos előtér (`ic_launcher_foreground.png`) labdája a középső 66/108 részben marad.

Klubok címerét nem használjuk, csak a színeiket. Új klub egy sor a `team_colors.dart` fájlban; ami nincs benne, szürke rajzot kap.

## Minta a ranglistára, a feladatokra és a kihívásokra

* **Ranglista:** `RankingRow`, soronként helyezés, avatar, név, pont. A saját sor `isMe`, háttere `tint`. Ha a saját hely nem fér a listába, a sora a lista alatt külön is látszik.
* **Feladat és kihívás:** `ChallengeCard`. Sorrend: fajta és határidő, mit kell tenni, haladás, jutalom. Ha kész, pipa és „Teljesítve” áll a haladás helyén, határidő nincs.
* **Baráti kihívás:** a listában `ChallengeTile` (barát, állapot, pontok), a képernyőn `HeroBox` a két féllel. A gombok alul, `ChallengeActions`.
* **Csapat:** a csapat oldalán `HeroBox` a heti meccsel, alatta a tagok pontjai. A meghívó oldal `InviteLinkView`, a szövegmező `MessageInputBar`, a barátokéval közös. A csapathír a chatben keretes, középre zárt doboz.
* **Meccs:** `MatchFrame`, a tippgombok benne `OutcomeButtons`. A szelvényhez és a kihíváshoz ugyanaz. Felül a két csapat rajza a klubja színén (`TeamColors.fieldOn`), köztük az idő vagy az eredmény; szöveg nem kerülhet a klubszínre, mert ott a kontraszt nem biztos. Az odds frissítésének ideje csak a meccs oldalán látszik (`isLarge`).
* A jutalom XP, nem TippCoin, és kihívásban nincs tét.
* Egy képernyőn legfeljebb egy kártya `isFeatured`; ilyenkor nincs másik `HeroBox`.
* Üres állapot: egy mondat arról, mi jelenik meg itt, és egy gomb a következő lépéshez.

## Új kinézet hozzáadása

1. `looks/<név>_look.dart`: egy `LookStyle` világos és sötét palettával, betűkkel, sarkokkal és a csapat rajzával.
2. Egy sor az `AppLook` felsorolásban. A neve mentésre kerül, később ne nevezd át.
3. A jelenetek mintája (`scripts/scene_images/<név>.svg`, fehér, 100 × 100), a profilkártya pályája és kapuja, és az Öltöző táblájának vállfája: egy-egy sor a `scripts/scene_images.mjs` fájlban, amely a képeket készíti (`node scripts/scene_images.mjs`, Playwright kell hozzá). Azért képek és nem rajzok, mert a böngésző görgetéskor minden képkockán az egész oldalt újrarajzolja, és a rajzoktól egy régebbi telefon akadozik. A labda útjának színe, ha kell, a `PitchTrackPainter`-ben van. A tizenegyespárbaj képeit (`app/assets/looks/<név>/penalty/`: a kapu, és minden avatar négy pózban) a `scripts/penalty_images.mjs`, a „Több vagy kevesebb?” képeit (`more_less/`) a `scripts/more_less_images.mjs` készíti; új avatarnál vagy kinézetnél azt is bővíteni kell.
4. Rajzok: `app/assets/looks/<név>/` alatt `banner.svg` (1200 × 300), `panel.svg` (720 × 900) és `avatars/` minden `ProfileAvatar.drawnKeys` kulcshoz. A profilkártya telefonon a `banner.svg` felső 40%-át hagyja szabadon; ha ott nem látszik a lényeg, kell egy `header.svg` is (1200 × 300, feljebb tolt rajzzal), és egy sor az `AppLook.headerAsset` alatt. A mappák a `pubspec.yaml` fájlba is bekerülnek.
   A Játék fül rajzai a `play/` mappába kerülnek (`AppLook.playDrawings`), a jelenetek színei a `LookStyle`-ba. A labdát (`AppLook.ballAsset`) és a két játékos közti `middle.svg` képet a `scripts/football.mjs` rajzolja: ott a kinézet színei egy sor. Más képre is onnan vedd a labdát, hogy mindenhol ugyanaz a foltos focilabda legyen. Az elrejtett szövegeknek is kell hely a képen: `BannerWordsPainter`.
   Az Öltözőhöz `room.webp`, `play/gift.svg` és egy ág a `RoomStyle`-ban kell: `docs/core_logic/changing_room.md`.
5. Új betű: a `.ttf` és a licence az `app/fonts/` mappába, a család a `pubspec.yaml` fájlba. Külső szerverről nem tölthető. A böngésző induláskor minden betűt letölt, ezért a fájlban csak a latin betűk és az írásjelek maradjanak (nagyjából 80 kB alatt), ha a licenc engedi az átalakítást (nincs benne „Reserved Font Name”).
6. A kinézet és az avatarok neve magyarul és angolul: `look_labels.dart` és a két `.arb` fájl.
7. Ha kell: `outlineWidth` vonalat húz a fő gombok és a `HeroBox` köré, a `displayScale` kiegyenlíti a kicsinek vagy szélesnek látszó címbetűt.
8. A `look_test.dart` minden kinézetet végigellenőriz.
