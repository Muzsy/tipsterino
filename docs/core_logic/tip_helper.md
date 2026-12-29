# Tippsegéd

Rövid tények egy meccsről, tippelés közben. Segít dönteni, de tippet nem ajánl, és esélyt nem ír ki.

## Be- és kikapcsolás
| `app_settings` kulcs | Alapérték | Mit állít |
| --- | --- | --- |
| `tip_helper_enabled` | 0 | 0 = ki, 1 = be, 2 = csak a tesztelőknek |
| `tip_helper_min_tips` | 5 | ennyi eldőlt tipp után szól a játékos saját múltjáról |

A szövege az adatkezelési tájékoztatóban benne van. Bekapcsolás előtt azt az oldalt is ki kell adni.

A tabella és a hiányzók a `match_data_enabled` adataiból jönnek (`docs/core_logic/match_data.md`). Nélküle csak a saját múlt látszik.

A játékos a Beállításokban kapcsolja ki magának. Ez a készüléken marad, és alapból be van kapcsolva. A meccsek oldalain szándékosan nincs kapcsoló. A tények meccsenként egy sorrá csukhatók, ez az app bezárásáig marad így.

## Mit mutat
Meccsenként legfeljebb két tényt, ebben a sorrendben, utánuk a saját múltat:
1. hely a tabellán, ha a két csapat ugyanabban a táblázatban van, és legalább három hely van köztük
2. biztosan hiányzó játékosok száma annál a csapatnál, ahol több van; a kérdéses játékos nem számít, a hiány oka nem látszik
3. az utolsó öt meccs, ha feltűnő (legalább négy azonos eredmény, veretlenség vagy nyeretlenség)
4. saját múlt: a játékos tippjei az egyik csapat győzelmére, vagy ha az kevés, a bajnokságban

A saját múltba minden játék tippje beleszámít, a kupáé is. Egy meccs egyszer számít; amelyikre a játékos többfélét tippelt, az kimarad.

Ha egy meccsről nincs mit mondani, a doboz nem jelenik meg.

## Mi lehet fizetős
Csak a saját múlt. Mindenki látja; ha a klubtagság be van kapcsolva, csak a klubtagok (`docs/core_logic/membership.md`). **A meccs adatai nem kerülhetnek a csomagba**, mert az adatforrás feltételei nem engedik az adat eladását.

## Hol látszik
Bejelentkezett játékosnak, minden tippelhető meccs alatt: meccslista, kihívás, gép elleni játék, csapatmeccs, kupa. Új játéknál a `MatchFrame` `helpedFixtureId` mezőjét kell megadni. A meccs saját oldalán nincs, mert ott minden adat részletesen megvan.

## Szerver
Migráció: `20261229230000_tip_helper.sql`. A `get_tip_hints()` a következő nyolc nap meccseinek számait adja egy hívásban; a mondatokat az app írja (`tip_hint.dart`).

## Ellenőrzés
`supabase/sql_checks/tip_helper_checks.sql`, `app/test/widget/tip_helper_test.dart`
