# Daily bonus specifikáció

## Reward definition

- `code = 'daily_bonus'`
- `enabled = true` alapértelmezés szerint, értékét és engedélyező flag-jét az admin a Supabase kezelőfelületén módosíthatja; a változás naplózódik (`docs/data_model/app_settings_table_doc.md`).
- Az induló érték 50 TippCoin (`20260211000000_bonus_system_daily_bonus_amount_activation.sql`). A módosítás a következő igénylésre hat.

## Gate-ek

Az alábbi állapotokkal egyeztetett logika dönti el, hogy a napi bónusz kiosztható:

1. `not_authenticated` – még nincs bejelentkezett/felhasználóhoz kötött session.
2. `not_verified` – a felhasználó e-mail címét nem igazolta.
3. `profile_incomplete` – hiányoznak a profil-kötelező mezők (pl. nickname, avatar), ugyanúgy, ahogy a signup bónusznál is ellenőrizzük.
4. `disabled` – a `reward_definitions` sor `enabled = false` állapotban van.

Ezek az esetek a standard grant pipeline pre-ellenőrzésében szerepelnek; a pipeline nem válaszol `false`-ra, csak akkor hajtja végre a grantot, ha egyik gate sem aktív.

## Napi limit

- A **magyar idő szerinti nap** (`Europe/Budapest`, mint a feladatoknál és a napi kérdésnél) határozza meg az idempotens napi kiosztást, a DB-ben tartjuk nyilván.
- A `reward_grants.grant_day DATE` mező tartalmazza a kiosztás napját: `public.game_day(now())`. Az időzóna egyetlen helyen, a `period_bounds()` függvényben van.
- A `daily_bonus` esetén a `grant_day` mező nem lehet NULL (a migráció egy CHECK constrainttel biztosítja).
- A `reward_grants_user_daily_bonus_day_unique` partial unique index (user_id, code, grant_day WHERE code = 'daily_bonus') garantálja, hogy minden user naponta egyszer kaphat `daily_bonus`-t.

## Concurrency guard

- A `grant_daily_bonus_if_eligible()` RPC user-szintu tranzakcios lockot hasznal:
  `pg_advisory_xact_lock(hashtext('bonus_rpc_daily'), hashtext(v_user_id::text))`.
- Cél: ha ket claim hivas ugyanarra a userre parhuzamosan erkezik, ne fusson egyszerre a grant pipeline.
- A masodik hivas megvarja az elsot, es a mai grantot a rate limit elott ellenorzi. Ezert a valasza mindig
  `granted=false`, `reason='already_claimed_today'`, `amount=0`.
- A lock mellett a napi unique index marad a vegso adat-integritasi vedelmi reteget adja.

## RPC contract

- `public.grant_daily_bonus_if_eligible()` – visszaadott típus: `jsonb`.
- Kötelező mezők:
  - `granted` (boolean) – jelzi, hogy a bónusz kiosztásra került-e.
  - `amount` (integer) – a kiosztott `tippcoins` mennyisége (ha nincs grant, akkor 0).
  - `reason` (text) – például `not_authenticated`, `not_verified`, `already_granted`, `granted`.
- Opcióként javasolt mező:
  - `next_eligible_at` (timestamptz) – az az időpont (magyar idő szerint a következő éjfél), amikor a user újra igényelheti a bónuszt; UI szinten fontos mutató.

## Mellékhatások

Ha a grant megtörténik:

1. `reward_grants` – új rekord (`code = 'daily_bonus'`, `grant_day = public.game_day(now())`, `amount` a definícióból).
2. `coins_ledger` és `user_stats.tippcoins` – a `post_coin_transaction()` könyveli a mozgást és növeli az egyenleget.
3. `user_events` – új esemény készül:
   - `type = 'tippcoin_credit'`
   - `code = 'daily_bonus'`
   - `amount` és `payload` megegyezik a grant mögötti adatcsoporttal
   - `read_at = NULL` – alapból olvasatlan.

## UI szerződés (szintű leírás)

- A `next_eligible_at` mező és az aktuális idő (`now()`) határozza meg a tile állapotát.
- `available`: a user most jogosult (`next_eligible_at` hiányzik vagy `<= now()`), a claim gomb aktív.
- `claimed`: a napi bónuszt már igényelték, ezért a `next_eligible_at` jövőbeli (magyar idő szerint a következő éjfél); a tile letilthatja a claim gombot.
- `offline`: nincs hálózati kapcsolat; az utolsó cache-elt `next_eligible_at` alapján becsülhető, melyik állapot valószínű (ha `<= now()` → `available`, egyébként `claimed`).
- A claimed állapotot **ne** az inbox `read_at` mezője alapján számítsuk, mert az csak az esemény olvasottságát jelzi, nem a grant tényét.

## Lokalizáció (kulcs-javaslatok)

### Tile

- `dailyBonusTitle`
- `dailyBonusClaim`
- `dailyBonusClaimed`
- `dailyBonusOffline`

### Inbox esemény

- `eventDailyBonusTitle`
- `eventDailyBonusBody(amount)`
- `eventDailyBonusBodyRead`

### Általános

- `dailyBonusNextEligible`
- `dailyBonusAlreadyClaimed`

Az ARB-állományokra eltérő feladat hivatkozhat; itt csak javaslatot teszünk.

## Teszt DoD (csak felsorolás)

### DB
- Reward definition létezik (daily_bonus code, enabled, amount becslés).
- `grant_day` + partial unique index vagy megfelelő constraint a napi limithez.
- `reward_grants`, `user_stats`, `user_events` összehangolt update (idempotens).
- RLS: kliens egyetlen user-t lásson (reward_grants read, user_stats read, user_events read/read_at update).

### Flutter/Frontend
- Daily bonus tile képes megjeleníteni available/claimed/offline állapotot a `next_eligible_at` alapján.
- RPC hívás eredménye (granted/amount/reason) helyes hibakezeléssel.
- `app/test/unit/daily_bonus_rpc_provider_test.dart` lefedi a `daily_bonus_rpc` wrapper mappinget és a `next_eligible_at` parse működését.
- Inbox event `type/code` alapján megjeleníti a `dailyBonus` szövegeket.
- `next_eligible_at` a kliens oldalon frissül és figyelembe veszi a napi limitet.
