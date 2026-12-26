# Baráti csapatok

3–10 fős, meghívásos csapat. Egyszerre mindenki egy csapat tagja lehet.

## Kapcsoló
A csapatok alapból rejtve vannak. Bekapcsolás a kezelőfelületen: `app_settings`, `teams_enabled` = 1. Az app a `get_app_settings()` válaszából tudja, hogy megmutassa-e őket. Kikapcsolva minden csapatfüggvény `teams_disabled` (`55000`) hibát ad, a csapatmeghívó pedig ismeretlen kódként viselkedik; a meglévő adat megmarad.

## Függvények
| Függvény | Ki hívhatja | Feladat |
| --- | --- | --- |
| `get_team()` | bejelentkezett | a saját csapat és a tagjai, csapat nélkül `null` |
| `create_team(név)` | bejelentkezett | `created`, vagy `rejected`: `invalid_name`, `in_team`, `rate_limited` |
| `join_team(kód)` | bejelentkezett | `joined`, `member`, `in_team`, `full`, `invalid` vagy `rate_limited` |
| `leave_team()` | tag | kilépés |
| `get_team_invite_code()` | tag | a saját csapatkódja |
| `rename_team(név)`, `remove_team_member(tagság)`, `hand_over_team(tagság)`, `reset_team_invites()` | kapitány | `false`, ha nem lehet |

## Szabályok
- **Név:** 3–30 karakter. Nem egyedi, mert csapatot nem lehet név szerint keresni.
- **Tagság:** a `team_members` egy sora egy ott töltött időszak. Kilépéskor megmarad, így a korábbi hetek eredménye nem változik.
- **Meghívó:** minden tagnak saját kódja van, a link oldala ezért tudja, ki hív. Kilépéskor a kód megszűnik. A `reset_team_invites()` minden linket érvénytelenít.
- **Eltávolított tag** csak a kapitány linkjével térhet vissza.
- **Kapitány:** az alapító. Ha kilép vagy törli a fiókját, a legutóbb aktív tag követi. Ha `team_idle_days` napja tétlen, naponta egyszer ugyanígy cserélődik, de csak aktív tagra.
- **Tétlenség:** az utolsó szelvény, bónusz, kihívás és csatlakozás számít (`last_active_at()`). A tétlen tag „pihen”, senkit nem dob ki a rendszer.
- **Üres csapat** bezárul, és a neve törlődik.
- **Tiltás:** akit a csapat bármelyik tagja letiltott, vagy aki letiltotta valamelyiküket, annak a link érvénytelen. Csapaton belüli tiltásnál a másik név és azonosító nélkül látszik. A műveletek ezért a tagság azonosítóját kérik.
- **Regisztráció** csapatkóddal: a megerősítés után a felhasználó a csapatba kerül, barátkérés nem készül.
- **Értesítés** (`team`): `captain`, ha valaki kapitány lett, `removed`, ha eltávolították.

## Ellenőrzés
`supabase/sql_checks/teams_checks.sql`
