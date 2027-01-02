**PASS**

## Meta

- Task slug: `ticket_reuse_actions`
- Canvas: `canvases/ticket_reuse_actions.md`
- Goal: `codex/goals/canvases/fill_canvas_ticket_reuse_actions.yaml`
- Dátum: 2027-01-02
- Kiadott commit: `f9b6602` (`20270102T200814Z-f9b6602` a `teszt.tipsterino.hu`-n; előzmény: `1f3c9aa`)
- Célkörnyezet: `teszt.tipsterino.hu` (éles érintetlen)
- Fókusz: Szelvény és leadott nyitott szelvény újrahasznosítása baráti kihívásra, gép elleni játékra és vissza a szelvényre

## Scope

A szerkesztett szelvényről (`BetSlipForm`) és a leadott, még nyitott tippeket tartalmazó szelvények részletező oldaláról (`TicketScreen`) a felhasználó egyetlen érintéssel továbbviheti a még fogadható tippjeit baráti kihívásba, választott meccses „Győzd le a gépet” játékba, illetve leadott szelvényről friss oddsokkal vissza a szelvényre.

## Változások

- `app/lib/src/features/bets/presentation/state/bet_slip_provider.dart`: `addPicks` metódus a meglévő tippek megtartásához és a nyitott tippek összefésüléséhez (`maxPicks` limittel).
- `app/lib/src/features/bets/presentation/widgets/bet_slip_form.dart`: rugalmas „Kihívok vele egy barátot” + új „Győzd le a gépet ezzel” gomb.
- `app/lib/src/features/bets/presentation/screens/ticket_screen.dart`: `_TicketReuseCard` nyitott, még fogadható tippekkel rendelkező leadott szelvényeken („Újra a szelvényre” összefésül és a `/matches` oldalra visz).
- `app/lib/src/features/challenges/presentation/widgets/tip_chooser.dart`, `challenge_friend_screen.dart`, `new_challenge_screen.dart`: `fromTicketId` előtöltés + `challenge_max_matches` limit kezelése és tájékoztató üzenet.
- `app/lib/src/features/machine/presentation/screens/new_machine_game_screen.dart`: `fromSlip` és `fromTicketId` támogatás + napi limit védelem.
- `app/lib/src/app/router/app_router.dart`: `from` és `ticket` query paraméterek bekötése.
- `app/lib/l10n/app_hu.arb`, `app/lib/l10n/app_en.arb` + generált `app_localizations*.dart`.
- `app/test/widget/ticket_reuse_test.dart`, `app/test/widget/challenges_test.dart`.
- `docs/core_logic/challenges.md`, `docs/core_logic/machine.md`.

## Verifikáció

- `./scripts/verify.sh --report codex/reports/ticket_reuse_actions.md`: **PASS** (`check.sh` exit code `0`, 884/884 teszt zöld).
- GitHub Actions `CI` (`53334417756`, `53350426100`): **PASS**; `CI - DB` (`53334417691`, `53350426208`): **PASS**.
- Staging kiadás: `TIPSTERINO_HOST=alterward-new ./scripts/vps_release.sh teszt` → `20270102T200814Z-f9b6602`, `https://teszt.tipsterino.hu/version.json` → `f9b6602`, `teszt` HTTP `200`, `alterward.com` HTTP `200`.
- Élő Playwright ellenőrzés a `teszt.tipsterino.hu`-n (`teszt_medve`, egyetlen tartós sessionben, `390×790` mobil + `1280×760` asztali nézet):
  - 1 tippes szerkesztett szelvényen is megjelenik a `Kihívok vele egy barátot` és a `Győzd le a gépet ezzel` gomb.
  - `Győzd le a gépet ezzel` szelvényről megnyitja a `/machine/new?from=slip` oldalt előre kitöltött tippekkel, visszalépve a szelvény érintetlen.
  - Leadott nyitott szelvényen (`2fc4bb13-b551-4a97-b4ce-35549bac9ab4`, `aa1fc0e3-446e-49bf-9952-9ab84138c64e`) megjelenik a `Használd fel máshol is` kártya mindhárom gombbal (`Kihívok vele egy barátot`, `Győzd le a gépet ezzel`, `Újra a szelvényre`).
  - Leadott szelvényről barát (`teszt_cica`) kiválasztása után a `TipChooser` előre kijelöli a szelvény nyitott tippjeit.
  - `Újra a szelvényre` megtartja a szelvényen már meglévő tippet (`1 tipp · 1,67`), összefésüli a leadott szelvény nyitott tippjével (`2 tipp · 2,92`), és a **Meccsek** oldalra (`/matches`) irányít vissza, ahol mobilon és asztali nézetben is azonnal folytatható a válogatás.
  - Asztali oldalsó szelvény-panel (`1280×760`) és leadott szelvény nézet overflow-mentes; konzol-/layout-hiba: `0` (`ERRORS: NONE`).

## DoD → Evidence Matrix

| Pont | Bizonyíték |
| --- | --- |
| Rugalmas szelvény-újrahasznosítás (barát + gép) | `bet_slip_form.dart`, `ticket_reuse_test.dart`, `01_slip_mobile_1pick.png`, `02_machine_from_slip.png`, `06_slip_desktop.png` |
| Leadott nyitott szelvény újrahasznosítása (barát + gép + vissza a szelvényre) | `ticket_screen.dart`, `tip_chooser.dart`, `ticket_reuse_test.dart`, `03_ticket_reuse_mobile.png`, `04b_challenge_tip_chooser.png`, `05_reloaded_slip_mobile.png`, `07_ticket_reuse_desktop.png` |
| Lezárt szelvényen / lezárt meccseknél elrejtve, napi gép-limit kezelve | `ticket_screen.dart`, `new_machine_game_screen.dart`, `ticket_reuse_test.dart` |
| Repo gate, CI és tesztoldali élő ellenőrzés | `verify.sh` PASS (884/884), `CI` (`53334417756`) PASS, `CI - DB` (`53334417691`) PASS, `20270102T192136Z-1f3c9aa` PASS |

## Advisory notes

- Az éles környezet (`tipsterino.hu`) érintetlen maradt (kérésre csak `teszt` kiadás történt).

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2027-01-02T20:56:31+01:00 → 2027-01-02T21:00:45+01:00 (254s)
- parancs: `./scripts/check.sh`
- log: `/home/muszy/projects/tipsterino-vps/codex/reports/ticket_reuse_actions.verify.log`
- git: `main@c26af92`
- módosított fájlok (git status): 4

**git diff --stat**

```text
 .../bets/presentation/screens/ticket_screen.dart   |    8 +-
 .../bets/presentation/state/bet_slip_provider.dart |   25 +-
 app/test/widget/ticket_reuse_test.dart             |   78 +-
 codex/reports/ticket_reuse_actions.verify.log      | 1838 ++++++++++----------
 4 files changed, 984 insertions(+), 965 deletions(-)
```

**git status --porcelain (preview)**

```text
 M app/lib/src/features/bets/presentation/screens/ticket_screen.dart
 M app/lib/src/features/bets/presentation/state/bet_slip_provider.dart
 M app/test/widget/ticket_reuse_test.dart
 M codex/reports/ticket_reuse_actions.verify.log
```

<!-- AUTO_VERIFY_END -->
