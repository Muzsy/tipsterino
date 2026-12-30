# Elrejtett meglepetések

Apró poénok, amelyeket a játékos magától talál meg. Semmi nem árulja el, hogy vannak, és pont, TippCoin, XP vagy más előny nem jár értük.

**Kapcsoló:** `surprises_enabled` (0 = ki, alapérték; 1 = be; 2 = csak a tesztelőknek).

| Hol | Mi történik | Milyen gyakran |
| --- | --- | --- |
| Bolt, a pontok melletti kacsa | öt bökésre három kiskacsa sétál be, a sáljukon a három rejtett névvel | játékosonként egyszer, soha többet |
| Gép elleni játék, a robot | öt bökésre labdázni kezd, és mond valamit | mindig, lásd lent |
| Kezdőlap, a profilkártya mögötti kép | három rövid szöveg a képbe rajzolva, minden kinézetben máshol | a naptár szerint, lásd lent |
| Kezdőlap, a profilkártya alatt | egy halvány sor | a szerveren megadott napokon |

A bökések között legfeljebb 3 másodperc telhet el.

## A robot
1. alkalom: a három név. 2. alkalom: „Mit vártál? Mindig nem lehet itt meglepetés!” 3–4. alkalom: ilyen válaszok véletlenszerűen. Az 5. alkalomtól ötből kétszer valami kedves mondat a fejlesztésről.

Az alkalmakat a `surprises_found` tábla számolja (`find_surprise(p_code)`), ezért másik eszközön is folytatódik. Ha a szerver nem érhető el, a kacsa nem jön elő (nem vész el), a robot pedig a szokásos válaszok egyikét mondja.

## A kezdőlap naptára
A `BannerCalendar` pusztán a dátumból számol, a készülék időzónája szerint. Ezért aki ugyanazt a nyelvet használja, ugyanazon a napon ugyanazt látja, és évekre előre tudható, mi mikor jön.

- **Kötött napok:** `surprise_days`, például november 25. a 6 : 3. Ezek minden évben ismétlődnek. A magyar listában magyar meccsek is vannak, az angolban világszerte ismert események.
- **A három név:** havonta 2 vagy 3 véletlen napon, `surprise_names`.
- **Poénok:** havonta 10 másik véletlen napon, a `surprise_players` és a `surprise_sentences` soraiból. Mindegyik sorra kerül egyszer, mielőtt ismétlődne, utána más sorrendben jönnek.
- **A többi napon** a kép üres, hogy legyen mit észrevenni.

## A nap sora
A `day_notes` tábla soraiból a `get_day_note(p_day, p_locale)` az aznapit adja vissza, a játékos nyelvén, ennek híján angolul. Más napét nem adja ki, ezért előre nem listázható. A sorokat csak a szerveren kell felvinni, a nyilvános repóba nem kerülnek be:

`insert into public.day_notes (day, locale, body) values ('hónap-nap', 'hu', '…'), ('hónap-nap', 'en', '…');`

## Szövegek
A szövegek a fordítási fájlokban vannak, soronként egy, a három részt `|` választja el. A kötött nap elöl a `hónap-nap=` jelölést kapja. A nyelvek listáinak nem kell egyezniük, sem számra, sem tartalomra: ami az egyik nyelven szójáték, a másikon nem az. Egy rész legfeljebb 11 betű, de 8 fölött már kisebb betűt kap. Új sor hozzáadása átrendezi a poénok jövőbeli sorrendjét, a nevek napjait nem.

**Valódi játékosok és edzők neve, beceneve szerepelhet**, de csak szövegként és tisztelettel: fénykép, rajzolt arcmás, klubcímer nem kerül mellé, nem gúnyolódik senkin, és nem kapcsolódik fizetős részhez vagy reklámhoz. Új becenév előtt nézd meg forrásban, kié.

## Rajzok
`BannerWordsPainter` a kinézet képére rajzol, a kép 1200 × 300-as vásznán, telefonra és széles ablakra külön helyekkel. Új kinézetnek itt is kell hely. A kiskacsa teste a `play/duckling.svg`, a sálat, a nevet és a lábakat a `DucklingParade` rajzolja hozzá.

**Simaság:** a böngésző minden képkockán az egész oldalt újrarajzolja, nem csak azt, ami mozog. Ezért a kiskacsák egyszer rajzolódnak képpé (`_Sprites`), és amíg sétálnak, a bolt többi része is képként látszik (`SnapshotWidget`). Új mozgásnál is így érdemes.

## Ellenőrzés
`supabase/sql_checks/surprises_checks.sql`, `app/test/unit/banner_calendar_test.dart`, `app/test/widget/surprises_test.dart`
