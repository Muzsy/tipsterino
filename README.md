# Tipsterino – monorepo (új app + legacy referencia)

Struktúra:
- `app/` – az új Flutter alkalmazás (EZ a fejlesztési célpont)
- `legacy/` – a régi alkalmazás (csak referencia; alapból nem verziózott)
- `canvases/` + `codex/` – Codex workflow (canvases + goals + reports)
- `docs/` – canonical fejlesztői dokumentáció (single source of truth)
- `documents/` – deprecated/archív dokumentumok és átirányító stubok
- `site/` – a tipsterino.hu jogi oldalai (`docs/setup/website.md`), a böngészős app mellett (`docs/setup/web_release.md`)
- `scripts/` – bootstrap + wrapper script-ek
- `tool/` – segédprogramok/validátorok (ha lesz)

## Gyors start
1) Flutter app létrehozása az `app/` mappába:
   - `./scripts/bootstrap_flutter_app.sh com.yourorg tipsterino`

2) Futás:
   - `./scripts/flutter.sh pub get`
   - `./scripts/flutter.sh run`

3) Ellenőrzés:
   - `./scripts/check.sh`

## Setup (fresh machine + Supabase)
- Fejlesztői setup: `docs/setup/dev_setup.md`
- Supabase local setup: `docs/setup/supabase_setup.md`
- Supabase config + redirect/site_url + SDK tisztazas: `docs/setup/supabase_configuration.md`
- Secret kezelés: `docs/setup/secret_management.md`
- Indulás (először web): `docs/setup/launch.md`
- Böngészős verzió kiadása: `docs/setup/web_release.md`
- Androidos kiadás (később): `docs/setup/android_release.md`
- Éles Supabase a VPS-en: `docs/setup/vps_supabase.md`
- DB check + CI pin policy: `docs/qa/db_checks.md`

## Legacy használat
A `legacy/` mappa alapból:
- ki van zárva VS Code-ból (ne indexelje / ne analizálja)
- ki van zárva Gitből (ne nőjön a repo és ne legyen zaj)

Ha mégis keresnél benne:
- VS Code-ban kapcsold ki ideiglenesen a `files.exclude/search.exclude` legacy sorait.
