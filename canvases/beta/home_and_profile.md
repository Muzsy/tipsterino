# Valódi főoldal, profil és beállítások

## 🎯 Funkció
A főoldal megmutatja, mi történt a felhasználó szelvényeivel és mire fogadhat ma; a profilon statisztika van, és más profilja is megnyitható.

Nem cél: ranglista és heti helyezés (7. szakasz), az ÁSZF és az adatkezelési szabályzat szövege.

## 🧠 Fejlesztési részletek
### Megoldás
- A `get_profile` a szerveren dönti el, mit láthat a hívó; a statisztikát egyetlen függvény, a `ticket_stats` számolja.
- A főoldal blokkjai külön töltenek, egy hibás blokk mellett a többi használható.
- A nyelv és a téma a készüléken, a privát profil a szerveren tárolódik.
- A „Supabase nincs konfigurálva” szöveg kiadott appban nem jelenik meg.

### Kockázat / rollback
A főoldal több lekérdezést indít, de mind kicsi és korlátozott. Visszavonás: a PR visszafordítása; az adatbázis csak új elemeket kap.

### DoD
- [ ] #1 A főoldalon látszik a név, az egyenleg, az olvasatlan értesítések száma, legfeljebb 3 nyitott szelvény, a 3 napon belüli eredmény és 3 mai meccs.
- [ ] #2 Egy blokk hibája nem érinti a többit.
- [ ] #3 A statisztika csak lezárt szelvényből számol, a dokumentált szabályokkal.
- [ ] #4 A privát profil statisztikája az API-n át sem kérhető le, a barátok látják.
- [ ] #5 Letiltott vagy törölt felhasználónál „A profil nem elérhető” jelenik meg.
- [ ] #6 A nyelv és a téma azonnal átvált, és megmarad.

## 🧪 Tesztállapot
SQL-ellenőrzés, widget-tesztek, élő teszt a `CI - DB`-ben.

## 🌍 Lokalizáció
Új kulcsok magyarul és angolul: `home_*`, `profile_*`, `settings_*`, `service_unavailable`. Törölt: `homeAuthPlaceholder`, `eventsInboxEntry`.

## 📎 Kapcsolódások
- `docs/data_model/profile_stats_doc.md`
- `docs/qa/db_checks.md`
