# Játék fül

A közös játékok egy helyen, egy koppintásra: kihívások, gép, csapat és ranglista. A menüben a Ranglista helyén áll.

| `app_settings` kulcs | Alapérték | Mit állít |
| --- | --- | --- |
| `play_tab_enabled` | 0 | 0 = ki, 1 = be, 2 = csak a tesztelőknek. Kikapcsolva a menüben a Ranglista van, a kihívások és a csapat pedig a Profil oldalról nyílik |

- Bekapcsolva a Profil oldalról eltűnik a Kihívások és a Csapatom sor, és a menü pontja is oda kerül, ahol a dolog van: kihívás és csapathír a Játékra, üzenet és barátkérés a Profilra.
- A gép és a csapat sora csak akkor látszik, ha a saját kapcsolójuk be van kapcsolva.
- A 2-es állásnál a vendég a régi menüt látja. Az 1-esnél nála is ott a fül, és belépést kér.

## Ellenőrzés
`app/test/widget/play_screen_test.dart`
