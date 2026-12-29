# Klubtagság

Előfizetés a Stripe-on át. **Kikapcsolva készült, és csak a Stripe tesztkörnyezetével próbálható**; élesítéséhez Ákos külön döntése kell.

TippCoin, XP, nyeremény vagy ranglistaelőny nem lehet benne: a Stripe ezzel a feltétellel engedi a játékot.

## Beállítások
| `app_settings` kulcs | Alapérték | Mit állít |
| --- | --- | --- |
| `membership_enabled` | 0 | 0 = nem vehető meg, és ami a része, mindenkié; 1 = be; 2 = csak a tesztelőknek |
| `membership_abroad_enabled` | 0 | külföldi vevő, euróban |
| `member_machine_games_per_day` | 5 | klubtag játékai a gép ellen |
| `member_challenges_per_day` | 10 | klubtag indított kihívásai |

**Az ár nincs a kódban.** A Stripe-ban az ár „lookup key” mezője dönt: `plusz_havi`, `plusz_eves` (HUF), `plus_monthly_eur`, `plus_yearly_eur` (EUR). Új árnál a kulcsot az új árra kell átvinni; a régi előfizetők a régi árat fizetik. Amelyik kulcs hiányzik, azt nem áruljuk.

## Mit ad
- több játék naponta: az `app_setting()` a két napi keretnél a tag számát adja vissza, ezért a játékoknak nem kell tudniuk a tagságról
- kupa indítása (`cup_refusal()`), saját mez, havi ajándék, saját múlt a tippsegédben: mindegyik a `has_member_features()` függvényt kérdezi
- jelvény: a kifizetett hónapok száma (`club_months`)

A kapott kihívás és a meghívásos kupa mindenkinek ingyenes marad.

## Az oldal kinézete
Ákos döntése, 2026-12-29: vidám, rajzos oldal, mint a Játék fül.

- **Csatlakozás:** `MemberBenefits`, rajzos kártyák; a napi keretnél az ingyenes szám is ott van. Csak az látszik, ami be van kapcsolva. Az ár két egyforma bérlet (`PricePass`).
- **Tag:** `MemberCard`, klubkártya a névvel, az avatárral és a jelvénnyel, vásárlás után konfettivel. Alatta a kezelés és az elállás, csak utána az előnyök, amelyek itt gombok. A lemondás és az elállás ne kerüljön lejjebb.
- **Sikertelen megújítás:** sárga lap. **Feldolgozás alatt, nem vehető meg:** `RobotMessage`.
- A megújulás, a lemondás és az elállás szövege jogi tartalmú, átírás előtt Ákosnak meg kell mutatni.

## Hogyan működik
1. Az app a `billing` Edge Functiont hívja, az a Stripe fizetőoldalának címét adja vissza. Egyszerre egy fizetőoldal él, a korábbi lezárul.
2. Fizetés után a Stripe webhookja szól. A függvény ilyenkor **mindig a Stripe-tól kérdezi le az előfizetés mostani állapotát**, és azt írja be (`apply_membership()`), így a hírek sorrendje nem számít. Visszatéréskor az app is kér egy frissítést, tehát egy elveszett webhook sem gond.
3. Kártyacsere és lemondás a Stripe ügyfélportálján van. Lemondás után a tagság a kifizetett idő végéig él.
4. Sikertelen megújításnál a tagság addig marad, amíg a Stripe újrapróbálja, de a hónap nem számít kifizetettnek.
5. Elállás 14 napig, az appban, két lépésben: teljes visszatérítés, és a tagság rögtön megszűnik.

Magyar vevő: sima Stripe-fizetés. Külföldi vevő: Managed Payments, ahol a Stripe az eladó, ő intézi az áfát és a számlát.

A `subscription_cancellations` sorban áll, amit a Stripe-nál le kell állítani: törölt fiók előfizetése (visszatérítés nélkül), illetve amit kétszer vettek meg vagy a fiók törlése után fizettek ki (visszatérítéssel). Az adatbázis azonnal indítja a függvényt, és tízpercenként újrapróbálja.

## Titkok
`.env.functions` a szerveren, `supabase/functions/.env` helyben:

| Név | Honnan |
| --- | --- |
| `STRIPE_SECRET_KEY` | Stripe, API keys |
| `STRIPE_WEBHOOK_SECRET` | Stripe, a webhook adatlapja |
| `SITE_URL`, `BILLING_SECRET` | a kiadás írja be, ha hiányzik |

Éles kulcsot a függvény csak `STRIPE_LIVE=true` mellett fogad el. Kulcs nélkül minden hívásra `not_configured` a válasz, az app többi része működik.

A kulcs jogai: Checkout Sessions, Customers, Customer portal, Subscriptions, **Charges and Refunds** írás; Products, Prices, Invoices, Payment Intents olvasás.

Webhook: `https://<API-cím>/functions/v1/billing`, eseményei: `checkout.session.completed`, `customer.subscription.created`, `customer.subscription.updated`, `customer.subscription.deleted`, `invoice.paid`, `invoice.payment_failed`.

## Bekapcsolás előtt hiányzik
- magyar számla a Számlázz.hu-n át, visszatérítésnél sztornó
- az elállás visszaigazolása e-mailben
- ha valaki a magyar utat választja, de külföldi számlázási címet ad meg, azt most semmi nem szűri ki
- ÁSZF és adatkezelési tájékoztató
- próba külföldi vevőként (Managed Payments); a magyar utat 2026-12-29-én végigpróbáltuk a tesztkörnyezetben

## Ellenőrzés
`supabase/sql_checks/membership_checks.sql`, `supabase/functions/billing/*_test.ts`, `app/test/widget/membership_test.dart`
