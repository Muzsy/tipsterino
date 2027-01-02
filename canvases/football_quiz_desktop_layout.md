# Focikvíz asztali elrendezés, kvíz-illusztráció és háttérminta-védelem

## Cél

Asztali böngészőben (`>= 700px`) a Focikvíz játéktábla igazodjon a többi gyors játék (`MoreLess`, `CardBattle`) kétoszlopos elrendezéséhez, a kérdéskártya ne nyúljon óriási üres négyzetté, kapja meg a Focikvíz grafikáját, a `SceneGround` háttérmintája pedig kapjon megbízható fallbacket.

## Követelmények

- `FootballQuizGameScreen`: `CrossAxisAlignment.stretch` a teljes szélességű felső eredményjelzőhöz (`FootballQuizBoard`).
- Széles nézetben (`constraints.maxWidth >= 700`): kétoszlopos elrendezés — balra az arányos magasságú (`280–380px`) kérdés- vagy megoldáskártya, jobbra (`300px`) a 4 válaszlehetőség.
- A kérdéskártya (`ScenePanel`) normál mobilon és asztalon megkapja a `FootballQuizArtwork` grafikát (síp + focilabda + `?`-kártya), kiemelve a `FootballQuizPoster`-ből.
- `SceneGround`: `errorBuilder` sugárminta-fallback (`_FallbackRaysPainter`), hogy a `pattern.webp` betöltési hibája esetén se maradjon egyszínű üres téglalap.
- Widget teszt (`football_quiz_test.dart`) asztali széles elrendezésre is, teljes `verify.sh`, staging (`teszt.tipsterino.hu`) kiadás és asztali + mobil ellenőrzés.
