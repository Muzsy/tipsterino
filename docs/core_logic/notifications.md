# Jelzések az appon belül

Üzenet, barátkérés, kihívás, csapatmeghívás és csapathír akkor is feltűnik, ha a felhasználó éppen más oldalon van. Bezárt oldal mellett a böngésző értesítése szól, ha a felhasználó bekapcsolta: `docs/core_logic/push.md`.

## Mi látszik
| Hol | Mi |
| --- | --- |
| Harang minden fő oldalon (`NotificationsBell`) | az Értesítések oldal olvasatlan sorainak száma |
| Értesítések | minden esemény, a válaszra váró barátkérések és csapatmeghívások (ezekre itt lehet válaszolni), és beszélgetésenként egy sor, ha a másik fél írt; a már olvasott beszélgetés is; a csapatchat olvasatlan üzenetei egy sorban |
| Profil a menüben | csak pont, ha üzenet, barátkérés, kihívás vagy csapathír vár; a szám a harangon van. Ha a Játék fül be van kapcsolva (`docs/core_logic/play_tab.md`), a kihívás és a csapathír pontja azon van |
| Profil oldal, Barátok és Kihívások sora (vagy a Játék oldalé) | olvasatlan üzenetek + barátkérések, illetve kihívások, amelyekben új történt |
| Kihívások oldal, Nyitott és Lezárt fül | hány ottani kihívásban történt új; ha nincs nyitott, de egy lezártban van új, az oldal a Lezárt fülön nyílik |
| Kihívás a listában | pont az avataron, ha új történt benne |
| Felugró jelzés minden képernyő tetején (`NoticeHost`) | az éppen megérkezett üzenet, barátkérés vagy kihíváshír, 6 másodpercig; koppintásra megnyílik |
| Felugró jelzés élő párbajra vagy játékra hívásnál | ugyanez, de 20 másodpercig, mert valaki vár rá (`docs/core_logic/penalty_duels.md`) |

Az Események egy sora egy koppintással a beszélgetést, a barátkéréseket, a kihívást vagy a szelvényt nyitja meg. A Barátok listában a sor a beszélgetést, az avatar a profilt nyitja meg.

Ami az app indításakor már ott volt, azt csak a számláló mutatja. A nyitva lévő beszélgetésről és kihívásról nincs felugró jelzés. Egy beszélgetés és a csapatchat csak az első olvasatlan üzenetnél ugrik fel, a következő jelzés olvasás után jön.

## Mikor tűnik el
* Üzenet: a beszélgetés megnyitásakor.
* Csapatchat: a chat megnyitásakor. Csapathír: a csapat oldalának megnyitásakor.
* Kihívás és szelvény: a megnyitásakor, akárhonnan nyílt meg, a rá vonatkozó események olvasottak lesznek (`ReadsEvents`).
* Tizenegyespárbaj, Több vagy kevesebb?, Focikártya-csata: a megnyitásakor. A lejárt meghívás eseményét a szerver törli.
* A „Mindet olvasottként jelöl” gomb a szűrőnek megfelelő összes eseményt és üzenetet olvasottá teszi, a be nem töltötteket is.
* Barátkérés, csapatmeghívás: csak amikor a felhasználó válaszol rá.

Olvasottá tétel után a számlálók azonnal újra lekérdeznek, nem várnak a Realtime-ra.

## Honnan jön
A `messages`, a `team_messages`, a `friends` és a `user_events` tábla Realtime-változásaiból (`supabase_realtime` publikáció). A `watchUserRows()` minden változás és minden újracsatlakozás után újra lekérdez, és az app előtérbe kerülésekor is frissül, mert alvás közben a kapcsolat megszakadhat. Ha a szerver lezár vagy elutasít egy feliratkozást (például lejárt belépés miatt), az app 10 másodpercen belül újat nyit, és addig is lekérdez. Minden belépés után az `AuthNotifier` adja át a belépést az élő kapcsolatnak, mert a Supabase kliens a jelszó-visszaállító linknél ezt kihagyja, és akkor semmilyen változás nem érkezne. A nyitott csapatchat ettől függetlenül 5 másodpercenként frissül.

## Ellenőrzés
`app/test/widget/notices_test.dart`, `app/test/widget/challenges_test.dart`, `app/test/integration/profile_integration_test.dart`, `supabase/sql_checks/bonus_system_user_events_db_contract_checks.sql`
