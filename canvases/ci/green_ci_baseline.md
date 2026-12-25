# Zöld CI-alap

## 🎯 Funkció
Mindkét CI-folyamat (`CI`, `CI - DB`) legyen zöld, hogy a további fejlesztés hibái azonnal látszódjanak.

Nem cél: Flutter-csomagok frissítése (Riverpod 3, sign_in_with_apple 8 és a többi Dependabot PR).

## 🧠 Fejlesztési részletek
### Feltárt okok
- `chat_screen_test.dart` nem fordult (`_StreamController`, hibás függvénytípus), `friends_screen_test.dart` két „Friends” feliratot talált egy helyett.
- A `flutter analyze` az info szintű jelzésekre is hibával lép ki, ezért ezek is blokkoltak.
- `chat_integration_test` és `bonus_rpc_integration_test` élő Supabase-t kér, de a `check.sh` is futtatta.
- `bonus_rpc_integration_test` a DB-s CI-ben sem mehetett át: a `TestWidgetsFlutterBinding` minden HTTP-kérésre 400-at ad, a `Supabase.initialize` pedig natív plugint igényel.
- `chat_integration_test` egyetlen klienssel léptetett be két felhasználót, és nickname nélkül regisztrált, amit a profil trigger elutasít.

### Megoldás
- `live-supabase` tag az élő tesztekre; a `check.sh` kihagyja, a `ci_db.yml` futtatja őket.
- Közös, plugin nélküli kliens: `app/test/support/live_supabase.dart`.
- `actions/checkout` v6.0.2, `flutter-action` v2.23.0, `setup-cli` v2.0.0 (a #3, #6 és #13 Dependabot PR tartalma).
- A chat küldés gombja üres mezőnél inaktív, ahogy a chat audit és a meglévő teszt leírja.

### Kockázat / rollback
A commit visszavonható, adatbázis-változást nem tartalmaz.

### DoD
- [ ] #1 A `check.sh` hibátlanul lefut Supabase nélkül.
- [ ] #2 Az élő tesztek a `ci_db.yml`-ben futnak.
- [ ] #3 A GitHub Actions-lépések nem Node 20-ra épülnek.
- [ ] #4 A `CI` és a `CI - DB` zöld.

## 🧪 Tesztállapot
`./scripts/verify.sh --report codex/reports/ci/green_ci_baseline.md`, valamint a két GitHub-folyamat.

## 🌍 Lokalizáció
Nem érintett.

## 📎 Kapcsolódások
- `docs/qa/testing_guidelines.md`, `docs/qa/db_checks.md`
