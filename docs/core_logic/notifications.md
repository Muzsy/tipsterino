# Jelzések az appon belül

Üzenet, barátkérés és kihívás akkor is feltűnik, ha a felhasználó éppen más oldalon van. Bezárt app vagy böngésző mellett nincs értesítés.

## Mi látszik
| Hol | Mi |
| --- | --- |
| Profil a menüben | olvasatlan üzenetek + válaszra váró barátkérések + kihívások, amelyekben új történt |
| Profil oldal, Barátok és Kihívások sora | ugyanez, szétbontva |
| Kihívások oldal, Nyitott és Lezárt fül | hány ottani kihívásban történt új; ha nincs nyitott, de egy lezártban van új, az oldal a Lezárt fülön nyílik |
| Kihívás a listában | pont az avataron, ha új történt benne |
| Harang a főoldalon | minden olvasatlan esemény, legfeljebb 100 |
| Felugró jelzés minden képernyő tetején (`NoticeHost`) | az éppen megérkezett üzenet, barátkérés vagy kihíváshír, 6 másodpercig; koppintásra megnyílik |

Ami az app indításakor már ott volt, azt csak a számláló mutatja. A nyitva lévő beszélgetésről és kihívásról nincs felugró jelzés.

## Mikor tűnik el
* Üzenet: a beszélgetés megnyitásakor.
* Kihívás: a kihívás megnyitásakor, a rá vonatkozó események olvasottak lesznek.
* Barátkérés: amikor a felhasználó válaszol rá.

## Honnan jön
A `messages`, a `friends` és a `user_events` tábla Realtime-változásaiból (`supabase_realtime` publikáció). A `watchUserRows()` minden változás és minden újracsatlakozás után újra lekérdez, és az app előtérbe kerülésekor is frissül, mert alvás közben a kapcsolat megszakadhat.

## Ellenőrzés
`app/test/widget/notices_test.dart`, `app/test/widget/challenges_test.dart`, `app/test/integration/profile_integration_test.dart`, `supabase/sql_checks/bonus_system_user_events_db_contract_checks.sql`
