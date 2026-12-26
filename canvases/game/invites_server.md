# Meghívólink, szerveroldal

## 🎯 Funkció
Aki egy tag meghívókódjával regisztrál, a megerősítés után barátkérést kap tőle.

Nem cél: A link oldala, a kód átadása a regisztrációs űrlapból, az app megnyitása linkről, megosztás gomb, csapatmeghívó.

## 🧠 Fejlesztési részletek
- Szabályok: `docs/core_logic/invites.md`.
- A kérés az `auth.users` triggeréből jön létre, külön hibakezeléssel.

### Kockázat / rollback
Két trigger az `auth.users` táblán; a hibájuk nem állíthatja meg a regisztrációt. Visszavonás: a két trigger eldobása.

### DoD
- [ ] #1 Megerősített regisztráció után egyszer jön létre barátkérés a meghívótól.
- [ ] #2 Hibás vagy lecserélt kód nem akasztja meg a regisztrációt.
- [ ] #3 A tiltás itt is érvényes, és nem derül ki.
- [ ] #4 A kód cserélhető, nem található ki, fióktörléskor megszűnik.

## 🧪 Tesztállapot
`supabase/sql_checks/invites_checks.sql`, `app/test/integration/invites_integration_test.dart`

## 🌍 Lokalizáció
Nincs új szöveg.

## 📎 Kapcsolódások
- `docs/core_logic/registration_flow.md`
- `docs/data_model/blocks_and_reports_doc.md`
