// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hungarian (`hu`).
class AppLocalizationsHu extends AppLocalizations {
  AppLocalizationsHu([String locale = 'hu']) : super(locale);

  @override
  String get appTitle => 'Tipsterino';

  @override
  String get loginTitle => 'Bejelentkezés';

  @override
  String get loginSubtitle => 'Lépj be a Tipsterino-fiókodba.';

  @override
  String get registerTitle => 'Regisztráció';

  @override
  String get registerSubtitle => 'Hozz létre egy Tipsterino-fiókot.';

  @override
  String get emailLabel => 'E-mail-cím';

  @override
  String get passwordLabel => 'Jelszó';

  @override
  String get passwordRepeatLabel => 'Jelszó megerősítése';

  @override
  String get enterPasswordError => 'Add meg a jelszót';

  @override
  String get invalidEmailError => 'Érvényes e-mail-címet adj meg';

  @override
  String get passwordMismatchError => 'A jelszavak nem egyeznek';

  @override
  String get logInButton => 'Bejelentkezés';

  @override
  String get registerButton => 'Regisztráció';

  @override
  String get dontHaveAccountPrompt => 'Nincs még fiókod? Regisztrálj';

  @override
  String get alreadyHaveAccount => 'Már van fiókod? Jelentkezz be';

  @override
  String get offlineNotice => 'A Supabase nincs konfigurálva';

  @override
  String get offlineDescription => 'Állítsd be a SUPABASE_URL és SUPABASE_ANON_KEY define-okat `--dart-define` segítségével az autentikációhoz.';

  @override
  String get service_unavailable => 'A szolgáltatás most nem érhető el. Próbáld újra később.';

  @override
  String get authGenericError => 'Nem sikerült belépni. Próbáld újra!';

  @override
  String get auth_error_invalid_credentials => 'Hibás e-mail-cím vagy jelszó.';

  @override
  String get auth_error_email_not_confirmed => 'Előbb erősítsd meg az e-mail-címed a kapott levélben.';

  @override
  String get auth_error_try_later => 'Túl sok próbálkozás. Próbáld újra később.';

  @override
  String get auth_error_connection => 'Nem sikerült kapcsolódni. Ellenőrizd az internetet, és próbáld újra.';

  @override
  String get auth_password_show => 'Jelszó megjelenítése';

  @override
  String get auth_password_hide => 'Jelszó elrejtése';

  @override
  String get auth_forgot_password_link => 'Elfelejtett jelszó';

  @override
  String get auth_forgot_password_title => 'Új jelszó kérése';

  @override
  String get auth_forgot_password_body => 'Add meg az e-mail-címed, és küldünk egy linket az új jelszó beállításához.';

  @override
  String get auth_forgot_password_send => 'Link küldése';

  @override
  String auth_forgot_password_send_again(int seconds) {
    return 'Újraküldés $seconds mp múlva';
  }

  @override
  String get auth_forgot_password_sent => 'Ha van fiók ezzel a címmel, elküldtük a linket.';

  @override
  String get auth_forgot_password_sent_app => 'Ha van fiók ezzel a címmel, elküldtük a linket. Ugyanitt nyisd meg, ezen az eszközön, mert máshol nem működik.';

  @override
  String get auth_reset_password_title => 'Új jelszó';

  @override
  String get auth_reset_password_body => 'Adj meg egy új jelszót a fiókodhoz.';

  @override
  String get auth_reset_password_new_label => 'Új jelszó';

  @override
  String get auth_reset_password_save => 'Jelszó mentése';

  @override
  String get auth_reset_password_saved => 'Az új jelszavad él, be vagy jelentkezve.';

  @override
  String get auth_reset_password_same => 'Az új jelszó nem lehet azonos a régivel.';

  @override
  String get auth_reset_password_weak => 'Ez a jelszó túl gyenge. Válassz másikat.';

  @override
  String get auth_reset_password_link_expired => 'A link lejárt, vagy már felhasználták. Ha az appban kérted, azon az eszközön nyisd meg, amelyiken kérted.';

  @override
  String get auth_reset_password_request_new => 'Új link kérése';

  @override
  String get common_retry => 'Újra';

  @override
  String get common_cancel => 'Mégse';

  @override
  String get registerSuccess => 'Fiókod elkészült! Ellenőrizd az emailed.';

  @override
  String get homeTab => 'Kezdőlap';

  @override
  String get settingsTab => 'Beállítások';

  @override
  String get settings_language => 'Nyelv';

  @override
  String get settings_language_system => 'Az eszköz nyelve';

  @override
  String get settings_theme => 'Világos vagy sötét mód';

  @override
  String get settings_theme_system => 'Az eszköz beállítása';

  @override
  String get settings_theme_light => 'Világos';

  @override
  String get settings_theme_dark => 'Sötét';

  @override
  String get settings_private_profile => 'Privát profil';

  @override
  String get settings_private_profile_info => 'A statisztikádat csak a barátaid látják.';

  @override
  String get settings_save_error => 'A mentés nem sikerült. Próbáld újra.';

  @override
  String get settings_terms => 'ÁSZF';

  @override
  String get settings_privacy => 'Adatkezelés';

  @override
  String get settings_contact => 'Kapcsolat';

  @override
  String get logoutLabel => 'Kijelentkezés';

  @override
  String get delete_account_title => 'Fiók törlése';

  @override
  String get delete_account_intro => 'A törlés végleges, nem vonható vissza. Ez történik:';

  @override
  String get delete_account_effect_data => 'Törlődik a profilod, az egyenleged, a barátaid és az üzeneteid.';

  @override
  String get delete_account_effect_tickets => 'A nyitott szelvényeid megszűnnek, a tét nem jár vissza.';

  @override
  String get delete_account_effect_nickname => 'A felhasználóneved felszabadul, más is regisztrálhat vele.';

  @override
  String get delete_account_password => 'A törléshez add meg a jelszavad';

  @override
  String get delete_account_confirm_title => 'Biztosan törlöd a fiókod?';

  @override
  String get delete_account_confirm_body => 'Ezután nem tudjuk visszaállítani.';

  @override
  String get delete_account_confirm => 'Végleges törlés';

  @override
  String get delete_account_wrong_password => 'Hibás jelszó, a fiók nem törlődött.';

  @override
  String get delete_account_failed => 'A törlés nem sikerült. Ellenőrizd a kapcsolatot, és próbáld újra.';

  @override
  String get delete_account_done => 'A fiókod törlődött.';

  @override
  String get common_next => 'Tovább';

  @override
  String get common_back => 'Vissza';

  @override
  String get common_coming_next => 'Hamarosan elérhető';

  @override
  String get auth_signup_step_account => '1. lépés – Fiók';

  @override
  String get auth_signup_step_profile => '2. lépés – Profil';

  @override
  String get auth_signup_step_consent => '3. lépés – Jóváhagyás';

  @override
  String get auth_password_rule_min_length => 'Legalább 8 karakter';

  @override
  String get auth_password_rule_uppercase => 'Legalább 1 nagybetű';

  @override
  String get auth_password_rule_lowercase => 'Legalább 1 kisbetű';

  @override
  String get auth_password_rule_special => 'Legalább 1 speciális karakter';

  @override
  String get common_done => 'Kész';

  @override
  String get auth_nickname_label => 'Felhasználónév';

  @override
  String get auth_nickname_help => '3-20 karakter, kisbetű, szám, pont vagy aláhúzás.';

  @override
  String get auth_nickname_too_short => 'Adj meg legalább 3 karaktert.';

  @override
  String get auth_nickname_checking => 'Foglaltság ellenőrzése...';

  @override
  String get auth_nickname_available => 'A felhasználónév szabad';

  @override
  String get auth_nickname_unavailable => 'A felhasználónév foglalt';

  @override
  String get auth_nickname_error => 'Nem sikerült ellenőrizni a felhasználónevet';

  @override
  String get auth_avatar_label => 'Avatar';

  @override
  String get auth_consent_title => 'Hozzájárulás';

  @override
  String get auth_consent_terms_label => 'Elfogadom az ÁSZF-et';

  @override
  String get auth_consent_privacy_label => 'Elfogadom az Adatkezelési tájékoztatót';

  @override
  String get auth_consent_adult_label => 'Elmúltam 18 éves';

  @override
  String get auth_consent_open => 'Megnyitás';

  @override
  String get auth_signup_submit => 'Fiók létrehozása';

  @override
  String get auth_signup_submit_loading => 'Fiók létrehozása...';

  @override
  String get auth_signup_submit_error => 'Nem sikerült a fiók létrehozása';

  @override
  String get auth_verify_pending_title => 'Nézd meg a leveleidet';

  @override
  String auth_verify_pending_body(Object email) {
    return 'Küldtünk egy megerősítő linket erre az e-mail-címre: $email. Kérjük, erősítsd meg a folytatáshoz.';
  }

  @override
  String get auth_verify_pending_back_to_login => 'Vissza a bejelentkezéshez';

  @override
  String get auth_verify_pending_resend => 'Újraküldés';

  @override
  String get auth_verify_pending_resend_sent => 'Ha ez a cím még megerősítésre vár, elküldtük a levelet.';

  @override
  String auth_verify_pending_resend_cooldown(Object seconds) {
    return 'Újraküldés $seconds mp múlva';
  }

  @override
  String get auth_verify_request_title => 'Új megerősítő levél';

  @override
  String get auth_verify_request_body => 'Add meg az e-mail-címet, amellyel regisztráltál, és küldünk egy új linket.';

  @override
  String get auth_callback_title => 'E-mail-cím megerősítése';

  @override
  String get auth_callback_processing => 'Megerősítjük az e-mail-címedet…';

  @override
  String get auth_callback_success => 'Kész a fiókod, és ezen az eszközön már be is jelentkeztél. Ha máshol regisztráltál, ott az e-mail-címeddel és a jelszavaddal léphetsz be.';

  @override
  String get auth_callback_sign_in_needed => 'Kész a fiókod, az e-mail-címedet megerősítettük. Már be tudsz lépni.';

  @override
  String get auth_callback_continue => 'Folytatás';

  @override
  String get auth_callback_expired => 'Ez a link már nem használható: lejárt, vagy egyszer már megnyitották. Ha korábban megerősítetted a címedet, egyszerűen lépj be. Ha még nem, kérj új levelet.';

  @override
  String get auth_callback_error_generic => 'Ezzel a linkkel nem sikerült megerősíteni a címedet. Próbálj meg belépni, vagy kérj új levelet.';

  @override
  String get auth_callback_resend => 'Új levelet kérek';

  @override
  String get auth_callback_back_to_login => 'Vissza a bejelentkezéshez';

  @override
  String get betsTab => 'Szelvények';

  @override
  String get matchesTab => 'Meccsek';

  @override
  String get matches_refresh => 'Frissítés';

  @override
  String get matches_load_error => 'Nem sikerült betölteni a meccseket.';

  @override
  String get matches_empty => 'A következő 7 napban nincs meccs.';

  @override
  String get matches_empty_filtered => 'Nincs a szűrőknek megfelelő meccs.';

  @override
  String get matches_filter_all_days => 'Minden nap';

  @override
  String get matches_own_leagues => 'Bajnokságaim';

  @override
  String get matches_other_leagues => 'További bajnokságok';

  @override
  String get matches_extra => 'Pluszmeccsek';

  @override
  String matches_count(int count) {
    return '$count meccs';
  }

  @override
  String get leagues_title => 'Bajnokságok';

  @override
  String get leagues_search => 'Bajnokság vagy ország';

  @override
  String get leagues_search_empty => 'Nincs ilyen bajnokság.';

  @override
  String get leagues_no_matches => '7 napon belül nincs meccs';

  @override
  String leagues_add(String league) {
    return 'Felvétel a bajnokságaim közé: $league';
  }

  @override
  String leagues_remove(String league) {
    return 'Törlés a bajnokságaim közül: $league';
  }

  @override
  String league_country(String code) {
    String _temp0 = intl.Intl.selectLogic(
      code,
      {
        'HU': 'Magyarország',
        'EU': 'Európa',
        'GB_ENG': 'Anglia',
        'GB_SCT': 'Skócia',
        'ES': 'Spanyolország',
        'IT': 'Olaszország',
        'DE': 'Németország',
        'FR': 'Franciaország',
        'NL': 'Hollandia',
        'PT': 'Portugália',
        'TR': 'Törökország',
        'BE': 'Belgium',
        'AU': 'Ausztrália',
        'NO': 'Norvégia',
        'SE': 'Svédország',
        'BR': 'Brazília',
        'US': 'USA',
        'AT': 'Ausztria',
        'CH': 'Svájc',
        'DK': 'Dánia',
        'GR': 'Görögország',
        'RO': 'Románia',
        'HR': 'Horvátország',
        'SA': 'Szaúd-Arábia',
        'MX': 'Mexikó',
        'AR': 'Argentína',
        'other': '',
      },
    );
    return '$_temp0';
  }

  @override
  String get admin_tab_leagues => 'Bajnokságok';

  @override
  String get admin_league_on_info => 'A meccsei fél órán belül megjelennek. Ha a forrásban nincs hozzájuk odds, nem lehet rájuk fogadni, ezért később nézd meg itt.';

  @override
  String get admin_league_off_info => 'A meccsei eltűnnek a listából. A már leadott szelvények eredményét ezután is lekérjük.';

  @override
  String get admin_league_reserve_info => 'Csak akkor kerülnek ki a meccsei, ha a következő 3 nap valamelyikén kevés a meccs. A küszöböt a Beállítások fülön a fill_days_below adja meg. Ami egyszer kikerült, a kezdésig marad.';

  @override
  String get admin_league_on => 'Bekapcsolva';

  @override
  String get admin_league_reserve => 'Tartalék';

  @override
  String get admin_league_off => 'Kikapcsolva';

  @override
  String admin_league_odds(int matches, int withOdds) {
    return '$matches meccs 7 napon belül, $withOdds oddsszal';
  }

  @override
  String get matches_filter_clear => 'Szűrők törlése';

  @override
  String get matches_no_odds => 'Nincs odds';

  @override
  String get matches_odds_stale => 'Frissítésre vár';

  @override
  String matches_odds_updated(String time) {
    return 'Odds frissítve: $time';
  }

  @override
  String get matches_betting_closed => 'Fogadás lezárva';

  @override
  String get matches_market_note => 'Az eredmény a rendes játékidőre szól, hosszabbítás és tizenegyesek nélkül.';

  @override
  String bet_slip_summary(int count, String odds) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tipp',
      one: '1 tipp',
    );
    return '$_temp0 · össz-odds: $odds';
  }

  @override
  String get bet_slip_clear => 'Törlés';

  @override
  String get bet_slip_open => 'Szelvény';

  @override
  String get bet_slip_title => 'Szelvény';

  @override
  String get bet_slip_empty => 'Még üres a szelvényed. Válassz egy meccset, és tippelj!';

  @override
  String get bet_slip_to_matches => 'Meccsek megnyitása';

  @override
  String get bet_slip_remove => 'Tipp törlése';

  @override
  String bet_slip_full(int limit) {
    return 'Egy szelvényen legfeljebb $limit tipp lehet.';
  }

  @override
  String get bet_slip_locked => 'Még nem tudjuk, sikerült-e leadni az előző szelvényedet. Nyisd meg, és ellenőrizd!';

  @override
  String get bet_slip_tip_closed => 'A fogadás lezárult erre a meccsre.';

  @override
  String get bet_slip_tip_stale => 'Az odds frissítésre vár.';

  @override
  String bet_slip_tip_changed(String oldOdds, String newOdds) {
    return 'Az odds megváltozott: $oldOdds → $newOdds';
  }

  @override
  String get bet_slip_closed_notice => 'A leadáshoz előbb töröld a lezárt meccset!';

  @override
  String get bet_slip_stale_notice => 'Az egyik odds frissítésre vár. Próbáld újra később.';

  @override
  String get bet_slip_stake => 'Tét';

  @override
  String bet_slip_stake_range(String min, String max) {
    return 'A tét $min és $max TippCoin között lehet.';
  }

  @override
  String bet_slip_stake_no_profit(String stake) {
    return 'Ennél az oddsnál legalább $stake TippCoint tegyél fel, hogy nyerj is rajta.';
  }

  @override
  String get bet_slip_odds_too_low => 'Ezen az oddson a legnagyobb téttel sem nyernél. Válassz mellé még egy meccset!';

  @override
  String get bet_slip_stake_max => 'Max';

  @override
  String bet_slip_low_balance(String balance) {
    return 'Nincs elég TippCoinod. Az egyenleged: $balance.';
  }

  @override
  String get bet_slip_total_odds => 'Össz-odds';

  @override
  String get bet_slip_submit => 'Szelvény leadása';

  @override
  String get bet_slip_challenge => 'Kihívok vele egy barátot';

  @override
  String get bet_slip_machine => 'Győzd le a gépet ezzel';

  @override
  String get bet_slip_login_notice => 'A leadáshoz jelentkezz be. A tippjeid megmaradnak.';

  @override
  String get bet_slip_checking => 'Ellenőrizzük a szelvényt…';

  @override
  String get bet_slip_unconfirmed => 'Megszakadt a kapcsolat, és nem tudjuk, sikerült-e leadni a szelvényt. Ellenőrizd nyugodtan, nem adjuk le kétszer.';

  @override
  String get bet_slip_check_again => 'Ellenőrzöm újra';

  @override
  String get bet_slip_failed => 'A szelvény leadása nem sikerült. Próbáld újra.';

  @override
  String get odds_change_title => 'Megváltozott az odds';

  @override
  String get odds_change_accept => 'Elfogadom az új oddsot';

  @override
  String get odds_change_cancel => 'Mégse';

  @override
  String bet_pick_choice(String outcome) {
    return 'Tipp: $outcome';
  }

  @override
  String get bet_outcome_home => 'Hazai (1)';

  @override
  String get bet_outcome_draw => 'Döntetlen (X)';

  @override
  String get bet_outcome_away => 'Vendég (2)';

  @override
  String get tickets_tab_open => 'Nyitott';

  @override
  String get tickets_tab_settled => 'Lezárt';

  @override
  String get tickets_empty_open => 'Nincs nyitott szelvényed.';

  @override
  String get tickets_empty_settled => 'Még nincs lezárt szelvényed.';

  @override
  String get tickets_load_error => 'A szelvények betöltése nem sikerült.';

  @override
  String get tickets_guest_notice => 'Jelentkezz be, hogy lásd a szelvényeidet.';

  @override
  String get ticket_title => 'Szelvény részletei';

  @override
  String get ticket_load_error => 'A szelvény betöltése nem sikerült.';

  @override
  String get ticket_not_found => 'A szelvény nem található.';

  @override
  String ticket_tips_count(int count) {
    return '$count tipp';
  }

  @override
  String get ticket_expected_payout => 'Várható nyeremény';

  @override
  String get ticket_payout => 'Nyeremény';

  @override
  String get ticket_created_at => 'Leadva';

  @override
  String ticket_settled_at(String time) {
    return 'Lezárva: $time';
  }

  @override
  String ticket_id(String id) {
    return 'Azonosító: $id';
  }

  @override
  String ticket_tip_result(int home, int away) {
    return 'Végeredmény: $home–$away';
  }

  @override
  String get ticket_waiting_for_result => 'Eredményre vár';

  @override
  String ticket_starts_in_days(int days, int hours) {
    return 'Kezdésig $days nap $hours óra';
  }

  @override
  String ticket_starts_in_hours(int hours, int minutes) {
    return 'Kezdésig $hours óra $minutes perc';
  }

  @override
  String ticket_starts_in_minutes(int minutes) {
    return 'Kezdésig $minutes perc';
  }

  @override
  String get ticket_status_open => 'Nyitott';

  @override
  String get ticket_status_won => 'Nyert!';

  @override
  String get ticket_status_lost => 'Vesztett';

  @override
  String get ticket_status_refunded => 'Visszatérítve';

  @override
  String get ticket_status_unknown => 'Ismeretlen';

  @override
  String get ticket_reuse_title => 'Használd fel máshol is';

  @override
  String get ticket_reuse_subtitle => 'A még nyitott tippjeiddel kihívhatsz valakit, játszhatsz a gép ellen, vagy visszateheted őket a szelvényre.';

  @override
  String get ticket_reuse_to_slip => 'Újra a szelvényre';

  @override
  String get ticket_reuse_no_open_matches => 'Ebből a szelvényből már egyik meccsre sem lehet fogadni.';

  @override
  String get ticket_reuse_load_error => 'A meccsek betöltése nem sikerült. Próbáld újra.';

  @override
  String tip_chooser_prefill_trimmed(int max) {
    return 'Az első $max nyitott tippet hoztuk át, itt szabadon módosíthatod őket.';
  }

  @override
  String get tip_status_open => 'Nyitott';

  @override
  String get tip_status_won => 'Bejött';

  @override
  String get tip_status_lost => 'Nem jött be';

  @override
  String get tip_status_void => 'Érvénytelen';

  @override
  String get forumTab => 'Fórum';

  @override
  String get profileTab => 'Profil';

  @override
  String get profile_stats => 'Statisztika';

  @override
  String get profile_stats_empty => 'Az első lezárt szelvényed után jelenik meg.';

  @override
  String get profile_stats_empty_other => 'Még nincs lezárt szelvénye.';

  @override
  String get profile_stats_private => 'Ez a profil privát, a statisztikát csak a barátai látják.';

  @override
  String get profile_stat_settled => 'Lezárt szelvények';

  @override
  String get profile_stat_won => 'Nyert';

  @override
  String get profile_stat_lost => 'Vesztett';

  @override
  String get profile_stat_hit_rate => 'Találati arány';

  @override
  String get profile_stat_net => 'Nettó eredmény, TippCoin';

  @override
  String get profile_stat_biggest_win => 'Legnagyobb nyeremény, TippCoin';

  @override
  String get profile_stat_streak => 'Jelenlegi nyerő sorozat';

  @override
  String get profile_unavailable => 'A profil nem elérhető';

  @override
  String get profile_load_error => 'A profil betöltése nem sikerült.';

  @override
  String get guestInfoTitle => 'Vendégként vagy itt';

  @override
  String get guestInfoBody => 'Kóstolj bele a Tipsterinóba, mielőtt bejelentkezel vagy regisztrálsz.';

  @override
  String get guestInfoLoginCta => 'Bejelentkezés';

  @override
  String get guestInfoRegisterCta => 'Regisztráció';

  @override
  String get homeGuestLoginCta => 'Bejelentkezés';

  @override
  String get homeGuestRegisterCta => 'Regisztráció';

  @override
  String get home_guest_intro => 'Tippelj valódi meccsekre TippCoinnal, valódi pénz nélkül. Regisztrálj, és bónuszt adunk a kezdéshez!';

  @override
  String get home_imprint => 'Impresszum';

  @override
  String get home_open_tickets => 'Nyitott szelvények';

  @override
  String get home_last_result => 'Legutóbbi eredmény';

  @override
  String get home_today_matches => 'Mai meccsek';

  @override
  String get home_no_matches_today => 'Ma már nincs több meccs.';

  @override
  String get home_all_matches => 'Összes meccs';

  @override
  String get home_block_error => 'Ezt most nem sikerült betölteni.';

  @override
  String highlight_waiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'kihívás vár rád',
    );
    return '$_temp0';
  }

  @override
  String get highlight_team_score => 'csapatmeccs';

  @override
  String highlight_running(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'futó kihívás',
    );
    return '$_temp0';
  }

  @override
  String highlight_open_tips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'nyitott tipp',
    );
    return '$_temp0';
  }

  @override
  String get highlight_challenge_won => 'Kihívást nyertél';

  @override
  String get highlight_team_won => 'Nyert a csapatod';

  @override
  String get highlight_machine_won => 'Legyőzted a gépet';

  @override
  String get highlight_badge_earned => 'Új jelvényed van';

  @override
  String get highlight_ticket_won => 'TippCoin nyeremény';

  @override
  String get highlight_hit_streak => 'találat sorban';

  @override
  String get highlight_question_streak => 'jó napi válasz sorban';

  @override
  String get highlight_badge_near => 'a következő jelvényig';

  @override
  String get highlight_best_odds => 'legnagyobb eltalált odds';

  @override
  String highlight_hits(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'találat összesen',
    );
    return '$_temp0';
  }

  @override
  String highlight_challenge_wins(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'megnyert kihívás',
    );
    return '$_temp0';
  }

  @override
  String highlight_machine_wins(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'győzelem a gép ellen',
    );
    return '$_temp0';
  }

  @override
  String highlight_badges(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'megszerzett jelvény',
    );
    return '$_temp0';
  }

  @override
  String get highlight_do_machine => 'Hívd ki a gépet!';

  @override
  String get highlight_do_friend => 'Hívj meg egy barátot!';

  @override
  String get highlight_do_challenge => 'Hívd ki egy barátodat!';

  @override
  String get highlight_do_tip => 'Tippelj egy meccsre!';

  @override
  String get highlight_do_task => 'Nézd meg a feladatokat!';

  @override
  String highlight_level_near(int level) {
    return 'a $level. szintig';
  }

  @override
  String highlight_score(String mine, String theirs) {
    return '$mine – $theirs';
  }

  @override
  String highlight_missing(String count) {
    return 'Még $count';
  }

  @override
  String highlight_xp(String count) {
    return '$count XP';
  }

  @override
  String highlight_won(String count) {
    return '+$count';
  }

  @override
  String get settings_install => 'Ikon a kezdőképernyőre';

  @override
  String get settings_install_title => 'Így teheted ki';

  @override
  String get settings_install_done => 'Kész! Pár másodperc, és ott az ikon a kezdőképernyődön.';

  @override
  String get settings_install_in_app => 'Ez az oldal most egy másik appon belül nyílt meg, innen nem tehető ki. Nyisd meg a böngésződben!';

  @override
  String get settings_install_in_app_menu => 'Koppints a menüre a képernyő szélén.';

  @override
  String get settings_install_in_app_open => 'Válaszd a böngészőben való megnyitást. Ha nincs ilyen, másold ki a linket, és illeszd be a böngésződbe.';

  @override
  String get settings_install_android_menu => 'Nyisd meg a böngésző menüjét.';

  @override
  String get settings_install_android_add => 'Válaszd a „Hozzáadás a kezdőképernyőhöz” vagy a „Telepítés” pontot.';

  @override
  String get settings_install_page_menu => 'Koppints erre a címsor bal szélén. Ha nem látod, előbb koppints a címre.';

  @override
  String get settings_install_dots => 'Koppints erre a címsor mellett. Ha a Megosztás gombot látod, kezdd azzal.';

  @override
  String get settings_install_share => 'Válaszd a „Megosztás” pontot.';

  @override
  String get settings_install_share_bottom => 'Koppints a Megosztás gombra a képernyő alján.';

  @override
  String get settings_install_share_top => 'Koppints a Megosztás gombra a címsornál.';

  @override
  String get settings_install_share_other => 'Keresd meg a böngésző menüjében a Megosztást.';

  @override
  String get settings_install_ios_add => 'Válaszd a „Hozzáadás a Főképernyőhöz” pontot. Lejjebb vagy a lefelé mutató nyíl alatt találod.';

  @override
  String get settings_install_ios_confirm => 'Koppints a „Hozzáadás” gombra, és kész!';

  @override
  String get settings_install_ios_sign_in => 'Az ikonról megnyitva egyszer újra be kell jelentkezned.';

  @override
  String home_unread_events(int count) {
    return 'Értesítések, $count olvasatlan';
  }

  @override
  String get eventsInboxTitle => 'Értesítések';

  @override
  String get eventsEmptyTitle => 'Még nincs értesítésed';

  @override
  String get eventsEmptyBody => 'Itt szólunk, ha valaki kihív, vagy eldőlt egy meccsed.';

  @override
  String get eventsFilterAll => 'Mind';

  @override
  String get eventsFilterCredits => 'Jóváírások';

  @override
  String get eventsFilterTickets => 'Szelvények';

  @override
  String get eventsFilterSocial => 'Közösségi';

  @override
  String get eventsFilterSystem => 'Rendszer';

  @override
  String get eventsMarkAllReadTooltip => 'Mindet olvasottként jelöl';

  @override
  String get eventsMarkAllReadSuccess => 'Minden olvasottként jelölve';

  @override
  String eventsMarkAllReadPartial(Object failed, Object succeeded) {
    return '$succeeded olvasott, $failed sikertelen';
  }

  @override
  String get eventSignupBonusTitle => 'Regisztrációs bónusz';

  @override
  String eventSignupBonusBody(Object amount) {
    return '$amount TippCoint kaptál a regisztrációért.';
  }

  @override
  String get event_daily_bonus_title => 'Napi bónusz';

  @override
  String event_daily_bonus_body(Object amount) {
    return 'Megkaptad a napi bónuszt: +$amount TippCoin.';
  }

  @override
  String get daily_bonus_title => 'Napi bónusz';

  @override
  String get daily_bonus_body_available => 'Vedd fel a napi bónuszodat!';

  @override
  String daily_bonus_body_claimed(Object time) {
    return 'A mai bónuszt már felvetted. A következő: $time.';
  }

  @override
  String get daily_bonus_body_disabled => 'A napi bónusz jelenleg nem aktív.';

  @override
  String get daily_bonus_body_not_verified => 'A napi bónuszhoz előbb erősítsd meg az e-mail-címedet!';

  @override
  String get daily_bonus_body_profile_incomplete => 'A napi bónuszhoz előbb töltsd ki a profilodat!';

  @override
  String get daily_bonus_cta_claim => 'Felveszem';

  @override
  String get daily_bonus_cta_claimed => 'Felvetted';

  @override
  String daily_bonus_snackbar_granted(Object amount) {
    return 'Megkaptad a napi bónuszt: +$amount TippCoin!';
  }

  @override
  String get daily_bonus_body_not_configured => 'A napi bónusz most nem érhető el.';

  @override
  String get daily_bonus_body_rate_limited => 'Túl sokszor próbáltad. Várj egy kicsit, és próbáld újra!';

  @override
  String get daily_bonus_body_offline => 'Úgy tűnik, nincs internetkapcsolat. Próbáld újra.';

  @override
  String get daily_bonus_cta_retry => 'Újra';

  @override
  String daily_bonus_body_available_amount(Object amount) {
    return 'Vedd fel a mai $amount TippCoint!';
  }

  @override
  String get event_ticket_won_title => 'Nyert a szelvényed';

  @override
  String event_ticket_won_body(String amount) {
    return 'Megkaptad a nyereményedet: +$amount TippCoin.';
  }

  @override
  String get event_ticket_lost_title => 'Vesztett a szelvényed';

  @override
  String get event_ticket_lost_body => 'Koppints az eredményekért.';

  @override
  String get event_challenge_title => 'Kihívás';

  @override
  String event_challenge_body(String code, String xp) {
    String _temp0 = intl.Intl.selectLogic(
      code,
      {
        'invited': 'Egy barátod kihívott.',
        'accepted': 'Elfogadták a kihívásodat.',
        'declined': 'Elutasították a kihívásodat.',
        'expired': 'A kihívásodra nem jött időben válasz.',
        'won': 'Nyertél! +$xp XP',
        'lost': 'Az ellenfeled nyert.',
        'draw': 'Döntetlen lett.',
        'phrase': 'Az ellenfeled emojit küldött neked.',
        'other': 'Kihívás',
      },
    );
    return '$_temp0';
  }

  @override
  String get event_task_completed_title => 'Teljesített feladat';

  @override
  String event_task_completed_body(String title, String xp) {
    return '$title (+$xp XP)';
  }

  @override
  String get event_ticket_refunded_title => 'Visszakaptad a tétedet';

  @override
  String event_ticket_refunded_body(String amount) {
    return 'A szelvény minden tippje érvénytelen lett, ezért visszakaptad a tétet: +$amount TippCoin.';
  }

  @override
  String get event_adjustment_title => 'Egyenleg javítása';

  @override
  String event_adjustment_body(Object amount, Object reason) {
    return '$amount TippCoin. Indoklás: $reason';
  }

  @override
  String get wallet_balance_label => 'Egyenleg';

  @override
  String wallet_amount(Object amount) {
    return '$amount TippCoin';
  }

  @override
  String get wallet_balance_error => 'Az egyenleg betöltése nem sikerült.';

  @override
  String get wallet_retry => 'Újra';

  @override
  String get wallet_transactions_title => 'Mozgások';

  @override
  String get wallet_transactions_empty => 'Még nincs mozgás.';

  @override
  String get wallet_transactions_error => 'A mozgások betöltése nem sikerült.';

  @override
  String wallet_balance_after(Object balance) {
    return 'Egyenleg: $balance';
  }

  @override
  String get wallet_type_opening_balance => 'Nyitó egyenleg';

  @override
  String get wallet_type_signup_bonus => 'Regisztrációs bónusz';

  @override
  String get wallet_type_daily_bonus => 'Napi bónusz';

  @override
  String get wallet_type_stake => 'Tét';

  @override
  String get wallet_type_payout => 'Nyeremény';

  @override
  String get wallet_type_refund => 'Visszatérítés';

  @override
  String get wallet_type_adjustment => 'Javítás';

  @override
  String get wallet_type_unknown => 'Egyéb mozgás';

  @override
  String get chat_title => 'Chat';

  @override
  String get chat_message_hint => 'Írj üzenetet...';

  @override
  String get chat_empty_state => 'Még nincs üzenet';

  @override
  String get chat_sent => 'Elküldve';

  @override
  String get chat_read => 'Elolvasva';

  @override
  String teams_chat_read_by(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count csapattárs olvasta',
    );
    return '$_temp0';
  }

  @override
  String get chat_error_empty => 'Üres üzenet nem küldhető.';

  @override
  String get chat_error_too_long => 'Az üzenet túl hosszú (max 2000 karakter).';

  @override
  String get chat_error_not_friends => 'Már nem vagytok barátok.';

  @override
  String get chat_error_generic => 'Az üzenetet nem sikerült elküldeni. Próbáld újra!';

  @override
  String get friends_title => 'Barátok';

  @override
  String get friends_search_placeholder => 'Keresés felhasználónév alapján...';

  @override
  String get friends_search_clear => 'Keresés törlése';

  @override
  String get friends_search_no_results => 'Nincs találat';

  @override
  String get friends_search_title => 'Már játszik?';

  @override
  String get friends_search_intro => 'Keress rá a felhasználónevére, és jelöld barátnak!';

  @override
  String get friends_add => 'Jelölöm';

  @override
  String get friends_section_friends => 'Barátok';

  @override
  String get friends_empty_state => 'Keress rá valakire fent a felhasználóneve alapján, vagy küldj neki meghívólinket!';

  @override
  String get friends_requests_title => 'Bejövő kérések';

  @override
  String get friends_request_subtitle => 'barátkozni szeretne';

  @override
  String get friends_send_request => 'Barátkérés küldése';

  @override
  String get friends_accept => 'Elfogadás';

  @override
  String get friends_decline => 'Elutasítás';

  @override
  String get friends_open_chat => 'Chat megnyitása';

  @override
  String get friends_open_profile => 'Profil megnyitása';

  @override
  String get friends_answer_request => 'Koppints, és válaszolj rá.';

  @override
  String get friends_remove => 'Barát eltávolítása';

  @override
  String get friends_remove_confirm_title => 'Barát eltávolítása?';

  @override
  String friends_remove_confirm_message(Object nickname) {
    return 'Biztosan eltávolítod $nickname játékost a barátaid közül?';
  }

  @override
  String get friends_remove_confirm_yes => 'Eltávolítás';

  @override
  String get friends_remove_confirm_no => 'Mégse';

  @override
  String get friends_request_sent => 'Barátkérés elküldve';

  @override
  String get friends_accept_success => 'Barátkérés elfogadva';

  @override
  String get friends_decline_success => 'Barátkérés elutasítva';

  @override
  String get friends_remove_success => 'Barát eltávolítva';

  @override
  String get friends_remove_error => 'Nem sikerült törölni a barátaid közül';

  @override
  String get friends_request_error => 'Nem sikerült. Próbáld újra!';

  @override
  String get friends_status_friend => 'Barát';

  @override
  String get friends_status_request_sent => 'Kérés elküldve';

  @override
  String get friends_status_request_received => 'Kérés érkezett';

  @override
  String get friends_error_self => 'Nem barátkozhatsz saját magaddal.';

  @override
  String get friends_error_already_friends => 'Már barátok vagytok.';

  @override
  String get friends_error_request_exists => 'Már küldtél kérést ennek a játékosnak.';

  @override
  String get friends_error_incoming_exists => 'Ez a játékos már küldött neked kérést.';

  @override
  String get friends_error_request_missing => 'Ez a barátkérés már nem él.';

  @override
  String get friends_error_not_pending => 'Erre a barátkérésre már érkezett válasz.';

  @override
  String get friends_error_not_found => 'Már nem vagytok barátok.';

  @override
  String get friends_error_search_limited => 'Most túl sokat kerestél. Próbáld újra egy óra múlva!';

  @override
  String get friends_error_generic => 'Valami hiba történt. Próbáld újra.';

  @override
  String get friends_withdraw_request => 'Kérés visszavonása';

  @override
  String get friends_withdraw_success => 'Kérés visszavonva';

  @override
  String friends_unread(int count) {
    return '$count olvasatlan üzenet';
  }

  @override
  String notice_message(String nickname) {
    return '$nickname üzenetet küldött.';
  }

  @override
  String notice_friend_request(String nickname) {
    return '$nickname barátnak jelölt.';
  }

  @override
  String get event_new_player_title => 'Új játékos';

  @override
  String event_new_player_body(String nickname) {
    return '$nickname regisztrált.';
  }

  @override
  String get notice_close => 'Bezárás';

  @override
  String get update_available => 'Frissült a pálya! Töltsd újra, és játssz tovább.';

  @override
  String get update_reload => 'Újratöltöm';

  @override
  String get safety_menu => 'További műveletek';

  @override
  String get safety_block => 'Letiltás';

  @override
  String safety_block_title(String nickname) {
    return 'Letiltod $nickname játékost?';
  }

  @override
  String get safety_block_body => 'A barátságotok megszűnik, nem írhattok egymásnak, és nem látjátok egymás profilját. A letiltásról nem kap értesítést.';

  @override
  String get safety_block_done => 'Játékos letiltva';

  @override
  String get safety_unblock => 'Tiltás feloldása';

  @override
  String get safety_unblock_done => 'Tiltás feloldva';

  @override
  String get safety_blocked_users => 'Letiltott játékosok';

  @override
  String get safety_blocked_empty => 'Senkit sem tiltottál le.';

  @override
  String get safety_error => 'A művelet nem sikerült. Próbáld újra.';

  @override
  String get safety_report_profile => 'Profil jelentése';

  @override
  String get safety_report_message => 'Üzenet jelentése';

  @override
  String get safety_report_message_info => 'A moderátor csak ezt az üzenetet látja, a beszélgetést nem.';

  @override
  String get safety_report_reason_spam => 'Spam';

  @override
  String get safety_report_reason_offensive => 'Bántó tartalom';

  @override
  String get safety_report_reason_off_topic => 'Nem ide tartozik';

  @override
  String get safety_report_reason_other => 'Egyéb';

  @override
  String get safety_report_note => 'Megjegyzés';

  @override
  String get safety_report_note_required => 'Írd le, mi a gond.';

  @override
  String get safety_report_send => 'Jelentés küldése';

  @override
  String get safety_report_done => 'Köszönjük, a jelentést megkaptuk.';

  @override
  String get safety_report_duplicate => 'Ezt már jelentetted.';

  @override
  String get safety_report_rate_limited => 'Túl sok jelentést küldtél. Próbáld újra egy óra múlva.';

  @override
  String get unknown_error_try_again => 'Hiba történt. Próbáld újra.';

  @override
  String get events_screen_refresh => 'Újra';

  @override
  String get settings_look => 'Kinézet';

  @override
  String get look_stickers => 'Matricás';

  @override
  String get look_stands => 'Lelátó';

  @override
  String get avatar_monogram => 'Monogram';

  @override
  String get avatar_fox => 'Róka';

  @override
  String get avatar_bear => 'Medve';

  @override
  String get avatar_owl => 'Bagoly';

  @override
  String get avatar_frog => 'Béka';

  @override
  String get avatar_bunny => 'Nyuszi';

  @override
  String get avatar_cat => 'Cica';

  @override
  String get avatar_fan_orange => 'Narancs sapkás szurkoló';

  @override
  String get avatar_fan_blue => 'Kék sapkás szurkoló';

  @override
  String get avatar_fan_yellow => 'Sárga sapkás szurkoló';

  @override
  String get avatar_fan_green => 'Zöld mezes szurkoló';

  @override
  String get avatar_fan_pink => 'Rózsaszín sapkás szurkoló';

  @override
  String get avatar_fan_purple => 'Lila sapkás szurkoló';

  @override
  String get leaderboardTab => 'Ranglista';

  @override
  String get playTab => 'Játék';

  @override
  String get play_guest_notice => 'Jelentkezz be, és játssz a barátaiddal vagy a gép ellen!';

  @override
  String get play_challenges_hint => 'Hívd ki egy barátodat!';

  @override
  String get play_machine_hint => 'Hetente új forduló, TippCoin nélkül.';

  @override
  String get play_team_hint => 'Tippeljetek együtt más csapatok ellen!';

  @override
  String get play_leaderboard_hint => 'Heti, havi és összesített helyezések';

  @override
  String play_challenges_open(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nyitott kihívás',
    );
    return '$_temp0';
  }

  @override
  String get play_tip => 'Tippelek';

  @override
  String get play_look => 'Megnézem';

  @override
  String get play_waiting => 'Rád vár';

  @override
  String get play_running => 'Folyamatban';

  @override
  String get play_results => 'Friss eredmények';

  @override
  String get play_new => 'Új játék';

  @override
  String get play_new_friend => 'Barát ellen';

  @override
  String get play_new_friend_hint => 'Válassz néhány meccset!';

  @override
  String get play_new_friend_used => 'Mára elfogytak a kihívásaid. Holnap újra indíthatsz!';

  @override
  String get play_new_machine => 'Gép ellen';

  @override
  String get play_new_machine_hint => 'A te meccseiddel, tét nélkül';

  @override
  String get play_team_and_results => 'Csapat és eredmények';

  @override
  String get play_results_title => 'Eredmények';

  @override
  String get play_closed => 'Lezárt játékok';

  @override
  String get play_closed_hint => 'Minden befejezett játékod egy helyen';

  @override
  String get play_closed_empty => 'Még nincs lezárt játékod.';

  @override
  String get play_chat => 'Chat';

  @override
  String get play_machine_week => 'Heti gépcsata';

  @override
  String play_challenged(String name) {
    return '$name kihívott!';
  }

  @override
  String get play_robot_1 => 'Úgyis én nyerek!';

  @override
  String get play_robot_2 => 'Na, kiállsz ellenem?';

  @override
  String get play_robot_3 => 'Ma jó napom van!';

  @override
  String get play_robot_tomorrow => 'Holnap folytatjuk!';

  @override
  String get machine_says_lost => 'Ezt még visszakapod!';

  @override
  String get machine_says_won => 'Ugye megmondtam?';

  @override
  String get machine_says_draw => 'Legközelebb eldöntjük!';

  @override
  String get tasks_kind_shared => 'Közös heti feladat';

  @override
  String play_place(String place) {
    return 'Ezen a héten a $place. helyen állsz';
  }

  @override
  String get leaderboard_week => 'Heti';

  @override
  String get leaderboard_month => 'Havi';

  @override
  String get leaderboard_all => 'Örök';

  @override
  String get leaderboard_everyone => 'Mindenki';

  @override
  String get leaderboard_friends => 'Barátok';

  @override
  String leaderboard_rules(int count) {
    return 'A nyert és vesztett szelvényeid összesített eredménye számít, TippCoinban. A helyezéshez legalább $count ilyen szelvény kell.';
  }

  @override
  String leaderboard_ends(String time) {
    return 'Vége: $time.';
  }

  @override
  String leaderboard_tickets(int count) {
    return '$count szelvény';
  }

  @override
  String leaderboard_hit_rate(String rate) {
    return '$rate találat';
  }

  @override
  String leaderboard_me(String nickname) {
    return '$nickname (te)';
  }

  @override
  String leaderboard_missing(int count) {
    return 'Még $count lezárt szelvény kell a helyezéshez.';
  }

  @override
  String get leaderboard_empty => 'Ebben az időszakban még senkinek nincs helyezése. Lehetsz te az első!';

  @override
  String get leaderboard_no_friends => 'Jelöld be a barátaidat, és itt látod majd, ki tippel jobban.';

  @override
  String get leaderboard_load_error => 'A ranglistát nem sikerült betölteni.';

  @override
  String get home_leaderboard => 'Heti ranglista';

  @override
  String get home_leaderboard_all => 'Teljes lista';

  @override
  String get first_steps_title => 'Első lépések';

  @override
  String get first_steps_hide => 'Elrejtés';

  @override
  String get tasks_title => 'Feladatok';

  @override
  String get tasks_all => 'Összes';

  @override
  String get tasks_day => 'Mai feladatok';

  @override
  String get tasks_week => 'Heti feladatok';

  @override
  String get tasks_kind_day => 'Mai feladat';

  @override
  String get tasks_kind_week => 'Heti feladat';

  @override
  String tasks_progress(int done, int target) {
    return '$done / $target megvan';
  }

  @override
  String get tasks_completed => 'Teljesítve';

  @override
  String tasks_level(int level) {
    return '$level. szint';
  }

  @override
  String get level_title_substitute => 'Cserejátékos';

  @override
  String get level_title_starter => 'Kezdőjátékos';

  @override
  String get level_title_captain => 'Csapatkapitány';

  @override
  String get level_title_playmaker => 'Irányító';

  @override
  String get level_title_international => 'Válogatott';

  @override
  String get level_title_club_legend => 'Klublegenda';

  @override
  String get level_title_hall_of_fame => 'Örökös tag';

  @override
  String level_title_stage(String title, int stage) {
    return '$title $stage.';
  }

  @override
  String level_reward_frame(String title) {
    return 'Keret és cím: $title';
  }

  @override
  String level_reward_color(String color) {
    return 'Keretszín: $color';
  }

  @override
  String level_reward_reaction(String name) {
    return 'Új reakció: $name';
  }

  @override
  String level_reward_pin(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Már $count jelvényt tűzhetsz ki',
      one: 'Kitűzhetsz egy jelvényt',
    );
    return '$_temp0';
  }

  @override
  String level_color(String color) {
    String _temp0 = intl.Intl.selectLogic(
      color,
      {
        'blue': 'kék',
        'orange': 'narancs',
        'purple': 'lila',
        'red': 'piros',
        'teal': 'türkiz',
        'pink': 'rózsaszín',
        'silver': 'ezüst',
        'lime': 'lime',
        'gold': 'arany',
        'rainbow': 'szivárvány',
        'other': 'más',
      },
    );
    return '$_temp0';
  }

  @override
  String get level_rewards_endless => 'A szinteknek nincs vége. Az utolsó keretre rákerül a szinted, a címed pedig tízszintenként új sorszámot kap.';

  @override
  String get look_avatar => 'Avatar';

  @override
  String get look_frame => 'Keret';

  @override
  String get look_title => 'Cím';

  @override
  String get look_color => 'Keretszín';

  @override
  String get look_none => 'Nincs';

  @override
  String get look_color_page => 'az oldal színe';

  @override
  String get event_level_up_title => 'Szintet léptél';

  @override
  String event_level_up_body(int level) {
    return 'Elérted a $level. szintet. A jutalmadat a profilodon találod.';
  }

  @override
  String get feed_reaction_target => 'Telitalálat';

  @override
  String get feed_reaction_goal => 'Gól';

  @override
  String get feed_reaction_gloves => 'Szép védés';

  @override
  String get feed_reaction_party => 'Ünneplés';

  @override
  String get feed_reaction_crown => 'Király';

  @override
  String get feed_reaction_rocket => 'Szárnyalsz';

  @override
  String get feed_reaction_hundred => 'Százas';

  @override
  String get feed_reaction_goat => 'Minden idők legjobbja';

  @override
  String get feed_reaction_trophy => 'Kupát érdemel';

  @override
  String get feed_reaction_unicorn => 'Ritka, mint az egyszarvú';

  @override
  String profile_xp_to_level(String xp, int level, String article) {
    String _temp0 = intl.Intl.selectLogic(
      article,
      {
        'vowel': 'az',
        'other': 'a',
      },
    );
    return 'Még $xp XP $_temp0 $level. szintig';
  }

  @override
  String profile_level_reached(int level, String article) {
    String _temp0 = intl.Intl.selectLogic(
      article,
      {
        'vowel': 'az',
        'other': 'a',
      },
    );
    return 'Megvan $_temp0 $level. szint!';
  }

  @override
  String profile_goal(int level) {
    return 'Gól! $level. szint';
  }

  @override
  String get level_rewards_title => 'Szintjutalmak';

  @override
  String get level_rewards_info => 'Amit elértél, azt a profilodon viselheted. Mások is látják, például a ranglistán.';

  @override
  String get level_rewards_reached => 'Megvan';

  @override
  String level_rewards_next(int level, String title) {
    return 'Következő jutalom ($level. szint): $title';
  }

  @override
  String tasks_xp(String xp) {
    return '$xp XP';
  }

  @override
  String tasks_next_level(String xp) {
    return 'Még $xp XP a következő szintig';
  }

  @override
  String get tasks_xp_note => 'Az XP a feladatokért jár. Nem költhető el, és a ranglistába sem számít bele.';

  @override
  String get tasks_none => 'Most nincs feladat. Holnap újak indulnak.';

  @override
  String get tasks_all_done => 'Minden feladatod kész. Holnap újak indulnak.';

  @override
  String get tasks_none_left_today => 'Mára nincs több teendőd. Holnap új feladatok indulnak.';

  @override
  String get tasks_closed_today => 'Mára lezárult';

  @override
  String get tasks_load_error => 'A feladatokat nem sikerült betölteni.';

  @override
  String tasks_days_left(int count) {
    return 'még $count nap';
  }

  @override
  String tasks_hours_left(int count) {
    return 'még $count óra';
  }

  @override
  String tasks_minutes_left(int count) {
    return 'még $count perc';
  }

  @override
  String get challenges_title => 'Kihívások';

  @override
  String get challenges_one => 'Kihívás';

  @override
  String get challenges_new => 'Új kihívás';

  @override
  String get challenges_start => 'Kihívom';

  @override
  String get challenges_rematch => 'Visszavágó';

  @override
  String get challenges_open => 'Nyitott';

  @override
  String get challenges_closed => 'Lezárt';

  @override
  String get challenges_empty_open => 'Nincs nyitott kihívásod';

  @override
  String get challenges_empty_closed => 'Még nincs lezárt kihívásod.';

  @override
  String get challenges_load_error => 'A kihívásokat nem sikerült betölteni.';

  @override
  String get challenges_not_found => 'Ez a kihívás már nem érhető el.';

  @override
  String get challenges_pick_friend => 'Kit hívsz ki?';

  @override
  String get challenges_no_friends => 'Kihíváshoz előbb szerezz egy barátot!';

  @override
  String get challenges_find_friends => 'Barátok keresése';

  @override
  String challenges_versus(String name) {
    return 'Te – $name';
  }

  @override
  String get challenges_you => 'Te';

  @override
  String challenges_choose(int min, int max, String name) {
    return 'Válassz $min–$max meccset, és tippelj! $name ugyanezekre tippel majd.';
  }

  @override
  String challenges_choose_any(String name) {
    return 'Válassz meccseket, és tippelj! $name ugyanezekre tippel majd.';
  }

  @override
  String challenges_chosen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count meccs kiválasztva',
      zero: 'Még nincs kiválasztott meccs',
    );
    return '$_temp0';
  }

  @override
  String get challenges_send => 'Kihívás küldése';

  @override
  String challenges_max(int max) {
    return 'Legfeljebb $max meccs lehet egy kihívásban.';
  }

  @override
  String get challenges_accept => 'Elfogadom';

  @override
  String get challenges_accept_hint => 'Az elfogadáshoz tippelj mindegyik meccsre!';

  @override
  String get challenges_decline => 'Elutasítom';

  @override
  String challenges_decline_question(String name) {
    return 'Elutasítod $name kihívását? Ezt nem lehet visszavonni.';
  }

  @override
  String get challenges_save => 'Tippek mentése';

  @override
  String get challenges_saved => 'A tippjeidet elmentettük.';

  @override
  String challenges_deadline(String time) {
    return 'Határidő: $time';
  }

  @override
  String challenges_status_invited_me(String name) {
    return '$name kihívott. Tippelj te is!';
  }

  @override
  String challenges_status_invited(String name) {
    return '$name válaszára vár';
  }

  @override
  String get challenges_status_ready => 'Mindketten tippeltetek';

  @override
  String get challenges_status_running => 'Folyamatban';

  @override
  String get challenges_status_won => 'Nyertél!';

  @override
  String challenges_result_won(String name) {
    return 'Nyertél $name ellen!';
  }

  @override
  String challenges_result_draw(String name) {
    return 'Döntetlen $name ellen';
  }

  @override
  String challenges_result_lost(String name) {
    return 'Vesztettél $name ellen';
  }

  @override
  String get challenges_status_declined => 'Elutasítva';

  @override
  String get challenges_status_expired => 'Nem jött időben válasz';

  @override
  String challenges_score(String mine, String theirs) {
    return '$mine – $theirs';
  }

  @override
  String challenges_points(String outcome, String points) {
    return '$outcome, $points pont';
  }

  @override
  String get challenges_hidden => 'Kezdésig titkos';

  @override
  String get challenges_no_tip => 'Nem tippelt';

  @override
  String challenges_record(int won, int draw, int lost) {
    return 'Egymás ellen: $won győzelem, $draw döntetlen, $lost vereség';
  }

  @override
  String get challenges_rules => 'Minden találat annyi pontot ér, amennyi a tipp oddsa. Akinek több pontja van, az nyer. TippCoint nem kell feltenni.';

  @override
  String challenges_rules_xp(int xp) {
    return 'A győztes $xp XP-t kap.';
  }

  @override
  String challenges_error_count(int min, int max) {
    return '$min–$max meccset válassz!';
  }

  @override
  String get challenges_error_not_friends => 'Csak a barátaidat hívhatod ki.';

  @override
  String get challenges_used => 'Mára elfogytak az indítható kihívásaid. Holnap újra kihívhatod a barátaidat! A kapott kihívásokat ma is elfogadhatod.';

  @override
  String challenges_left(int count) {
    return 'Ma még $count kihívást indíthatsz.';
  }

  @override
  String get challenges_friend_declined => 'Ma már nem hívható ki, holnap újra.';

  @override
  String get challenges_error_declined_today => 'Ma már többször elutasította a kihívásodat. Holnap újra kihívhatod!';

  @override
  String challenges_error_limit(int limit) {
    return 'Egy nap legfeljebb $limit kihívást indíthatsz.';
  }

  @override
  String get challenges_error_unavailable => 'Az egyik meccsre már nem lehet tippelni. Válassz másikat!';

  @override
  String get challenges_error_over => 'Ez a kihívás már lezárult, nem lehet tippelni.';

  @override
  String get challenges_error_generic => 'Nem sikerült. Próbáld újra!';

  @override
  String get challenges_friend => 'A barátod';

  @override
  String get leaderboard_guest_notice => 'Jelentkezz be, hogy lásd a ranglistát.';

  @override
  String get invites_title => 'Barátok hozzáadása';

  @override
  String get invites_send_link => 'Meghívólink küldése';

  @override
  String get invites_intro => 'Küldd el a linkedet a barátaidnak! Aki ezzel regisztrál, barátkérést kap tőled.';

  @override
  String get invites_share => 'Megosztás';

  @override
  String get invites_copy => 'Link másolása';

  @override
  String get invites_copied => 'A linket a vágólapra másoltuk.';

  @override
  String invites_message(String link) {
    return 'Tippelj velem a Tipsterinóban! Ingyenes, nem valódi pénzre játszunk. $link';
  }

  @override
  String get invites_replace => 'Új link kérése';

  @override
  String get invites_replace_question => 'Az eddig elküldött linkjeid nem működnek többé. Kérsz újat?';

  @override
  String get invites_replaced => 'Kész az új linked.';

  @override
  String get invites_load_error => 'A meghívót nem sikerült betölteni.';

  @override
  String get invites_landing_title => 'Meghívó';

  @override
  String invites_landing_heading(String name) {
    return '$name meghívott a Tipsterinóba';
  }

  @override
  String get invites_landing_text => 'Tippelj valódi meccsekre virtuális TippCoinnal, hívd ki a barátaidat, és juss fel a ranglistára! Ingyenes, nem valódi pénzre játszunk.';

  @override
  String invites_landing_request(String name) {
    return 'Regisztráció után $name barátkérése vár majd rád.';
  }

  @override
  String get invites_landing_member => 'Legyetek barátok, és hívjátok ki egymást!';

  @override
  String get invites_redeem => 'Legyünk barátok';

  @override
  String invites_redeem_requested(String name) {
    return '$name barátnak jelölt. A Barátok oldalon fogadhatod el.';
  }

  @override
  String get invites_redeem_exists => 'Már barátok vagytok, vagy folyamatban van a barátkérés. Nézd meg a barátaidnál!';

  @override
  String get invites_redeem_self => 'Ez a saját meghívód. Küldd el egy barátodnak!';

  @override
  String get invites_redeem_rate_limited => 'Túl sok próbálkozás. Próbáld újra egy óra múlva!';

  @override
  String get invites_invalid => 'Ez a meghívó nem érvényes. Kérj újat attól, aki küldte!';

  @override
  String get invites_to_friends => 'Barátaim';

  @override
  String get safety_report_team => 'Csapatnév jelentése';

  @override
  String event_team_body(String code, String xp, String opponent) {
    String _temp0 = intl.Intl.selectLogic(
      code,
      {
        'round': 'Elindult a heti csapatmeccs. Tippelj!',
        'won': 'Nyertetek a héten! +$xp XP',
        'lost': 'A héten az ellenfél nyert.',
        'draw': 'A heti csapatmeccs döntetlen lett.',
        'captain': 'Te lettél a csapat kapitánya.',
        'removed': 'Már nem vagy a csapat tagja.',
        'challenged': 'Kihívtak titeket! Ellenfél: $opponent',
        'challenge_agreed': 'Elfogadták a kihívásotokat! Következő ellenfél: $opponent',
        'other': 'Csapathír',
      },
    );
    return '$_temp0';
  }

  @override
  String get teams_title => 'Csapatom';

  @override
  String get teams_unavailable => 'A csapatok még nem érhetők el.';

  @override
  String get teams_load_error => 'A csapatot nem sikerült betölteni.';

  @override
  String get teams_intro_title => 'Játssz a barátaiddal egy csapatban!';

  @override
  String get teams_intro => 'Hetente egy közös meccs egy másik csapat ellen: mindenki ugyanazokra a meccsekre tippel, és a tippelők átlaga számít. Tét és valódi pénz nincs.';

  @override
  String get teams_create => 'Csapat alapítása';

  @override
  String get teams_join_hint => 'Ha valaki meghív a csapatába, itt és a harang alatt tudsz válaszolni neki.';

  @override
  String get teams_name => 'A csapat neve';

  @override
  String get teams_match => 'Heti csapatmeccs';

  @override
  String teams_versus(String name) {
    return 'Ellenfél: $name';
  }

  @override
  String get teams_no_match => 'A következő csapatmeccs kedden indul, amint megvannak a hétvégi meccsek.';

  @override
  String get teams_average => 'A tippelők pontjainak átlaga';

  @override
  String get teams_opponent_ended => 'Megszűnt csapat';

  @override
  String get teams_opponent_field => 'A többi csapat átlaga';

  @override
  String get teams_opponent_favourites => 'Az esélyesek';

  @override
  String teams_status_open(String time) {
    return 'Még nem tippeltél. Határidő: $time';
  }

  @override
  String teams_status_tipped(String time) {
    return 'Tippeltél. Módosíthatod eddig: $time';
  }

  @override
  String get teams_status_next_round => 'Ezen a héten már más csapatban voltál, a következő héttől tippelhetsz.';

  @override
  String teams_status_running(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Még $count meccs van hátra',
      zero: 'Hamarosan kiderül a végeredmény',
    );
    return '$_temp0';
  }

  @override
  String get teams_status_won => 'Nyertetek!';

  @override
  String teams_status_won_xp(int xp) {
    return 'Nyertetek! +$xp XP';
  }

  @override
  String get teams_status_lost => 'Az ellenfél nyert.';

  @override
  String get teams_status_draw => 'Döntetlen.';

  @override
  String get teams_tip => 'Tippelek';

  @override
  String get teams_change_tips => 'Tippjeim módosítása';

  @override
  String get teams_show_tips => 'Meccsek és tippek';

  @override
  String get teams_invite_title => 'Meghívó a csapatba';

  @override
  String get teams_players_open => 'Ki tippelt már?';

  @override
  String get teams_players => 'Ki mennyit hozott?';

  @override
  String teams_me(String name) {
    return '$name (te)';
  }

  @override
  String get teams_hidden_member => 'Rejtett tag';

  @override
  String get teams_player_tipped => 'Már tippelt';

  @override
  String get teams_player_waiting => 'Még nem tippelt';

  @override
  String teams_player_hits(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count találat',
    );
    return '$_temp0';
  }

  @override
  String get teams_player_out => 'Most kihagyta';

  @override
  String get teams_out_note => 'Aki most kihagyta, nem rontja az átlagot.';

  @override
  String teams_min_tippers(int count) {
    return 'A pontokat legalább $count felé osztjuk, ezért jobb, ha legalább ennyien tippeltek.';
  }

  @override
  String get teams_record_title => 'Eddigi mérleg';

  @override
  String teams_record(int won, int draw, int lost) {
    return '$won győzelem, $draw döntetlen, $lost vereség';
  }

  @override
  String get teams_letter_won => 'Gy';

  @override
  String get teams_letter_draw => 'D';

  @override
  String get teams_letter_lost => 'V';

  @override
  String get teams_tips_title => 'Heti tippek';

  @override
  String get teams_rules => 'Minden találat annyi pontot ér, amennyi a tipp oddsa. Tét nincs. A többiek tippjét a kezdés után látod.';

  @override
  String teams_tippers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'A csapatból eddig $count tag tippelt.',
      zero: 'A csapatból még senki nem tippelt.',
    );
    return '$_temp0';
  }

  @override
  String teams_tip_all(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Még $count meccsre kell tippelned',
    );
    return '$_temp0';
  }

  @override
  String get teams_others => 'Többiek';

  @override
  String get teams_members => 'Tagok';

  @override
  String get teams_captain => 'Kapitány';

  @override
  String get teams_resting => 'Pihen';

  @override
  String teams_member_menu(String name) {
    return '$name kezelése';
  }

  @override
  String get teams_rename => 'Csapat átnevezése';

  @override
  String get teams_leave => 'Kilépés a csapatból';

  @override
  String get teams_leave_question => 'Kilépsz a csapatból? Visszatérni csak új meghívóval lehet.';

  @override
  String get teams_leave_last_question => 'Te vagy az utolsó tag. Ha kilépsz, a csapat megszűnik.';

  @override
  String get teams_hand_over => 'Legyen ő a kapitány';

  @override
  String teams_hand_over_question(String name) {
    return '$name legyen az új kapitány?';
  }

  @override
  String get teams_remove => 'Eltávolítás a csapatból';

  @override
  String teams_remove_question(String name) {
    return 'Eltávolítod a csapatból: $name? Visszatérni csak a te meghívóddal tud.';
  }

  @override
  String get teams_invite => 'Játékos meghívása';

  @override
  String teams_invite_intro(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Még $count hely van a csapatban.',
      zero: 'A csapat megtelt, most nem tud más csatlakozni.',
    );
    return '$_temp0';
  }

  @override
  String teams_invite_message(String team, String link) {
    return 'Gyere a csapatomba a Tipsterinóban: $team! Ingyenes, nem valódi pénzre játszunk. $link';
  }

  @override
  String get teams_invite_one => 'Meghívom';

  @override
  String get teams_invite_invited => 'Meghívva';

  @override
  String get teams_invite_member => 'Csapattag';

  @override
  String get teams_invite_unavailable => 'Nem hívható meg';

  @override
  String get teams_invite_no_friends => 'Még nincs barátod. Keress rá valakire a felhasználóneve alapján!';

  @override
  String get teams_invite_rate_limited => 'Mára elfogytak a meghívásaid. Holnap újra hívhatsz játékosokat.';

  @override
  String get teams_invite_link_title => 'Még nincs fiókja?';

  @override
  String get teams_invite_link_intro => 'Küldd el neki ezt a linket. Regisztráció után a csapatodba kerül.';

  @override
  String teams_invitation(String nickname, String team) {
    return '$nickname meghívott a csapatába: $team';
  }

  @override
  String get teams_invitation_gone => 'Ez a meghívás már nem érvényes.';

  @override
  String get teams_reset_invites => 'Minden eddigi link érvénytelenítése';

  @override
  String get teams_reset_invites_question => 'A csapat összes eddig elküldött linkje megszűnik, a többi tagé is. Folytatod?';

  @override
  String get teams_reset_invites_done => 'A régi linkek nem működnek többé, itt az új.';

  @override
  String teams_landing_heading(String name, String team) {
    return '$name a csapatába hív: $team';
  }

  @override
  String teams_landing_size(int count, int max) {
    return '$max helyből $count foglalt.';
  }

  @override
  String get teams_landing_guest => 'Regisztráció után rögtön a csapatban leszel.';

  @override
  String get teams_join => 'Csatlakozom';

  @override
  String get teams_not_now => 'Most nem';

  @override
  String get teams_error_name => 'A név 3–30 karakter hosszú legyen!';

  @override
  String get teams_error_in_team => 'Már egy csapat tagja vagy. Előbb ki kell lépned belőle.';

  @override
  String get teams_error_full => 'Ez a csapat megtelt.';

  @override
  String get teams_error_closed => 'Lejárt a tippelés ideje.';

  @override
  String get teams_error_rate_limited => 'Túl sok próbálkozás. Próbáld újra később!';

  @override
  String get notice_team_message => 'Új üzenet a csapatchatben.';

  @override
  String teams_rival_challenged(String name) {
    return 'Kihívott titeket: $name';
  }

  @override
  String teams_rival_size(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tag',
    );
    return '$_temp0';
  }

  @override
  String get teams_rival_new => 'Új csapat';

  @override
  String get teams_rival_accept => 'Elfogadjuk';

  @override
  String get teams_rival_gone => 'Ez a kihívás már nem érvényes.';

  @override
  String get teams_rival_next => 'Következő ellenfél';

  @override
  String teams_rival_next_at(String time) {
    return 'Tippelni innentől lehet: $time';
  }

  @override
  String get teams_rival_next_soon => 'Tippelni akkor lehet, amint megvannak a hétvégi meccsek.';

  @override
  String get teams_rival_none => 'Még nincs. Válasszatok egyet, különben mi keresünk nektek.';

  @override
  String teams_rival_too_small(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Legalább $count tag kell ahhoz, hogy másik csapattal játsszatok.',
    );
    return '$_temp0';
  }

  @override
  String get teams_rival_list => 'Kihívható csapatok';

  @override
  String teams_rival_until(String time) {
    return 'A következő heti csapatmeccsre hívjátok ki őket. Válaszolni eddig lehet: $time';
  }

  @override
  String get teams_rival_until_start => 'A következő heti csapatmeccsre hívjátok ki őket. Válaszolni a forduló indulásáig lehet.';

  @override
  String teams_rival_limit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Egyszerre $count csapatot hívhattok ki. Aki először elfogadja, az lesz az ellenfél.',
    );
    return '$_temp0';
  }

  @override
  String get teams_rival_challenge => 'Kihívjuk';

  @override
  String get teams_rival_sent => 'Kihívva';

  @override
  String get teams_rival_empty => 'Most nincs kihívható csapat. Ha nem lesz ellenfeletek, mi keresünk nektek.';

  @override
  String get teams_rival_load_error => 'A csapatokat nem sikerült betölteni.';

  @override
  String get teams_rival_unavailable => 'Ez a csapat most nem hívható ki.';

  @override
  String get teams_rival_has_opponent => 'Már megvan a következő ellenfeletek.';

  @override
  String get teams_rival_full => 'Elértétek a határt. Várjátok meg, hogy valamelyik csapat válaszoljon!';

  @override
  String get teams_rival_listed => 'Más csapatok is kihívhatnak minket';

  @override
  String get teams_rival_listed_hint => 'Kikapcsolva a csapat nem látszik mások listájában.';

  @override
  String teams_chat_challenge_sent(String name, String team) {
    return '$name kihívta ezt a csapatot: $team';
  }

  @override
  String teams_chat_challenge_received(String team) {
    return 'Kihívást kaptunk! Ellenfél: $team';
  }

  @override
  String teams_chat_challenge_accepted(String name, String team) {
    return '$name elfogadta a kihívást. Következő ellenfél: $team';
  }

  @override
  String teams_chat_challenge_declined(String name, String team) {
    return '$name most nem fogadta el a kihívást: $team';
  }

  @override
  String teams_chat_challenge_agreed(String team) {
    return 'Elfogadták a kihívásunkat! Következő ellenfél: $team';
  }

  @override
  String get teams_chat => 'Csapatchat';

  @override
  String get teams_chat_load_error => 'A chatet nem sikerült betölteni.';

  @override
  String get teams_chat_empty => 'Itt beszélhetitek meg a tippeket, és ide érkeznek a csapatmeccs hírei is. Írd meg az első üzenetet!';

  @override
  String get teams_chat_deleted => 'Ezt az üzenetet törölték.';

  @override
  String get teams_chat_delete => 'Üzenet törlése';

  @override
  String get teams_chat_delete_question => 'Törlöd ezt az üzenetet? Senki sem látja többé.';

  @override
  String teams_chat_joined(String name) {
    return '$name csatlakozott a csapathoz.';
  }

  @override
  String teams_chat_left(String name) {
    return '$name már nem tagja a csapatnak.';
  }

  @override
  String teams_chat_round(String name) {
    return 'Új csapatmeccs! Ellenfél: $name';
  }

  @override
  String teams_chat_result(String score, String status) {
    return 'Vége a csapatmeccsnek: $score. $status';
  }

  @override
  String teams_chat_fixture(String home, String away, String score) {
    return 'Vége: $home – $away $score';
  }

  @override
  String teams_chat_fixture_void(String home, String away) {
    return 'Elmaradt: $home – $away. Senki nem kap rá pontot.';
  }

  @override
  String teams_chat_hits(String names) {
    return 'Eltalálta: $names';
  }

  @override
  String get teams_chat_no_hits => 'Senki nem találta el.';

  @override
  String get feed_title => 'Barátaid tippjei';

  @override
  String get feed_started => 'Elkezdődött';

  @override
  String get feed_finished => 'Vége';

  @override
  String feed_friends_tipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count barátod már tippelt.',
    );
    return '$_temp0';
  }

  @override
  String get feed_hidden_info => 'A tippeket a kezdéskor fedjük fel.';

  @override
  String feed_my_tip(String tip) {
    return 'A te tipped: $tip';
  }

  @override
  String get feed_tip => 'Tippelek';

  @override
  String get feed_result => 'Ez jött be';

  @override
  String get feed_hit => 'Eltaláltad!';

  @override
  String get feed_missed => 'Ez most nem jött be.';

  @override
  String feed_hit_share(int percent) {
    return 'Eltaláltad! A játékosok $percent%-a gondolta így.';
  }

  @override
  String feed_missed_share(int percent) {
    return 'Ez most nem jött be. A játékosok $percent%-a találta el.';
  }

  @override
  String get feed_only_me => 'Csak te találtad el!';

  @override
  String get feed_nobody => 'Ezt senki sem találta el.';

  @override
  String get feed_everybody => 'Mindenki eltalálta!';

  @override
  String feed_more_people(int count) {
    return 'még $count';
  }

  @override
  String get feed_empty => 'Itt azokat a meccseket látod, amelyekre te vagy a barátaid tippeltetek.';

  @override
  String get feed_load_error => 'A tippeket nem sikerült betölteni.';

  @override
  String get feed_shared_info => 'A kezdés után a barátaid is látják a tippjeidet. A beállításokban kikapcsolhatod.';

  @override
  String get feed_invite_title => 'Kíváncsi vagy, ki mire tippelt?';

  @override
  String get feed_invite_text => 'Keresd meg vagy hívd meg az első barátodat, és itt látod majd a tippjeit.';

  @override
  String get feed_reaction_clap => 'Taps';

  @override
  String get feed_reaction_sweat => 'Ez meleg volt';

  @override
  String get feed_reaction_fire => 'Lendületben vagy';

  @override
  String get feed_reaction_shock => 'Nem hiszem el';

  @override
  String get feed_reaction_gone => 'Ez a tipp már nem látszik.';

  @override
  String get feed_reaction_error => 'A reakciót nem sikerült elküldeni.';

  @override
  String get settings_push => 'Értesítés bezárt oldalnál is';

  @override
  String get settings_push_info => 'Üzenetről, barátkérésről, kihívásról és a csapatodról. Csak ezen az eszközön, bármikor kikapcsolhatod.';

  @override
  String get settings_push_install => 'iPhone-on előbb tedd ki az oldalt a kezdőképernyőre, onnan megnyitva tudod bekapcsolni.';

  @override
  String get settings_push_blocked => 'A böngésződben letiltottad az oldal értesítéseit. Ott engedélyezd, majd töltsd újra az oldalt.';

  @override
  String get settings_push_tickets => 'Ha lezárul egy szelvényem';

  @override
  String get settings_push_tickets_info => 'Összeget nem írunk bele.';

  @override
  String get settings_push_reminders => 'Emlékeztető a tippelésre';

  @override
  String get settings_push_reminders_info => 'Ha hamarosan lezárul egy heti forduló vagy a napi kérdés, és még nem tippeltél. Naponta legfeljebb egy.';

  @override
  String get admin_tab_visits => 'Kimutatás';

  @override
  String get admin_visits_off => 'A látogatások gyűjtése ki van kapcsolva, ezért a visszatérés nem látszik.';

  @override
  String admin_visits_active(int count) {
    return 'Az elmúlt 7 napban itt járt játékosok: $count';
  }

  @override
  String get admin_visits_games => 'Hányan játszottak az elmúlt 7 napban';

  @override
  String admin_visits_game(String code) {
    String _temp0 = intl.Intl.selectLogic(
      code,
      {
        'ticket': 'Szelvény',
        'challenge': 'Kihívás',
        'daily_question': 'Napi kérdés',
        'machine': 'Győzd le a gépet',
        'team_match': 'Csapatmeccs',
        'other': 'Más',
      },
    );
    return '$_temp0';
  }

  @override
  String get admin_visits_returns => 'Hányan jöttek vissza';

  @override
  String get admin_visits_returns_info => 'A regisztráció hete szerint: másnap, a 7–13. napon és a 28–34. napon. Amíg ezek a napok nem teltek el, vonal áll itt.';

  @override
  String get admin_visits_week => 'Hét';

  @override
  String get admin_visits_registered => 'Regisztrált';

  @override
  String get admin_visits_next_day => 'Másnap';

  @override
  String get admin_visits_week_after => 'Egy hét múlva';

  @override
  String get admin_visits_month => 'Egy hónap múlva';

  @override
  String get settings_tips_shared => 'A barátaim látják a tippjeimet';

  @override
  String get settings_tips_shared_info => 'Csak a meccs kezdése után. A tétedet és a nyereményedet nem látják.';

  @override
  String get event_reactions_title => 'Reakciók a tippjeidre';

  @override
  String event_reactions_body(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reakciót kaptál a barátaidtól.',
    );
    return '$_temp0';
  }

  @override
  String get look_buttons => 'Gombfoci';

  @override
  String get look_comic => 'Képregény';

  @override
  String get look_arcade => 'Játékterem';

  @override
  String get look_calm => 'Letisztult';

  @override
  String get avatar_buttons_fox => 'Csillagos gomb';

  @override
  String get avatar_buttons_bear => 'Csíkos gomb';

  @override
  String get avatar_buttons_owl => 'Napos gomb';

  @override
  String get avatar_buttons_frog => 'Lóherés gomb';

  @override
  String get avatar_buttons_bunny => 'Szíves gomb';

  @override
  String get avatar_buttons_cat => 'Villámos gomb';

  @override
  String get avatar_comic_fox => 'Láng';

  @override
  String get avatar_comic_bear => 'Páncél';

  @override
  String get avatar_comic_owl => 'Villám';

  @override
  String get avatar_comic_frog => 'Méreg';

  @override
  String get avatar_comic_bunny => 'Csillag';

  @override
  String get avatar_comic_cat => 'Árnyék';

  @override
  String get avatar_arcade_fox => 'Robot';

  @override
  String get avatar_arcade_bear => 'Lovag';

  @override
  String get avatar_arcade_owl => 'Szellem';

  @override
  String get avatar_arcade_frog => 'Űrlény';

  @override
  String get avatar_arcade_bunny => 'Varázsló';

  @override
  String get avatar_arcade_cat => 'Sárkány';

  @override
  String get avatar_calm_fox => 'Síp';

  @override
  String get avatar_calm_bear => 'Kupa';

  @override
  String get avatar_calm_owl => 'Labda';

  @override
  String get avatar_calm_frog => 'Pálya';

  @override
  String get avatar_calm_bunny => 'Zászló';

  @override
  String get avatar_calm_cat => 'Lap';

  @override
  String get league_table => 'Tabella';

  @override
  String get league_scorers => 'Góllövők';

  @override
  String get league_load_error => 'Nem sikerült betölteni a tabellát.';

  @override
  String get league_empty => 'Ehhez a bajnoksághoz még nincs tabella.';

  @override
  String get league_scorers_empty => 'Ebben a szezonban még nincs góllövő.';

  @override
  String get league_club => 'Csapat';

  @override
  String get league_played => 'M';

  @override
  String get league_won => 'Gy';

  @override
  String get league_drawn => 'D';

  @override
  String get league_lost => 'V';

  @override
  String get league_goals => 'Gólok';

  @override
  String get league_goal_difference => 'GK';

  @override
  String get league_points => 'P';

  @override
  String get league_legend => 'M: meccs, GK: gólkülönbség, P: pont';

  @override
  String get league_legend_wide => 'M: meccs, Gy: győzelem, D: döntetlen, V: vereség, GK: gólkülönbség, P: pont';

  @override
  String get league_zone_promotion => 'Feljutás vagy nemzetközi kupa';

  @override
  String get league_zone_relegation => 'Kiesés';

  @override
  String league_updated(String time) {
    return 'Frissítve: $time';
  }

  @override
  String league_scorer_goals(int count) {
    return '$count gól';
  }

  @override
  String league_scorer_detail(String club, int assists) {
    return '$club · $assists gólpassz';
  }

  @override
  String get match_title => 'Meccs';

  @override
  String get match_open => 'Meccs oldala';

  @override
  String get match_load_error => 'Nem sikerült betölteni a meccset.';

  @override
  String get match_not_found => 'Ez a meccs nem található.';

  @override
  String match_halftime(String score) {
    return 'Félidő: $score';
  }

  @override
  String get match_regular_time => 'Az eredmény a rendes játékidőre szól.';

  @override
  String get match_status_finished => 'Vége';

  @override
  String get match_status_postponed => 'Elhalasztva';

  @override
  String get match_status_cancelled => 'Elmaradt vagy félbeszakadt';

  @override
  String get match_status_under_way => 'Az eredményre várunk';

  @override
  String get match_events => 'Események';

  @override
  String get match_event_goal => 'Gól';

  @override
  String get match_event_own_goal => 'Öngól';

  @override
  String get match_event_penalty => 'Büntetőből';

  @override
  String get match_event_missed_penalty => 'Kihagyott büntető';

  @override
  String get match_event_yellow => 'Sárga lap';

  @override
  String get match_event_red => 'Piros lap';

  @override
  String get match_event_substitution => 'Csere';

  @override
  String match_event_assist(String player) {
    return 'Gólpassz: $player';
  }

  @override
  String get match_statistics => 'Statisztika';

  @override
  String get match_stat_possession => 'Labdabirtoklás';

  @override
  String get match_stat_expected_goals => 'Várható gólok (xG)';

  @override
  String get match_stat_shots => 'Lövések';

  @override
  String get match_stat_shots_on => 'Kaput eltaláló lövések';

  @override
  String get match_stat_corners => 'Szögletek';

  @override
  String get match_stat_fouls => 'Szabálytalanságok';

  @override
  String get match_stat_offsides => 'Lesek';

  @override
  String get match_stat_saves => 'Védések';

  @override
  String get match_places => 'Hely a tabellán';

  @override
  String match_place(int rank, int points) {
    return '$rank. hely · $points pont';
  }

  @override
  String get match_absences => 'Hiányzók';

  @override
  String get match_absences_none => 'Nincs ismert hiányzó';

  @override
  String get match_absence_out => 'Nem játszik';

  @override
  String get match_absence_doubtful => 'Kérdéses';

  @override
  String get match_absence_suspended => 'Eltiltva';

  @override
  String get match_lineups => 'Felállás';

  @override
  String get match_lineups_later => 'A felállás általában a kezdés előtti órában jelenik meg.';

  @override
  String get match_substitutes => 'Cserék';

  @override
  String match_coach(String name) {
    return 'Edző: $name';
  }

  @override
  String match_venue(String name) {
    return 'Stadion: $name';
  }

  @override
  String match_referee(String name) {
    return 'Játékvezető: $name';
  }

  @override
  String get question_title => 'Napi kérdés';

  @override
  String get question_moved => 'Megvan a válaszod. Lejjebb a kezdésig még módosíthatod.';

  @override
  String get question_none => 'Ma még nincs kérdés.';

  @override
  String get question_first_half_goal => 'Lesz gól az első félidőben?';

  @override
  String get question_both_score => 'Mindkét csapat szerez gólt?';

  @override
  String get question_three_goals => 'Lesz legalább három gól?';

  @override
  String get question_more_shots_on => 'Melyik csapat találja el többször a kaput?';

  @override
  String get question_more_corners => 'Melyik csapat végez el több szögletet?';

  @override
  String get question_ten_corners => 'Lesz legalább tíz szöglet?';

  @override
  String get question_yes => 'Igen';

  @override
  String get question_no => 'Nem';

  @override
  String get question_equal => 'Egyforma lesz';

  @override
  String question_reward(int xp) {
    return 'A helyes válasz $xp XP-t ér.';
  }

  @override
  String get question_can_change => 'A kezdésig módosíthatod a válaszod.';

  @override
  String get question_waiting => 'A meccs után kiderül a helyes válasz.';

  @override
  String question_right(int xp) {
    return 'Eltaláltad! +$xp XP';
  }

  @override
  String question_wrong(String answer) {
    return 'Nem talált. A helyes válasz: $answer';
  }

  @override
  String question_correct_answer(String answer) {
    return 'A helyes válasz: $answer';
  }

  @override
  String get question_void => 'Ez a kérdés nem számít, mert a meccsről nincs eredmény.';

  @override
  String question_previous(String question, String result) {
    return 'Legutóbb: $question $result';
  }

  @override
  String question_streak(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count helyes válasz egymás után',
      one: '1 helyes válasz',
    );
    return '$_temp0';
  }

  @override
  String get question_friends => 'Barátaid sorozata';

  @override
  String question_friend_streak(String name, int count) {
    return '$name: $count';
  }

  @override
  String get question_closed => 'Ez a kérdés közben lezárult.';

  @override
  String get question_over_today => 'A mai kérdés lezárult. Holnap új jön.';

  @override
  String get question_send_error => 'Nem sikerült elküldeni a válaszod.';

  @override
  String get badges_title => 'Jelvények';

  @override
  String get badges_load_error => 'Nem sikerült betölteni a jelvényeket.';

  @override
  String badges_progress(int progress, int threshold) {
    return '$progress/$threshold';
  }

  @override
  String badges_earned_at(String time) {
    return 'Megszerezve: $time';
  }

  @override
  String badges_xp(int xp) {
    return '+$xp XP';
  }

  @override
  String get badge_first_hit => 'Első találat';

  @override
  String get badge_hits_25 => 'Jó szem';

  @override
  String get badge_hits_100 => 'Mesterlövész';

  @override
  String get badge_long_odds => 'Merész tipp';

  @override
  String get badge_goal_feast => 'Gólzápor';

  @override
  String get badge_comeback => 'Nagy fordulat';

  @override
  String get badge_tasks_10 => 'Szorgos';

  @override
  String get badge_tasks_50 => 'Kitartó';

  @override
  String get badge_streak_3 => 'Bemelegítés';

  @override
  String get badge_streak_7 => 'Lendületben';

  @override
  String get badge_streak_15 => 'Megállíthatatlan';

  @override
  String get badge_challenge_wins_5 => 'Párbajhős';

  @override
  String badge_hits_description(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Találj el $count meccset.',
      one: 'Találj el egy meccset.',
    );
    return '$_temp0';
  }

  @override
  String badge_long_odds_description(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Találj el $count meccset legalább 3-as oddsszal.',
      one: 'Találj el egy meccset legalább 3-as oddsszal.',
    );
    return '$_temp0';
  }

  @override
  String badge_goal_feast_description(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Találj el $count meccset, amelyen legalább négy gól esik.',
      one: 'Találj el egy meccset, amelyen legalább négy gól esik.',
    );
    return '$_temp0';
  }

  @override
  String badge_comeback_description(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Találj el $count meccset, amelyen a félidőben vezető csapat végül nem nyer.',
      one: 'Találj el egy meccset, amelyen a félidőben vezető csapat végül nem nyer.',
    );
    return '$_temp0';
  }

  @override
  String badge_tasks_description(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Teljesíts $count feladatot.',
      one: 'Teljesíts egy feladatot.',
    );
    return '$_temp0';
  }

  @override
  String badge_streak_description(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Válaszolj helyesen $count napi kérdésre egymás után.',
      one: 'Válaszolj helyesen egy napi kérdésre.',
    );
    return '$_temp0';
  }

  @override
  String badge_challenge_wins_description(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nyerj meg $count kihívást.',
      one: 'Nyerj meg egy kihívást.',
    );
    return '$_temp0';
  }

  @override
  String get event_badge_title => 'Új jelvény';

  @override
  String event_badge_body(String name, int xp) {
    return '$name (+$xp XP)';
  }

  @override
  String get machine_title => 'Győzd le a gépet';

  @override
  String get machine_name => 'A gép';

  @override
  String get machine_versus => 'Te – Gép';

  @override
  String get machine_none => 'Még nincs heti forduló. Kedd után nézz vissza!';

  @override
  String get machine_load_error => 'A fordulót nem sikerült betölteni.';

  @override
  String get machine_error_closed => 'Ez a forduló már lezárult, nem lehet tippelni.';

  @override
  String get machine_rules => 'Minden találat annyi pontot ér, amennyi a tipp oddsa. A gép előrejelzésből tippel, és te csak a kezdés után látod a tippjét. TippCoint nem kell feltenni.';

  @override
  String machine_status_won_xp(int xp) {
    return 'Nyertél a gép ellen! +$xp XP';
  }

  @override
  String get machine_status_won => 'Nyertél a gép ellen!';

  @override
  String get machine_status_draw => 'Döntetlen a gép ellen';

  @override
  String get machine_status_lost => 'Vesztettél a gép ellen';

  @override
  String get machine_status_missed => 'Ebben a fordulóban nem tippeltél.';

  @override
  String machine_record(int won, int draw, int lost) {
    return 'A gép ellen: $won győzelem, $draw döntetlen, $lost vereség';
  }

  @override
  String get play_machine_any_time => 'Az általad választott meccsekre, TippCoin nélkül.';

  @override
  String get machine_games_title => 'Saját meccseid a gép ellen';

  @override
  String get machine_games_hint => 'Válaszd ki te a meccseket, és játssz a gép ellen!';

  @override
  String machine_choose(int min, int max) {
    return 'Válassz $min–$max meccset, és tippelj! A gép is ezekre tippel.';
  }

  @override
  String get machine_choose_any => 'Válassz meccseket, és tippelj! A gép is ezekre tippel.';

  @override
  String get machine_start => 'Játék indítása';

  @override
  String get machine_games_used => 'Mára megvolt a játékod a gép ellen. Holnap újra kihívhatod!';

  @override
  String machine_games_limit(int limit) {
    return 'Naponta $limit játékot indíthatsz.';
  }

  @override
  String machine_game_rules_win(int xp) {
    return 'A nap első győzelméért $xp XP jár.';
  }

  @override
  String get machine_game_not_found => 'Ez a játék már nem érhető el.';

  @override
  String machine_error_limit(int limit) {
    return 'Egy nap legfeljebb $limit játékot indíthatsz a gép ellen.';
  }

  @override
  String event_machine_body(String code, String xp) {
    String _temp0 = intl.Intl.selectLogic(
      code,
      {
        'won': 'Nyertél a gép ellen! +$xp XP',
        'lost': 'Vesztettél a gép ellen.',
        'draw': 'Döntetlen a gép ellen.',
        'other': 'Véget ért a forduló.',
      },
    );
    return '$_temp0';
  }

  @override
  String get match_questions_title => 'Meccskérdések';

  @override
  String get match_questions_hint => 'A válaszod rögtön elmentjük. Csak akkor számít, ha a meccsekre is tippelsz.';

  @override
  String match_questions_points(String points) {
    return 'A helyes válasz $points pontot ér.';
  }

  @override
  String match_questions_right(String points) {
    return 'Eltaláltad! +$points pont';
  }

  @override
  String get auth_error_suspended => 'A fiókodat felfüggesztettük. Az okát e-mailben megírtuk, arra a levélre válaszolhatsz.';

  @override
  String get admin_title => 'Kezelőfelület';

  @override
  String get admin_tab_reports => 'Jelentések';

  @override
  String get admin_tab_users => 'Felhasználók';

  @override
  String get admin_tab_decisions => 'Intézkedések';

  @override
  String get admin_tab_settings => 'Beállítások';

  @override
  String get admin_refresh => 'Frissítés';

  @override
  String get admin_reports_open => 'Nyitott';

  @override
  String get admin_reports_closed => 'Lezárt';

  @override
  String get admin_reports_none => 'Nincs nyitott jelentés.';

  @override
  String get admin_reports_none_closed => 'Még nincs lezárt jelentés.';

  @override
  String get admin_target_message => 'Üzenet';

  @override
  String get admin_target_profile => 'Felhasználónév';

  @override
  String get admin_target_team_message => 'Csapatchat';

  @override
  String get admin_target_team => 'Csapatnév';

  @override
  String admin_earlier_decisions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Korábbi intézkedés vele szemben: $count',
    );
    return '$_temp0';
  }

  @override
  String admin_reported_user(String nickname) {
    return 'Jelentett: $nickname';
  }

  @override
  String get admin_decide => 'Intézkedés';

  @override
  String get admin_dismiss => 'Nincs teendő';

  @override
  String get admin_report_dismissed => 'Jelentés lezárva';

  @override
  String get admin_resolution_dismissed => 'Intézkedés nélkül lezárva';

  @override
  String get admin_resolution_actioned => 'Intézkedéssel lezárva';

  @override
  String admin_decision_title(String nickname) {
    return 'Intézkedés: $nickname';
  }

  @override
  String get admin_decision_submit => 'Végrehajtás';

  @override
  String get admin_decision_done => 'Kész. Az értesítő levél az Intézkedések fülön vár.';

  @override
  String get admin_decision_none => 'Válassz legalább egy intézkedést.';

  @override
  String get admin_decision_name_missing => 'Írd be az új nevet.';

  @override
  String get admin_action_remove_content => 'Üzenet törlése';

  @override
  String get admin_action_rename_user => 'Felhasználónév cseréje';

  @override
  String get admin_action_rename_team => 'Csapatnév cseréje';

  @override
  String get admin_new_name => 'Új név';

  @override
  String get admin_new_name_rules => '3–20 karakter: kisbetű ékezet nélkül, szám, pont és aláhúzás.';

  @override
  String get admin_sanction_none => 'Nincs figyelmeztetés vagy felfüggesztés';

  @override
  String get admin_sanction_warn => 'Figyelmeztetés';

  @override
  String get admin_sanction_suspend => 'Felfüggesztés';

  @override
  String admin_suspend_days(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days nap',
    );
    return '$_temp0';
  }

  @override
  String get admin_suspend_forever => 'Határozatlan ideig';

  @override
  String get admin_reason => 'Indoklás';

  @override
  String get admin_reason_info => 'A felhasználó ezt kapja meg az értesítő levélben.';

  @override
  String get admin_reason_missing => 'Írd le az indoklást.';

  @override
  String get admin_refusal_protected => 'Ezzel a felhasználóval szemben te nem intézkedhetsz.';

  @override
  String get admin_refusal_already_resolved => 'Ezt a jelentést közben már lezárták.';

  @override
  String get admin_refusal_content_gone => 'Az üzenet már nincs meg.';

  @override
  String get admin_refusal_invalid_name => 'Ez a név nem megfelelő.';

  @override
  String get admin_refusal_name_taken => 'Ez a felhasználónév foglalt.';

  @override
  String get admin_refusal_no_team => 'A felhasználó már nem kapitánya egyetlen csapatnak sem.';

  @override
  String get admin_refusal_insufficient_balance => 'Ennyi nincs az egyenlegén.';

  @override
  String get admin_refusal_wrong_name => 'Nem ez a felhasználóneve.';

  @override
  String get admin_refusal_out_of_range => 'Az érték a megengedett határokon kívül van.';

  @override
  String get admin_refusal_conflict => 'Ez ütközik egy másik beállítással. A legkisebb tét nem lehet nagyobb a legnagyobbnál, az pedig a legnagyobb nyereménynél.';

  @override
  String get admin_done_warn => 'Figyelmeztetés';

  @override
  String get admin_done_remove_content => 'A jelentett üzenet törlése';

  @override
  String admin_done_rename_user(String old, String name) {
    return 'Új felhasználónév: $old helyett $name';
  }

  @override
  String admin_done_rename_team(String old, String name) {
    return 'Új csapatnév: $old helyett $name';
  }

  @override
  String admin_done_suspend_until(String time) {
    return 'A fiók felfüggesztése eddig: $time';
  }

  @override
  String get admin_done_suspend => 'A fiók felfüggesztése határozatlan ideig';

  @override
  String get admin_done_lift_suspension => 'A felfüggesztés feloldása';

  @override
  String admin_done_adjust_balance(String amount) {
    return 'Egyenleg helyesbítése: $amount';
  }

  @override
  String admin_decision_reason(String reason) {
    return 'Indoklás: $reason';
  }

  @override
  String get admin_decisions_none => 'Még nem volt intézkedés.';

  @override
  String get admin_decisions_unsent => 'Levélre vár';

  @override
  String get admin_decisions_none_unsent => 'Minden értesítő levél elment.';

  @override
  String admin_email_to(String email) {
    return 'Címzett: $email';
  }

  @override
  String get admin_email_write => 'Levél írása';

  @override
  String get admin_email_mark_sent => 'Elküldtem';

  @override
  String get admin_email_copy => 'Szöveg másolása';

  @override
  String get admin_email_copied => 'A levél szövege a vágólapon van.';

  @override
  String get admin_email_no_app => 'Nem nyílt meg levelezőprogram. Másold ki a szöveget, és úgy küldd el.';

  @override
  String get admin_email_waiting => 'Az értesítő levél még nem ment el.';

  @override
  String admin_email_sent_at(String time) {
    return 'Levél elküldve: $time';
  }

  @override
  String get admin_email_subject => 'Döntés a Tipsterino-fiókodról';

  @override
  String admin_email_greeting(String nickname) {
    return 'Szia $nickname!';
  }

  @override
  String get admin_email_decision => 'A fiókoddal kapcsolatban ezt a döntést hoztuk:';

  @override
  String admin_email_reason(String reason) {
    return 'Az indoklás: $reason';
  }

  @override
  String admin_email_content(String content) {
    return 'Az érintett tartalom: „$content”';
  }

  @override
  String get admin_email_appeal => 'A szabályok az Általános Szerződési Feltételek 8. és 9. pontjában vannak. Ha nem értesz egyet a döntéssel, válaszolj erre a levélre, és újra megvizsgáljuk. Ettől függetlenül bírósághoz is fordulhatsz.';

  @override
  String get admin_users_search => 'Felhasználónév vagy e-mail-cím';

  @override
  String get admin_nickname => 'Felhasználónév';

  @override
  String get admin_users_suspended => 'Csak a felfüggesztettek';

  @override
  String get admin_users_none => 'Nincs ilyen felhasználó.';

  @override
  String get admin_users_cut => 'Csak az első 50 látszik. Szűkítsd a keresést.';

  @override
  String admin_registered(String time) {
    return 'Regisztrált: $time';
  }

  @override
  String get admin_staff => 'kezelő';

  @override
  String get admin_suspended => 'Felfüggesztve';

  @override
  String admin_open_reports(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nyitott jelentés',
    );
    return '$_temp0';
  }

  @override
  String admin_until(String time) {
    return 'eddig: $time';
  }

  @override
  String get admin_user_title => 'Felhasználó';

  @override
  String get admin_user_gone => 'Ez a felhasználó már nem létezik.';

  @override
  String get admin_user_role => 'Szerep';

  @override
  String get admin_role_moderator => 'Moderátor';

  @override
  String get admin_user_email => 'E-mail-cím';

  @override
  String admin_user_email_unconfirmed(String email) {
    return '$email (nincs megerősítve)';
  }

  @override
  String get admin_user_registered => 'Regisztrált';

  @override
  String get admin_user_last_sign_in => 'Utolsó belépés';

  @override
  String get admin_user_balance => 'Egyenleg';

  @override
  String get admin_user_team => 'Csapat';

  @override
  String admin_user_captain(String team) {
    return '$team (kapitány)';
  }

  @override
  String get admin_user_reports => 'Jelentések róla';

  @override
  String admin_user_reports_count(int all, int open) {
    return '$all, ebből nyitott: $open';
  }

  @override
  String get admin_lift_suspension => 'Felfüggesztés feloldása';

  @override
  String get admin_adjust_balance => 'TippCoin helyesbítése';

  @override
  String get admin_adjust_credit => 'Jóváírás';

  @override
  String get admin_adjust_debit => 'Levonás';

  @override
  String get admin_adjust_balance_amount => 'TippCoin';

  @override
  String get admin_adjust_balance_reason_info => 'A felhasználó a TippCoin-mozgásai között is látja.';

  @override
  String get admin_adjust_balance_invalid => 'Adj meg egy nullánál nagyobb egész számot, legfeljebb egymilliót.';

  @override
  String get admin_adjust_points => 'TippDuck helyesbítése';

  @override
  String get admin_adjust_points_amount => 'TippDuck';

  @override
  String get admin_adjust_points_reason_info => 'A játékos az appban nem kap róla jelzést.';

  @override
  String admin_adjust_points_invalid(int max) {
    return 'Adj meg egy nullánál nagyobb egész számot, legfeljebb ennyit: $max.';
  }

  @override
  String get admin_make_moderator => 'Moderátorrá teszem';

  @override
  String get admin_remove_moderator => 'Nem moderátor többé';

  @override
  String get admin_moderator_info => 'A moderátor elbírálja a jelentéseket, és legfeljebb 30 napra felfüggeszthet. E-mail-címet, egyenleget és beállítást nem lát.';

  @override
  String get admin_delete_user => 'Fiók törlése';

  @override
  String get admin_delete_user_submit => 'Végleges törlés';

  @override
  String admin_delete_user_info(String nickname) {
    return '$nickname fiókja minden adatával együtt véglegesen törlődik, az e-mail-címe is. Ha értesíteni kell, előbb írj neki. A megerősítéshez írd be a felhasználónevét.';
  }

  @override
  String get admin_delete_user_done => 'Fiók törölve';

  @override
  String get admin_setting_info => 'A változás azonnal, minden játékosnál érvényes.';

  @override
  String get admin_setting_feed_info => 'A barátok csak a mostani átkapcsolás utáni tippeket látják majd, a korábbiak nem jelennek meg.';

  @override
  String admin_setting_range(String min, String max) {
    return '$min és $max között';
  }

  @override
  String get admin_setting_save => 'Mentés';

  @override
  String get admin_setting_turn_on => 'Bekapcsolás';

  @override
  String get admin_setting_turn_off => 'Kikapcsolás';

  @override
  String get admin_setting_saved => 'Elmentve';

  @override
  String get admin_setting_changes => 'Legutóbbi módosítások';

  @override
  String get admin_setting_changes_none => 'Még nem volt módosítás.';

  @override
  String get admin_role_tester => 'Tesztelő';

  @override
  String get admin_make_tester => 'Tesztelővé teszem';

  @override
  String get admin_remove_tester => 'Nem tesztelő többé';

  @override
  String get admin_tester_info => 'A tesztelő már a „Csak tesztelőknek” állású funkciókat is látja. A kezelők mindig látják ezeket.';

  @override
  String get admin_setting_off => 'Ki';

  @override
  String get admin_setting_testers => 'Csak tesztelőknek';

  @override
  String get admin_setting_on => 'Be';

  @override
  String get result_week => 'Lezárult a hét';

  @override
  String get result_month => 'Lezárult a hónap';

  @override
  String get result_close => 'Bezárás';

  @override
  String get result_no_place => 'Most nem kerültél fel a ranglistára';

  @override
  String result_place(String place, int players) {
    return '$place. lettél $players játékos közül';
  }

  @override
  String result_summary(String net, int won, int tickets) {
    return '$net, $tickets szelvényből $won nyert';
  }

  @override
  String result_best_tip(String match, String outcome, String odds) {
    return 'Legjobb találatod: $match, $outcome, $odds';
  }

  @override
  String result_friends(String name) {
    return 'A barátaid közül $name végzett az élen.';
  }

  @override
  String get result_friends_me => 'A barátaid között te végeztél az élen!';

  @override
  String get medals_title => 'Érmek';

  @override
  String medals_week(int place) {
    return '$place. hely a heti ranglistán';
  }

  @override
  String medals_month(int place) {
    return '$place. hely a havi ranglistán';
  }

  @override
  String medals_count(int count) {
    return '$count×';
  }

  @override
  String get event_medal_title => 'Érmet szereztél';

  @override
  String get shop_title => 'Bolt';

  @override
  String shop_points(int count) {
    return '$count TippDuck';
  }

  @override
  String shop_how(String game, String win) {
    return 'Játékért kapod: kihívásért, csapatmeccsért és a gép ellen. Egy végigjátszott játék: $game. Egy megnyert játék: $win.';
  }

  @override
  String shop_week(int challenges, int maxChallenges, int machine, int maxMachine) {
    return 'Ezen a héten már számított: kihívás $challenges/$maxChallenges, gép elleni játék $machine/$maxMachine';
  }

  @override
  String get shop_no_money => 'Pénzért semmi sem kapható. Amit összegyűjtöttél, nem jár le, nem küldhető el és nem váltható be.';

  @override
  String get shop_load_error => 'A boltot nem sikerült betölteni.';

  @override
  String get shop_owned => 'Megvan';

  @override
  String get shop_used => 'Ezt használod';

  @override
  String shop_buy(String points) {
    return 'Megveszem ($points)';
  }

  @override
  String shop_missing(String points) {
    return 'Ennyi hiányzik még hozzá: $points.';
  }

  @override
  String get shop_use => 'Ezt használom';

  @override
  String get shop_take_off => 'Mégsem ezt használom';

  @override
  String get shop_price_changed => 'Közben megváltozott az ára. Nézd meg az újat!';

  @override
  String get shop_not_enough => 'Még nem gyűlt össze rá elég.';

  @override
  String get shop_not_available => 'Ez most nem kapható.';

  @override
  String get shop_emoji => 'Emojik';

  @override
  String get shop_emoji_hint => 'Kihívás végén és üzenetben is elküldheted őket.';

  @override
  String get shop_emoji_owned => 'A kihívások végén és az üzeneteknél választhatsz belőlük.';

  @override
  String get shop_emoji_joy => 'Jókedv';

  @override
  String get shop_emoji_mad => 'Bosszúság';

  @override
  String get shop_emoji_match => 'Meccsnap';

  @override
  String get emoji_choose => 'Küldj egy emojit az ellenfelednek!';

  @override
  String get emoji_send => 'Emoji küldése';

  @override
  String get emoji_more => 'Még több a boltban';

  @override
  String get shop_card_crowd => 'Szurkolótábor';

  @override
  String get shop_celebration_smash => 'Bombagól';

  @override
  String get shop_crest_lion => 'Oroszlán';

  @override
  String get shop_crest_wolf => 'Farkas';

  @override
  String get shop_crest_bear => 'Medve';

  @override
  String get shop_crest_eagle => 'Sas';

  @override
  String get shop_crest_shark => 'Cápa';

  @override
  String get shop_crest_fox => 'Róka';

  @override
  String get shop_crest_tiger => 'Tigris';

  @override
  String get shop_crest_boar => 'Vadkan';

  @override
  String get shop_crest_dragon => 'Sárkány';

  @override
  String get shop_crest_octopus => 'Polip';

  @override
  String get emoji_wink => 'Kacsintó labda';

  @override
  String get emoji_high_five => 'Pacsizó labda';

  @override
  String get emoji_laugh => 'Könnyesre nevető labda';

  @override
  String get emoji_cool => 'Napszemüveges labda';

  @override
  String get emoji_love => 'Szerelmes labda';

  @override
  String get emoji_king => 'Koronás labda';

  @override
  String get emoji_party => 'Bulizó labda';

  @override
  String get emoji_cheeky => 'Nyelvét nyújtó labda';

  @override
  String get emoji_cry => 'Síró labda';

  @override
  String get emoji_angry => 'Mérges labda';

  @override
  String get emoji_shock => 'Döbbent labda';

  @override
  String get emoji_dizzy => 'Szédülő labda';

  @override
  String get emoji_nervous => 'Izguló labda';

  @override
  String get emoji_sleepy => 'Alvó labda';

  @override
  String get emoji_red_card => 'Piros lap';

  @override
  String get emoji_yellow_card => 'Sárga lap';

  @override
  String get emoji_whistle => 'Sípoló játékvezető';

  @override
  String get emoji_gloves => 'Kapuskesztyűs labda';

  @override
  String get emoji_fan => 'Szurkoló labda';

  @override
  String get emoji_on_fire => 'Lángoló labda';

  @override
  String get shop_shirts => 'Mezek';

  @override
  String get shop_shirts_hint => 'Az avatarod mellett látszik. Ha van saját mezed, annak a számát kapja, és ha ezt leveszed, újra a saját lesz rajtad.';

  @override
  String get shop_shirt_tiger => 'Tigriscsíkos';

  @override
  String get shop_shirt_galaxy => 'Galaxis';

  @override
  String get shop_shirt_flames => 'Lángoló';

  @override
  String get shop_shirt_retro => 'Retró';

  @override
  String get shop_shirt_ice => 'Jég';

  @override
  String get shop_shirt_nineties => '90-es évek';

  @override
  String get shop_shelves => 'Polcok';

  @override
  String get shop_shelf_now => 'Most';

  @override
  String get shop_shelf_challenge => 'Kihívás';

  @override
  String get shop_shelf_team => 'Csapat';

  @override
  String get shop_new => 'Új a boltban';

  @override
  String get shop_hats => 'Sapkák';

  @override
  String get shop_hats_hint => 'Bármelyik avatarra jó, és mindenhol látszik, ahol az avatarod.';

  @override
  String get shop_season_snow => 'Havas meccs';

  @override
  String get shop_season_carnival => 'Karnevál';

  @override
  String get shop_season_finals => 'A döntők hónapja';

  @override
  String get shop_season_halloween => 'Halloween';

  @override
  String shop_season_until(String day, String isFirst) {
    String _temp0 = intl.Intl.selectLogic(
      isFirst,
      {
        'yes': '$day-jéig kapható',
        'other': '$day-ig kapható',
      },
    );
    return '$_temp0';
  }

  @override
  String get shop_season_again => 'Jövőre újra kapható. Amit megveszel, a tiéd marad.';

  @override
  String shop_season_next(String day) {
    return 'A következő kollekció kezdete: $day';
  }

  @override
  String shop_season_item(String until) {
    return '$until, jövőre újra. Ha megveszed, a tiéd marad.';
  }

  @override
  String get shop_season_kept => 'Már a tiéd, és az is marad.';

  @override
  String get shop_season_over => 'Most nem kapható, de a tiéd, és hordhatod.';

  @override
  String get shop_celebration_snowballs => 'Hógolyózápor';

  @override
  String get shop_celebration_pinata => 'Piñata';

  @override
  String get shop_celebration_trophy => 'Kupaemelés';

  @override
  String get shop_celebration_pumpkin => 'Tökfej';

  @override
  String get shop_celebration_ducks => 'Kacsaeső';

  @override
  String get shop_celebration_wave => 'Hullámzás';

  @override
  String get shop_card_snow => 'Havas meccs';

  @override
  String get shop_card_carnival => 'Karneváli este';

  @override
  String get shop_card_podium => 'Díjátadó';

  @override
  String get shop_card_spooky => 'Kísértetpálya';

  @override
  String get shop_card_rain => 'Esős meccs';

  @override
  String get shop_card_street => 'Grund';

  @override
  String get shop_shirt_knit => 'Kötött';

  @override
  String get shop_shirt_harlequin => 'Harlekin';

  @override
  String get shop_shirt_gold => 'Arany';

  @override
  String get shop_shirt_bones => 'Csontvázas';

  @override
  String get shop_shirt_ducky => 'Kacsás';

  @override
  String get shop_shirt_melon => 'Dinnyés';

  @override
  String get shop_shirt_neon => 'Neon';

  @override
  String get shop_hat_cap => 'Baseballsapka';

  @override
  String get shop_hat_viking => 'Vikingsisak';

  @override
  String get shop_hat_propeller => 'Propelleres sapka';

  @override
  String get shop_hat_crown => 'Korona';

  @override
  String get shop_hat_cowboy => 'Cowboykalap';

  @override
  String get shop_hat_chef => 'Séfsapka';

  @override
  String get shop_hat_bobble => 'Bojtos sapka';

  @override
  String get shop_hat_jester => 'Bolondsapka';

  @override
  String get shop_hat_laurel => 'Babérkoszorú';

  @override
  String get shop_hat_witch => 'Boszorkány­kalap';

  @override
  String get shop_emoji_duck => 'TippDuck';

  @override
  String get emoji_duck_laugh => 'Hápogva nevető kacsa';

  @override
  String get emoji_duck_cool => 'Laza kacsa napszemüvegben';

  @override
  String get emoji_duck_love => 'Szerelmes kacsa';

  @override
  String get emoji_duck_cry => 'Bőgő kacsa';

  @override
  String get emoji_duck_angry => 'Dühös kacsa';

  @override
  String get emoji_duck_shock => 'Meglepett kacsa';

  @override
  String get shop_cards => 'Kihíváskártyák';

  @override
  String get shop_cards_hint => 'Ha te hívsz ki valakit, a kihívásotok ezt a hátteret kapja.';

  @override
  String get shop_card_night => 'Esti meccs';

  @override
  String get shop_card_derby => 'Rangadó';

  @override
  String get shop_card_final => 'Döntő';

  @override
  String get shop_celebrations => 'Gólörömök';

  @override
  String get shop_celebrations_hint => 'Ha megnyersz egy kihívást, az ellenfeled is ezt látja.';

  @override
  String get shop_celebration_confetti => 'Konfetti';

  @override
  String get shop_celebration_fireworks => 'Tűzijáték';

  @override
  String get shop_crests => 'Csapatcímerek';

  @override
  String get shop_crests_hint => 'Az egész csapaté lesz, és az ellenfél is látja. Hogy melyik legyen kint, a kapitány dönti el.';

  @override
  String get shop_crest_captain => 'Ez már a csapatodé. Hogy melyik címer legyen kint, a kapitány dönti el.';

  @override
  String get shop_crest_fire => 'Tűz';

  @override
  String get shop_crest_bolt => 'Villám';

  @override
  String get shop_crest_paw => 'Mancs';

  @override
  String get shop_crest_rocket => 'Rakéta';

  @override
  String get shop_crest_anchor => 'Horgony';

  @override
  String get rescue_title => 'VAR';

  @override
  String get rescue_item => 'Vesztes szelvény felülvizsgálata';

  @override
  String rescue_hint(int tips, String coins, int count) {
    return 'Ha egy legalább $tips tippes szelvényed egyetlen tippen bukik el, a szelvény oldalán VAR-t kérhetsz rá. A rossz tipp kiesik, és legfeljebb $coins jár vissza. Havonta $count alkalommal kérhető.';
  }

  @override
  String get rescue_waiting => 'Egy tipped nem jött be. Ha a többi igen, VAR-t kérhetsz a szelvényre.';

  @override
  String rescue_available(String coins) {
    return 'Egyetlen tippen múlt. Ha VAR-t kérsz, az a tipp kiesik, és $coins visszajár. A ranglistán a szelvény vesztett marad.';
  }

  @override
  String rescue_button(String points) {
    return 'VAR-t kérek ($points)';
  }

  @override
  String rescue_question(String points, String coins) {
    return 'VAR-t kérsz? Az ára $points, és $coins jár vissza.';
  }

  @override
  String get rescue_confirm => 'Kérem';

  @override
  String rescue_until(String date) {
    return 'Eddig kérheted: $date';
  }

  @override
  String get rescue_month_used => 'Ebben a hónapban már nem kérhetsz több VAR-t.';

  @override
  String rescue_next(String date) {
    return 'A következő ekkortól kérhető: $date';
  }

  @override
  String rescue_used(String coins) {
    return 'A VAR után ennyit kaptál vissza: $coins';
  }

  @override
  String get wallet_type_rescue => 'VAR, visszakapott TippCoin';

  @override
  String get cups_title => 'Baráti kupák';

  @override
  String get cups_one => 'Kupa';

  @override
  String get cups_new => 'Új kupa';

  @override
  String get cups_new_hint => 'Hetente vagy naponta közös meccsek, tét nélkül';

  @override
  String get cups_load_error => 'A kupát nem sikerült betölteni.';

  @override
  String get cups_not_found => 'Ez a kupa már nem érhető el.';

  @override
  String get cups_intro_title => 'Saját kupa a barátaidnak';

  @override
  String get cups_intro => 'Hetente vagy naponta tippeltek közös meccsekre, tét nélkül. A győztes neve felkerül a kupára.';

  @override
  String get cups_name => 'Mi legyen a kupa neve?';

  @override
  String get cups_pick_trophy => 'Válassz kupát!';

  @override
  String cups_trophy(String shape) {
    String _temp0 = intl.Intl.selectLogic(
      shape,
      {
        'classic': 'Klasszikus aranykupa',
        'ball': 'Focilabdás kupa',
        'stars': 'Csillagos kupa',
        'mug': 'Bögre',
        'other': 'Kupa',
      },
    );
    return '$_temp0';
  }

  @override
  String get cups_pick_rhythm => 'Hogyan tippeltek?';

  @override
  String get cups_rhythm_week => 'Hetente';

  @override
  String get cups_rhythm_day => 'Naponta';

  @override
  String cups_rhythm_week_hint(int matches) {
    String _temp0 = intl.Intl.pluralLogic(
      matches,
      locale: localeName,
      other: 'Hetente $matches közös meccs a hétvégén.',
    );
    return '$_temp0';
  }

  @override
  String cups_rhythm_day_hint(int matches) {
    String _temp0 = intl.Intl.pluralLogic(
      matches,
      locale: localeName,
      other: 'Naponta $matches közös meccs. Az a nap, amikor nincs elég meccs, kimarad, és a kupa tovább tart.',
    );
    return '$_temp0';
  }

  @override
  String get cups_pick_length => 'Meddig tartson?';

  @override
  String cups_length_weeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hét',
    );
    return '$_temp0';
  }

  @override
  String cups_length_days(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nap',
    );
    return '$_temp0';
  }

  @override
  String get cups_pick_friends => 'Kiket hívsz?';

  @override
  String get cups_invite_later => 'Később is hívhatsz játékosokat, linkkel azt is, akinek még nincs fiókja.';

  @override
  String get cups_no_friends_yet => 'Barátok nélkül is elindíthatod a kupát. Utána linkkel bárkit meghívhatsz, azt is, akinek még nincs fiókja.';

  @override
  String get cups_beta_perk => 'Béta tesztelői kiváltság: most ingyen indíthatsz kupát. A végleges változatban ez a fizetős klubtagság része lesz.';

  @override
  String get cups_create => 'Kupa indítása';

  @override
  String cups_round_week(int number) {
    return '$number. hét';
  }

  @override
  String cups_round_day(int number) {
    return '$number. nap';
  }

  @override
  String cups_plan_week(int length, int matches) {
    String _temp0 = intl.Intl.pluralLogic(
      matches,
      locale: localeName,
      other: '$length hétig hetente ugyanarra a $matches meccsre tippeltek. Tét nincs, a legtöbb pont nyer.',
    );
    return '$_temp0';
  }

  @override
  String cups_plan_day(int length, int matches) {
    String _temp0 = intl.Intl.pluralLogic(
      matches,
      locale: localeName,
      other: '$length játéknapon át naponta ugyanarra a $matches meccsre tippeltek. Tét nincs, a legtöbb pont nyer.',
    );
    return '$_temp0';
  }

  @override
  String cups_status_missing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Még $count játékos kell az induláshoz.',
    );
    return '$_temp0';
  }

  @override
  String get cups_status_ready_week => 'Megvan a csapat! Az első forduló kedden vagy később nyílik, amint megvannak a hétvégi meccsek.';

  @override
  String get cups_status_ready_day => 'Megvan a csapat! Holnap kezdhettek, ha lesz elég meccs.';

  @override
  String cups_status_open(String round, String time) {
    return '$round: még nem tippeltél. Határidő: $time';
  }

  @override
  String cups_status_running(String round) {
    return '$round: mennek a meccsek';
  }

  @override
  String get cups_status_next => 'Hamarosan nyílik a következő forduló.';

  @override
  String get cups_status_won => 'Te nyertél!';

  @override
  String cups_status_winner(String names) {
    return 'A győztes: $names';
  }

  @override
  String get cups_status_no_winner => 'Ezt a kupát senki nem nyerte meg.';

  @override
  String cups_points(String points) {
    return '$points pont';
  }

  @override
  String cups_invitation(String name) {
    return '$name meghívott a kupájába';
  }

  @override
  String get cups_join => 'Beszállok';

  @override
  String get cups_joined => 'Beszálltál a kupába!';

  @override
  String get cups_free => 'Neked ingyenes, és TippCoin sem kell hozzá.';

  @override
  String cups_edition(String name, int edition) {
    return '$name, $edition. kiadás';
  }

  @override
  String cups_edition_number(int edition) {
    return '$edition. kiadás';
  }

  @override
  String get cups_table => 'Állás';

  @override
  String cups_players(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count játékos',
    );
    return '$_temp0';
  }

  @override
  String get cups_my_rounds => 'A te fordulóid';

  @override
  String get cups_dropped => 'A leggyengébb, ezért nem számít bele';

  @override
  String get cups_missed => 'Nem tippeltél';

  @override
  String get cups_history => 'A kupára vésett nevek';

  @override
  String get cups_rules => 'Minden találat annyi pontot ér, amennyi a tipp oddsa. Egyenlő pontnál több találat dönt, és ha az is egyenlő, közösen nyertek. A kupáért XP és TippCoin nem jár.';

  @override
  String get cups_rules_week => 'A leggyengébb heted a második héttől nem számít bele.';

  @override
  String get cups_rules_day => 'Minden hét játéknapból a leggyengébb napod nem számít bele, a második naptól.';

  @override
  String cups_tippers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Eddig $count játékos tippelt.',
      zero: 'Még senki nem tippelt.',
    );
    return '$_temp0';
  }

  @override
  String get cups_invite => 'Játékos meghívása';

  @override
  String get cups_invite_player => 'Játékos';

  @override
  String cups_places(int count, int max) {
    return '$max helyből $count foglalt.';
  }

  @override
  String get cups_no_friends => 'Még nincs barátod. Küldd el a linket!';

  @override
  String get cups_link_intro => 'Küldd el neki ezt a linket. Regisztráció után a kupádba kerül.';

  @override
  String cups_invite_message(String cup, String link) {
    return 'Gyere a kupámba a Tipsterinóban: $cup! Ingyenes, nem valódi pénzre játszunk. $link';
  }

  @override
  String get cups_share_button => 'Megosztom';

  @override
  String cups_share(String cup, String names, String points) {
    return 'Vége a kupának! $cup, győztes: $names, $points pont. #Tipsterino';
  }

  @override
  String get cups_repeat => 'Jöhet a következő kupa';

  @override
  String get cups_call_off => 'Kupa törlése';

  @override
  String get cups_call_off_question => 'Törlöd a kupát? A többi játékos értesítést kap róla.';

  @override
  String get cups_leave => 'Kilépés a kupából';

  @override
  String get cups_leave_question => 'Kilépsz a kupából? A pontjaid elvesznek, és visszatérni nem lehet.';

  @override
  String cups_wins(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count megnyert kupa',
    );
    return '$_temp0';
  }

  @override
  String get cups_error_too_many => 'Egyszerre ennél több kupát nem szervezhetsz. Előbb fejezzetek be egyet!';

  @override
  String get cups_error_full => 'Ez a kupa megtelt.';

  @override
  String get cups_error_closed => 'Ez a kupa már elindult, nem lehet beszállni.';

  @override
  String get cups_error_unavailable => 'Ez a játékos most nem hívható meg.';

  @override
  String cups_landing_heading(String name, String cup) {
    return '$name a kupájába hív: $cup';
  }

  @override
  String get cups_landing_guest => 'Regisztráció után rögtön a kupában leszel.';

  @override
  String event_cup_body(String code, String place) {
    String _temp0 = intl.Intl.selectLogic(
      code,
      {
        'invited': 'Meghívtak ebbe a kupába. Beszállsz?',
        'started': 'Elindult a kupa. Tippelj!',
        'won': 'Megnyerted a kupát! A neved felkerült rá.',
        'over': 'Véget ért a kupa. A helyezésed: $place.',
        'called_off': 'Ez a kupa elmaradt.',
        'other': 'Hír a kupáról',
      },
    );
    return '$_temp0';
  }

  @override
  String get guide_title => 'Útmutató';

  @override
  String get guide_hint => 'Végigvezet az appon pár rövid lépésben';

  @override
  String guide_welcome_name(String name) {
    return 'Szia, $name!';
  }

  @override
  String get guide_welcome => 'Szia!';

  @override
  String get guide_welcome_text => 'A Tipsterinóban meccsekre tippelsz a barátaid és a gép ellen, valódi pénz nélkül. Körbenézünk? Fél perc az egész.';

  @override
  String get guide_begin => 'Kezdjük!';

  @override
  String get guide_skip => 'Kihagyom';

  @override
  String get guide_next => 'Tovább';

  @override
  String get guide_play => 'Itt játszol másokkal';

  @override
  String get guide_play_text => 'Hívd ki egy barátodat, vagy játssz a gép ellen! TippCoint egyikhez sem kell feltenni.';

  @override
  String get guide_friends => 'Hozd a barátaidat is!';

  @override
  String get guide_friends_text => 'Itt rájuk kereshetsz név szerint, vagy küldhetsz nekik meghívólinket.';

  @override
  String get guide_team => 'Csapatban könnyebb';

  @override
  String get guide_team_together => 'Ha neked rosszul megy, a többiek még megfordíthatják a heti csapatmeccset.';

  @override
  String get guide_team_week_off => 'Ha egy hét kimarad neked, a többiek akkor is játszanak a csapatért.';

  @override
  String get guide_team_chat => 'A tippeket megbeszélhetitek a csapatchatben.';

  @override
  String get guide_team_xp => 'Ha nyertek, minden tippelő XP-t kap.';

  @override
  String get guide_shop => 'Megéri másokkal játszani';

  @override
  String guide_shop_points(String game, String win) {
    return 'Kihívásért, csapatmeccsért és a gép elleni játékért $game jár, ha nyersz, akkor $win.';
  }

  @override
  String get guide_shop_items => 'A boltban például mezt, emojikat és gólörömöt vehetsz belőle.';

  @override
  String get guide_shop_place => 'A boltot a Profilodból nyithatod meg.';

  @override
  String get guide_shop_no_money => 'Pénzért semmi sem kapható, és amit összegyűjtöttél, nem jár le.';

  @override
  String get guide_ticket => 'Szelvényt is összerakhatsz';

  @override
  String get guide_ticket_text => 'Koppints egy oddsra, és már a szelvényeden van. Ehhez TippCoin kell, és naponta felvehetsz egy kis utánpótlást.';

  @override
  String get guide_start => 'Kezdődhet a játék!';

  @override
  String get guide_start_machine => 'A gép ellen máris játszhatsz.';

  @override
  String get guide_start_steps => 'Az „Első lépések” mutatja, mit érdemes még kipróbálni.';

  @override
  String get guide_start_again => 'Ezt az útmutatót a Beállításokból bármikor újraindíthatod.';

  @override
  String get guide_play_machine => 'Játszom a gép ellen';

  @override
  String get guide_look_around => 'Körülnézek';

  @override
  String guide_progress(int step, int count) {
    return '$step. lépés, összesen $count';
  }

  @override
  String get shirt_title => 'Saját mez';

  @override
  String get shirt_design => 'Mezt tervezek';

  @override
  String get shirt_change => 'Átszínezem a mezem';

  @override
  String get shirt_pattern => 'Minta';

  @override
  String get shirt_colors => 'Színek';

  @override
  String get shirt_save => 'Mentem a mezt';

  @override
  String get shirt_saved => 'Kész, ez most a te mezed!';

  @override
  String get shirt_remove => 'Leveszem a mezt';

  @override
  String get shirt_not_allowed => 'Új mezt most nem tervezhetsz. Amid van, az megmarad.';

  @override
  String get shirt_load_error => 'A mez nem töltődött be.';

  @override
  String get shirt_where => 'A mezed a profilodon, a kihívásokban, a kupákban és a csapatodnál látszik, a felhasználóneveddel a hátán. Aki az avatarodat látja, az a mezedet is.';

  @override
  String shirt_number(int number) {
    return '$number. szám';
  }

  @override
  String get shirt_number_less => 'Kisebb szám';

  @override
  String get shirt_number_more => 'Nagyobb szám';

  @override
  String shirt_pattern_name(String pattern) {
    String _temp0 = intl.Intl.selectLogic(
      pattern,
      {
        'plain': 'Egyszínű',
        'stripes': 'Csíkos',
        'hoops': 'Karikás',
        'halves': 'Felezett',
        'sash': 'Átlós sáv',
        'checks': 'Kockás',
        'chevron': 'V alakú',
        'band': 'Mellcsík',
        'lightning': 'Villám',
        'rays': 'Napsugár',
        'other': '?',
      },
    );
    return '$_temp0';
  }

  @override
  String shirt_color(String color) {
    String _temp0 = intl.Intl.selectLogic(
      color,
      {
        'red': 'Piros',
        'burgundy': 'Bordó',
        'orange': 'Narancs',
        'yellow': 'Sárga',
        'green': 'Zöld',
        'teal': 'Türkiz',
        'sky': 'Égkék',
        'blue': 'Kék',
        'purple': 'Lila',
        'pink': 'Rózsaszín',
        'white': 'Fehér',
        'black': 'Fekete',
        'other': '?',
      },
    );
    return '$_temp0';
  }

  @override
  String shirt_part(String part) {
    String _temp0 = intl.Intl.selectLogic(
      part,
      {
        'main': 'Alap',
        'pattern': 'Minta',
        'sleeves': 'Ujj és gallér',
        'other': '?',
      },
    );
    return '$_temp0';
  }

  @override
  String get gifts_title => 'Ajándékaim';

  @override
  String get gifts_intro => 'Minden hónap első napján új ajándék jön: egy avatar vagy egy gólöröm. Ami egyszer a tiéd, az a tiéd is marad.';

  @override
  String gifts_of_month(String month) {
    return 'Havi ajándék: $month';
  }

  @override
  String gifts_arrived(String month) {
    return 'Itt a ${month}i ajándékod!';
  }

  @override
  String get gifts_avatar => 'Avatar';

  @override
  String get gifts_celebration => 'Gólöröm: a megnyert kihívásaid végén játszódik le, és az ellenfeled is látja.';

  @override
  String get gifts_use_avatar => 'Ez legyen az avatarom';

  @override
  String get gifts_use_celebration => 'Ezzel ünneplek';

  @override
  String get gifts_stop_celebration => 'Nem ünneplek ezzel';

  @override
  String get gifts_later => 'Elteszem későbbre';

  @override
  String get gifts_avatar_used => 'Most ez az avatarod. A profilodon bármikor másikat választhatsz.';

  @override
  String get gifts_forever => 'Ez már a tiéd marad.';

  @override
  String gifts_coming(String month) {
    return 'Ez az ajándék $month elsején jön.';
  }

  @override
  String get gifts_missed => 'Ez most kimaradt.';

  @override
  String get gifts_used => 'Ezt használod';

  @override
  String get gifts_load_error => 'Az ajándékaid nem töltődtek be.';

  @override
  String gift_name(String gift) {
    String _temp0 = intl.Intl.selectLogic(
      gift,
      {
        'polar': 'Jegesmedve kapus',
        'slide': 'Térdcsúszás',
        'panda': 'Panda bíró',
        'ducks': 'Kacsák a pályán',
        'lion': 'Oroszlán bajnok',
        'seal': 'Fóka zsonglőr',
        'tiger': 'Tigris csatár',
        'other': '?',
      },
    );
    return '$_temp0';
  }

  @override
  String gifts_club_grade(String grade) {
    String _temp0 = intl.Intl.selectLogic(
      grade,
      {
        'bronze': 'Bronz klubtag',
        'silver': 'Ezüst klubtag',
        'gold': 'Arany klubtag',
        'other': 'Klubtag',
      },
    );
    return '$_temp0';
  }

  @override
  String gifts_club_months(int months) {
    return '$months hónapja';
  }

  @override
  String get gifts_club_show => 'Látszódjon a jelvényem a profilomon';

  @override
  String get tip_helper_title => 'Tippsegéd';

  @override
  String get tip_helper_info => 'Rövid tények a meccsek alatt, tippelés közben';

  @override
  String tip_helper_place(int rank, int other) {
    return '$rank. hely a tabellán, az ellenfél helye: $other.';
  }

  @override
  String tip_helper_run(String run) {
    String _temp0 = intl.Intl.selectLogic(
      run,
      {
        'allWon': 'az utolsó 5 meccsét mind megnyerte.',
        'fourWon': 'az utolsó 5 meccséből 4-et megnyert.',
        'unbeaten': 'az utolsó 5 meccsén nem kapott ki.',
        'allLost': 'az utolsó 5 meccsét mind elvesztette.',
        'fourLost': 'az utolsó 5 meccséből 4-et elvesztett.',
        'winless': 'az utolsó 5 meccsén nem nyert.',
        'other': '',
      },
    );
    return '$_temp0';
  }

  @override
  String tip_helper_absent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count játékosa biztosan hiányzik.',
      one: 'egy játékosa biztosan hiányzik.',
    );
    return '$_temp0';
  }

  @override
  String tip_helper_own_team(int hits, int tips) {
    String _temp0 = intl.Intl.pluralLogic(
      hits,
      locale: localeName,
      other: '$tips tipped volt a győzelmére, ebből $hits bejött.',
      zero: '$tips tipped volt a győzelmére, egyik sem jött be.',
    );
    return '$_temp0';
  }

  @override
  String tip_helper_own_league(int hits, int tips) {
    String _temp0 = intl.Intl.pluralLogic(
      hits,
      locale: localeName,
      other: 'Ebben a bajnokságban $tips tipped volt, ebből $hits bejött.',
      zero: 'Ebben a bajnokságban $tips tipped volt, egyik sem jött be.',
    );
    return '$_temp0';
  }

  @override
  String get membership_title => 'Klubtagság';

  @override
  String get membership_open => 'Több játék klubtagsággal';

  @override
  String get membership_for_members => 'Klubtagoknak';

  @override
  String get membership_headline => 'Játssz többet a barátaiddal!';

  @override
  String get membership_intro => 'A klubtagsággal több játékod van egy nap, és te szervezheted a kupát.';

  @override
  String get membership_gives => 'Ezt kapod';

  @override
  String get membership_yours => 'Ez mind a tiéd';

  @override
  String get membership_machine => 'Játék a gép ellen';

  @override
  String get membership_challenges => 'Indított kihívás';

  @override
  String get membership_daily => 'naponta';

  @override
  String membership_free(int count) {
    return 'Ingyen $count';
  }

  @override
  String get membership_cups => 'Baráti kupát szervezhetsz';

  @override
  String get membership_cups_hint => 'A barátaid ingyen játszanak benne.';

  @override
  String get membership_shirt => 'Saját mezt tervezhetsz';

  @override
  String get membership_gifts => 'Havonta új ajándék';

  @override
  String get membership_badge => 'És klubtag jelvény a profilodon';

  @override
  String get membership_past => 'A saját korábbi tippjeidről is szól.';

  @override
  String get membership_fair_title => 'Fair play';

  @override
  String membership_paid(String interval) {
    String _temp0 = intl.Intl.selectLogic(
      interval,
      {
        'year': 'évente',
        'other': 'havonta',
      },
    );
    return '$_temp0';
  }

  @override
  String get membership_fair => 'TippCoin nem jár vele, és a ranglistán sem ad előnyt. A kapott kihívásokat és a meghívásos kupákat mindenki ingyen játssza.';

  @override
  String get membership_price => 'Válassz';

  @override
  String membership_market(String market) {
    String _temp0 = intl.Intl.selectLogic(
      market,
      {
        'hu': 'Magyarország',
        'other': 'Más ország',
      },
    );
    return '$_temp0';
  }

  @override
  String membership_interval(String interval) {
    String _temp0 = intl.Intl.selectLogic(
      interval,
      {
        'year': 'Éves tagság',
        'other': 'Havi tagság',
      },
    );
    return '$_temp0';
  }

  @override
  String membership_per_month(String price) {
    return 'havonta kb. $price';
  }

  @override
  String membership_renews(String interval) {
    String _temp0 = intl.Intl.selectLogic(
      interval,
      {
        'year': 'Évente magától megújul, amíg le nem mondod.',
        'other': 'Havonta magától megújul, amíg le nem mondod.',
      },
    );
    return '$_temp0 Bármikor lemondhatod, a kifizetett idő végéig tag maradsz.';
  }

  @override
  String get membership_only_hungary => 'Egyelőre csak magyarországi számlázási címmel vehető meg.';

  @override
  String get membership_consent => 'Elfogadom az ÁSZF-et, és kérem, hogy a tagság rögtön elinduljon. A vásárlás után 14 napig indoklás nélkül elállhatok, és a teljes árat visszakapom.';

  @override
  String get membership_pay => 'Megrendelem, fizetési kötelezettséggel';

  @override
  String get membership_stripe => 'A fizetés a Stripe oldalán történik. A kártyád adatait nem látjuk.';

  @override
  String get membership_member => 'Klubtag vagy';

  @override
  String get membership_welcome => 'Üdv a klubban!';

  @override
  String membership_renews_on(String date) {
    return 'Megújul: $date';
  }

  @override
  String membership_ends(String date) {
    return 'Lemondtad. Eddig vagy tag: $date';
  }

  @override
  String get membership_payment_failed => 'A megújítást nem sikerült levonni a kártyádról. Ellenőrizd a kártyát, hogy tag maradhass!';

  @override
  String get membership_manage_info => 'A kártyádat a Stripe oldalán cserélheted le, és a tagságot is ott mondhatod le.';

  @override
  String get membership_manage => 'Kártya és lemondás';

  @override
  String get membership_withdraw_section => 'Meggondoltad magad?';

  @override
  String membership_withdraw_info(String date) {
    return '$date végéig indoklás nélkül elállhatsz a vásárlástól. A tagság rögtön megszűnik, és a teljes árat visszakapod.';
  }

  @override
  String get membership_withdraw => 'Elállás a vásárlástól';

  @override
  String get membership_withdraw_title => 'Biztosan elállsz a vásárlástól?';

  @override
  String get membership_withdraw_body => 'A klubtagságod most megszűnik. A pénz arra a kártyára megy vissza, amellyel fizettél, ez pár napig is eltarthat.';

  @override
  String get membership_withdraw_keep => 'Maradok tag';

  @override
  String get membership_withdraw_confirm => 'Elállás megerősítése';

  @override
  String get membership_withdrawn => 'A tagságod megszűnt, a pénzt visszaküldtük.';

  @override
  String get membership_processing => 'A fizetésed még feldolgozás alatt van. Nézz vissza pár perc múlva!';

  @override
  String get membership_unavailable => 'A klubtagság most nem vehető meg.';

  @override
  String get membership_load_error => 'A klubtagság adatai nem töltődtek be.';

  @override
  String get membership_error_member => 'Már klubtag vagy.';

  @override
  String get membership_error_too_late => 'Az elállás határideje lejárt. A tagságot bármikor lemondhatod.';

  @override
  String get cups_members_only => 'Kupát klubtagok szervezhetnek. Ha meghívnak egybe, ingyen játszhatsz.';

  @override
  String get delete_account_effect_membership => 'A klubtagságod azonnal megszűnik, a hátralévő időért nem jár vissza pénz.';

  @override
  String get load_error => 'Nem sikerült betölteni';

  @override
  String get load_error_hint => 'Nézd meg, van-e interneted, és próbáld újra!';

  @override
  String get robot_load_error => 'Hoppá, kifutott a labda!';

  @override
  String get robot_quiet => 'Még a kispad is alszik…';

  @override
  String get tickets_empty_hint => 'Válassz egy meccset, és tippelj!';

  @override
  String ticket_tips_won(int count) {
    return '$count tipp már bejött.';
  }

  @override
  String ticket_tips_won_of(int count, int total) {
    return '$total tippből $count jött be.';
  }

  @override
  String get friends_empty_title => 'Még nincs barátod';

  @override
  String get challenges_empty_hint => 'Hívd ki egy barátodat!';

  @override
  String get play_closed_empty_hint => 'Az első végigjátszott játékod ide kerül.';

  @override
  String get chat_empty_hint => 'Írd meg az első üzenetet!';

  @override
  String get surprise_names => 'Fanni|Kornél|Lili';

  @override
  String get surprise_players => 'Puskás|Kocsis|Czibor\nGrosics|Bozsik|Hidegkuti\nÖcsi|Cucu|Csikar\nAlbert|Bene|Farkas\nTörőcsik|Nyilasi|Détári\nSzoboszlai|Gulácsi|Sallai\nKirály|Gera|Dzsudzsák\nSebes|Baróti|Rossi\nPelé|Maradona|Cruyff\nMessi|Ronaldo|Neymar\nZizou|CR7|Fenomeno\nKaiser|Bomber|La Pulga\nFerguson|Mourinho|Klopp\nJasin|Buffon|Neuer';

  @override
  String get surprise_sentences => 'Nem|volt|les!\nMég|egy|meccs!\nBíró!|Hol a|szemed?\nCsak|még|öt perc!\nMa is|jó nap|lesz!\nKi látta|a|labdát?\nEz|bement|volna!\nKapufa!|Megint|kapufa!\nItt járt|a|kacsa\nKérek|egy|szotyit!\nA pálya|jó volt,|mi nem\nA labda|kerek,|sajnos\nPszt!|Alszik|a kapus\nEz nem|hiba,|ez csel!\nAnya,|benn|vagyok!\n4-4-2|vagy|4-3-3?\nNézd|csak,|ki van itt!\nInnen|még|megvan!\nMajdnem|gól|volt!\nHol|a|félidő?\nKi kér|még|teát?\nDrukkolj|velem|is!';

  @override
  String get surprise_days => '01-01=Boldog|új|évet!\n02-14=Szeretem|a|focit\n04-01=Ez nem|áprilisi|tréfa\n05-23=7 : 1|Budapest|1954\n05-25=0–3-ról|is van|élet!\n06-22=3 : 3|Lyon|2016\n07-13=Az első|vb-meccs|1930\n08-02=Helsinki|1952|arany\n11-25=6 : 3|London|1953\n12-06=Jó|voltál|idén?\n12-24=Békés|boldog|ünnepet!\n12-25=Békés|boldog|ünnepet!\n12-31=Jövőre|veled|ugyanitt!';

  @override
  String surprise_cheer(String first, String second, String third) {
    return 'Hajrá, $first,\n$second és $third!';
  }

  @override
  String get surprise_records => 'REKORDOK';

  @override
  String get surprise_quack => 'Háp!';

  @override
  String get surprise_robot_poked => 'Hé!\nEz csikiz!\nHagyd már abba!\nJó, elárulok egy titkot…';

  @override
  String surprise_robot_secret(String first, String second, String third) {
    return '$first, $second és $third tanított focizni.';
  }

  @override
  String get surprise_robot_again => 'Mit vártál? Mindig nem lehet itt meglepetés!\nMa nincs titok. Csak robot.\nElfogytak a titkaim. Majd gyűjtök.\nMegint te? Na jó, örülök neked.';

  @override
  String get surprise_robot_kind => 'A fejlesztőm örül, hogy itt vagy. Én is.\nEngem is ember álmodott meg. Szerinte jól sikerültem.\nMinden gombot szeretettel raktunk ide.\nKöszönjük, hogy itt játszol! Neked készül az egész.\nTetszik valami? Mondd el a fejlesztőmnek, örülni fog!';

  @override
  String get og_name => 'Őskacsa';

  @override
  String get og_badge_hint => 'Itt volt az elejétől.';

  @override
  String get og_not_sold => 'Nem eladó. Csak az első játékosoké.';

  @override
  String get og_surprise => 'Meglepetés';

  @override
  String get og_someone => 'Van itt valaki!';

  @override
  String get og_card_hint => 'Nézd meg, ki van a jégben!';

  @override
  String get og_ice_0 => 'Koppints a jégre, és szabadítsd ki!';

  @override
  String get og_ice_1 => 'Reped! Még kettő!';

  @override
  String get og_ice_2 => 'Mindjárt kint van!';

  @override
  String get og_won_title => 'Őskacsa vagy!';

  @override
  String get og_won_text => 'Itt voltál az elejétől. Ez a mez és ez a jelvény örökre a tiéd, később senki nem veheti meg.';

  @override
  String get og_wear => 'Felveszem a mezt';

  @override
  String get og_later => 'Elteszem későbbre';

  @override
  String get room_title => 'Öltöző';

  @override
  String get room_open => 'Avatar és mez cseréje az öltözőben';

  @override
  String get room_load_error => 'Az öltöző nem töltődött be.';

  @override
  String get room_shelves => 'Polcok';

  @override
  String get room_shirt => 'Mez';

  @override
  String get room_hats => 'Sapkáid';

  @override
  String get room_hat_none => 'Sapka nélkül';

  @override
  String get room_badge => 'Jelvény';

  @override
  String get room_mix => 'Keverd!';

  @override
  String get room_undo => 'Az előző visszaállítása';

  @override
  String get room_shirt_own => 'Saját mezed';

  @override
  String get room_shirt_none => 'Mez nélkül';

  @override
  String get room_title_none => 'Cím nélkül';

  @override
  String get room_gift => 'ajándék';

  @override
  String room_locked(int level) {
    return 'Ezt a $level. szinten kapod meg.';
  }

  @override
  String get room_badge_first => 'Ez kerül az avatarodra. Válassz jelvényt!';

  @override
  String get room_badge_other => 'Ez a neved alatt lesz. Válassz jelvényt!';

  @override
  String get room_badge_on_avatar => 'avataron';

  @override
  String get room_badge_under_name => 'név alatt';

  @override
  String room_badge_place(int number) {
    return '$number. jelvény helye';
  }

  @override
  String get room_badges_empty => 'Még nincs jelvényed. Ha szerzel egyet, itt kitűzheted.';

  @override
  String get shirt_delete => 'Törlöm a mezt';

  @override
  String get shirt_deleted => 'Törölted a mezt.';

  @override
  String get play_tip_games => 'Tippelős játékok';

  @override
  String get play_tip_games_hint => 'A meccsek végéig tartanak.';

  @override
  String get play_quick_games => 'Gyors játékok';

  @override
  String get play_quick_games_hint => 'Pár perc, és meg is van az eredmény.';

  @override
  String get penalty_title => 'Tizenegyespárbaj';

  @override
  String get penalty_hint => 'Öt lövés, öt vetődés. Átvered a kapust?';

  @override
  String get penalty_tag_time => '1 perc';

  @override
  String get penalty_tag_players => '2 játékos';

  @override
  String get penalty_tag_bluff => 'Blöff';

  @override
  String get penalty_opponents => 'Ki ellen játszol?';

  @override
  String get penalty_machine => 'Gép';

  @override
  String get penalty_machine_ready => 'Mindig ráér';

  @override
  String get penalty_machine_used => 'Mára elfogytak a párbajaid a gép ellen';

  @override
  String get penalty_play => 'Játék';

  @override
  String get penalty_is_here => 'Most itt van';

  @override
  String get penalty_is_away => 'Most nincs itt';

  @override
  String get penalty_live => 'Élőben';

  @override
  String get penalty_send => 'Elküldöm';

  @override
  String get penalty_away_hint => 'Ha a barátod nincs itt, előre leadod a lövéseidet, ő pedig később válaszol.';

  @override
  String get penalty_no_friends => 'Barátok ellen is játszhatsz. Vegyél fel valakit!';

  @override
  String get penalty_add_friend => 'Barátot keresek';

  @override
  String get penalty_load_error => 'A párbajt nem sikerült betölteni.';

  @override
  String get penalty_not_found => 'Ez a párbaj már nem elérhető.';

  @override
  String penalty_error_limit(int limit) {
    return 'Egy nap legfeljebb $limit párbajt játszhatsz a gép ellen.';
  }

  @override
  String get penalty_error_open => 'Már van egy nyitott párbajotok. Előbb azt fejezzétek be!';

  @override
  String get penalty_error_declined => 'Ma már nem hívhatod újra ezt a barátodat. Próbáld holnap!';

  @override
  String penalty_error_away(String name) {
    return '$name most nem elérhető élőben. Küldd el neki a lövéseidet!';
  }

  @override
  String penalty_direction(String direction) {
    String _temp0 = intl.Intl.selectLogic(
      direction,
      {
        'left': 'Balra',
        'right': 'Jobbra',
        'other': 'Középre',
      },
    );
    return '$_temp0';
  }

  @override
  String penalty_shoot_to(String direction) {
    String _temp0 = intl.Intl.selectLogic(
      direction,
      {
        'left': 'Balra lövök',
        'right': 'Jobbra lövök',
        'other': 'Középre lövök',
      },
    );
    return '$_temp0';
  }

  @override
  String penalty_dive_to(String direction) {
    String _temp0 = intl.Intl.selectLogic(
      direction,
      {
        'left': 'Balra vetődöm',
        'right': 'Jobbra vetődöm',
        'other': 'Középen maradok',
      },
    );
    return '$_temp0';
  }

  @override
  String get penalty_you_shoot => 'Te lősz!';

  @override
  String get penalty_you_dive => 'Te védesz!';

  @override
  String get penalty_sudden => 'Most minden számít';

  @override
  String penalty_they_shoot(String name) {
    return '$name lő';
  }

  @override
  String get penalty_hint_title => 'Súgj a kapusnak!';

  @override
  String get penalty_hint_text => 'Igazat mondasz, vagy átvered? Nem kötelező.';

  @override
  String penalty_hint_say(String direction) {
    String _temp0 = intl.Intl.selectLogic(
      direction,
      {
        'left': 'Balra',
        'right': 'Jobbra',
        'other': 'Középre',
      },
    );
    return '„$_temp0!”';
  }

  @override
  String get penalty_shoot_title => 'Hova lősz?';

  @override
  String get penalty_sent_text => 'Mindketten ötször lőtök, így döntetlen is lehet.';

  @override
  String get penalty_dive_title => 'Merre vetődsz?';

  @override
  String penalty_hinted(String direction, String name) {
    String _temp0 = intl.Intl.selectLogic(
      direction,
      {
        'left': 'balra',
        'right': 'jobbra',
        'other': 'középre',
      },
    );
    return '$name azt mondja, $_temp0 lő. Elhiszed neki?';
  }

  @override
  String penalty_hinted_machine(String direction) {
    String _temp0 = intl.Intl.selectLogic(
      direction,
      {
        'left': 'balra',
        'right': 'jobbra',
        'other': 'középre',
      },
    );
    return 'A gép azt mondja, $_temp0 lő. Elhiszed neki?';
  }

  @override
  String penalty_not_hinted(String name) {
    return '$name nem árulja el, hova lő.';
  }

  @override
  String get penalty_not_hinted_machine => 'A gép nem árulja el, hova lő.';

  @override
  String penalty_say_shoot(String direction) {
    String _temp0 = intl.Intl.selectLogic(
      direction,
      {
        'left': 'Balra',
        'right': 'Jobbra',
        'other': 'Középre',
      },
    );
    return '$_temp0 lövök!';
  }

  @override
  String get penalty_say_nothing => 'Hm, hova is lőjek?';

  @override
  String get penalty_say_choosing => 'Már választok…';

  @override
  String get penalty_say_1 => 'Na, gyere!';

  @override
  String get penalty_say_2 => 'Tudom, hova lősz.';

  @override
  String get penalty_say_3 => 'Ez az enyém!';

  @override
  String get penalty_say_4 => 'Kivédem, meglátod.';

  @override
  String get penalty_say_5 => 'Izgulsz?';

  @override
  String get penalty_robot_1 => 'Látom a szemeden!';

  @override
  String get penalty_robot_2 => 'Ide úgysem lősz jól!';

  @override
  String get penalty_robot_3 => 'Kiszámoltam mindent.';

  @override
  String get penalty_robot_4 => 'Bip-bop, jöhet!';

  @override
  String get penalty_robot_5 => 'Neked ez túl nehéz.';

  @override
  String get penalty_goal => 'Gól!';

  @override
  String get penalty_saved => 'Kivédte!';

  @override
  String get penalty_you_saved => 'Kivédted!';

  @override
  String get penalty_conceded => 'Bement!';

  @override
  String get penalty_you => 'Te';

  @override
  String penalty_score(int mine, int theirs) {
    return '$mine–$theirs';
  }

  @override
  String penalty_score_label(int mine, int theirs) {
    return 'Állás: $mine–$theirs';
  }

  @override
  String get penalty_waiting_title => 'Szóltunk neki';

  @override
  String penalty_waiting_text(String name) {
    return 'Amint $name elfogadja, kezdődik a párbaj. Maradj itt!';
  }

  @override
  String get penalty_cancel => 'Mégsem várok';

  @override
  String penalty_declined(String name) {
    return '$name most nem tud játszani';
  }

  @override
  String penalty_no_answer(String name) {
    return '$name most nem válaszolt';
  }

  @override
  String get penalty_send_instead => 'Küldd el neki előre a lövéseidet, és válaszol, amikor ráér.';

  @override
  String get penalty_send_action => 'Leadom a lövéseimet';

  @override
  String get penalty_interrupted => 'Félbemaradt a párbaj';

  @override
  String get penalty_interrupted_text => 'Mindketten elmentetek, ezért nincs eredmény.';

  @override
  String penalty_invited(String name) {
    return '$name párbajra hívott!';
  }

  @override
  String penalty_invited_live(String name) {
    return '$name most itt van, és rád vár.';
  }

  @override
  String get penalty_accept => 'Jöhet!';

  @override
  String get penalty_decline => 'Most nem';

  @override
  String penalty_status_waiting(String time) {
    return 'Tizenegyesek, $time';
  }

  @override
  String penalty_status_sent(String name) {
    return 'Tizenegyesek. Most $name jön';
  }

  @override
  String get penalty_status_open => 'Tizenegyesek. Folytathatod!';

  @override
  String get penalty_shoot => 'Lövök!';

  @override
  String penalty_pre_title(String name) {
    return '$name ellen';
  }

  @override
  String get penalty_pre_shots => 'Add le az 5 lövésed!';

  @override
  String get penalty_pre_dives => 'Most vetődj ötször!';

  @override
  String penalty_pre_shots_count(int count) {
    return 'Lövések: $count / 5';
  }

  @override
  String penalty_pre_dives_count(int count) {
    return 'Vetődések: $count / 5';
  }

  @override
  String penalty_pre_shots_hint(String name) {
    return '$name csak akkor látja, hova lőttél, amikor már ő is választott.';
  }

  @override
  String penalty_pre_dives_hint(String name) {
    return '$name csak akkor látja, merre vetődtél, amikor már ő is választott.';
  }

  @override
  String get penalty_pre_next => 'Jöhet a védés';

  @override
  String get penalty_pre_redo => 'Újra ezt az ötöt';

  @override
  String get penalty_sent_title => 'Elküldtük!';

  @override
  String penalty_sent_wait(String name, int hours) {
    return '$name $hours óráig válaszolhat. Szólunk, ha megvan az eredmény, és vissza is nézheted.';
  }

  @override
  String penalty_sent_open(String name) {
    return '$name még nem válaszolt. Szólunk, ha megvan az eredmény.';
  }

  @override
  String get penalty_meanwhile => 'Addig játszom a gép ellen';

  @override
  String get penalty_back => 'Vissza a játékokhoz';

  @override
  String get penalty_replay => 'Visszanézem';

  @override
  String get penalty_replay_text => 'Így zajlott a párbajotok. Most csak nézned kell.';

  @override
  String get penalty_skip => 'Az eredményhez';

  @override
  String get penalty_robot_won => '„Ez biztos programhiba volt.”';

  @override
  String get penalty_robot_lost => '„Bip-bop. Legközelebb ne mindig ugyanoda lőj!”';

  @override
  String get penalty_xp_won => 'A nap első győzelme';

  @override
  String get penalty_xp_next => 'Az első mai győzelmedért jár majd';

  @override
  String get penalty_rematch => 'Visszavágó';

  @override
  String get penalty_other_opponent => 'Másik ellenfél';

  @override
  String event_penalty_body(String code) {
    String _temp0 = intl.Intl.selectLogic(
      code,
      {
        'invited': 'Egy barátod tizenegyespárbajra hívott.',
        'invited_live': 'Egy barátod most rád vár egy tizenegyespárbajra!',
        'won': 'Megnyerted a párbajt!',
        'lost': 'Elvesztetted a párbajt.',
        'draw': 'Döntetlen lett a párbaj.',
        'expired': 'A párbajodra nem jött időben válasz.',
        'other': 'Tizenegyespárbaj',
      },
    );
    return '$_temp0';
  }

  @override
  String shop_week_penalties(int count, int max) {
    return 'Gyors játék: $count/$max';
  }

  @override
  String get more_less_title => 'Több vagy kevesebb?';

  @override
  String get more_less_hint => 'Kinek van több gólja? Tíz kérdés, két félidő.';

  @override
  String get more_less_tag_time => '2 perc';

  @override
  String get more_less_tag_players => '2–8 játékos';

  @override
  String get more_less_tag_skill => 'Tudás';

  @override
  String get more_less_machine_ready => 'Mindig ráér';

  @override
  String get more_less_machine_used => 'Mára elfogytak a játékaid a gép ellen';

  @override
  String get more_less_friends => 'Barátok ellen';

  @override
  String more_less_friends_hint(int hours) {
    return 'Többet is választhatsz, legfeljebb hetet. Aki most nincs itt, $hours óráig pótolhatja.';
  }

  @override
  String get more_less_here => 'Itt van';

  @override
  String get more_less_away => 'Nincs itt';

  @override
  String get more_less_league => 'Melyik bajnokságból?';

  @override
  String get more_less_any_league => 'Bármelyik';

  @override
  String get more_less_choose_friend => 'Válassz legalább egy barátot!';

  @override
  String more_less_play_friends(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Játék $count baráttal',
      one: 'Játék egy baráttal',
    );
    return '$_temp0';
  }

  @override
  String get more_less_no_data => 'Most még nincs elég adat a kérdésekhez. Nézz vissza később!';

  @override
  String get more_less_load_error => 'A játékot nem sikerült betölteni.';

  @override
  String get more_less_not_found => 'Ez a játék már nem elérhető.';

  @override
  String more_less_error_limit(int limit) {
    return 'Egy nap legfeljebb $limit játékot kezdhetsz a gép ellen.';
  }

  @override
  String more_less_error_open(String name) {
    return '$name még nem válaszolt az előző meghívásodra.';
  }

  @override
  String more_less_error_declined(String name) {
    return '$name ma már nem ér rá. Próbáld holnap!';
  }

  @override
  String more_less_half(int half) {
    String _temp0 = intl.Intl.pluralLogic(
      half,
      locale: localeName,
      other: 'Ráadás',
      two: '2. félidő',
      one: '1. félidő',
    );
    return '$_temp0';
  }

  @override
  String more_less_topic(String topic) {
    String _temp0 = intl.Intl.selectLogic(
      topic,
      {
        'goals_for': 'Lőtt gólok',
        'goals_against': 'Kapott gólok',
        'won': 'Győzelmek',
        'drawn': 'Döntetlenek',
        'lost': 'Vereségek',
        'points': 'Pontok',
        'home_goals': 'Otthon lőtt gólok',
        'away_goals': 'Idegenben lőtt gólok',
        'home_won': 'Otthoni győzelmek',
        'away_won': 'Idegenbeli győzelmek',
        'last5_goals': 'Gólok az utolsó öt meccsen',
        'other': 'Góllövők',
      },
    );
    return '$_temp0';
  }

  @override
  String more_less_season(String isPrevious) {
    String _temp0 = intl.Intl.selectLogic(
      isPrevious,
      {
        'true': 'Az előző szezonban',
        'other': 'Ebben a szezonban',
      },
    );
    return '$_temp0';
  }

  @override
  String more_less_ask(String topic, String season, String name) {
    String _temp0 = intl.Intl.selectLogic(
      topic,
      {
        'goals_for': '$season több gólt lőtt $name, vagy kevesebbet?',
        'goals_against': '$season több gólt kapott $name, vagy kevesebbet?',
        'won': '$season többször nyert $name, vagy kevesebbszer?',
        'drawn': '$season többször játszott döntetlent $name, vagy kevesebbszer?',
        'lost': '$season többször kapott ki $name, vagy kevesebbszer?',
        'points': '$season több pontot szerzett $name, vagy kevesebbet?',
        'home_goals': '$season otthon több gólt lőtt $name, vagy kevesebbet?',
        'away_goals': '$season idegenben több gólt lőtt $name, vagy kevesebbet?',
        'home_won': '$season otthon többször nyert $name, vagy kevesebbszer?',
        'away_won': '$season idegenben többször nyert $name, vagy kevesebbszer?',
        'last5_goals': 'Az utolsó öt meccsén több gólt lőtt $name, vagy kevesebbet?',
        'other': '$season több gólt lőtt $name, vagy kevesebbet?',
      },
    );
    return '$_temp0';
  }

  @override
  String more_less_only_league(String league) {
    return '$league, csak a bajnoki meccsek';
  }

  @override
  String get more_less_more => 'Több';

  @override
  String get more_less_less => 'Kevesebb';

  @override
  String get more_less_captain => 'Kapitányi karszalag';

  @override
  String get more_less_captain_short => 'Kapitányi karszalag: dupla gól';

  @override
  String get more_less_captain_hint => 'Ez a válaszod két gólt ér.';

  @override
  String get more_less_captain_used => 'Erre a félidőre elhasználtad.';

  @override
  String get more_less_keys => 'Billentyűzeten a fel és a le nyíllal is válaszolhatsz.';

  @override
  String get more_less_reveal => 'Lássuk!';

  @override
  String get more_less_wait_others => 'A többiek még gondolkodnak…';

  @override
  String more_less_values(String second, int secondValue, String first, int firstValue) {
    return '$second $secondValue, $first $firstValue';
  }

  @override
  String more_less_pile(String name, int value) {
    return '$name: $value';
  }

  @override
  String more_less_pile_hidden(String name) {
    return '$name: ?';
  }

  @override
  String get more_less_right => 'Eltaláltad!';

  @override
  String get more_less_right_captain => 'Dupla gól!';

  @override
  String get more_less_wrong => 'Nem talált!';

  @override
  String get more_less_too_late => 'Lejárt az idő!';

  @override
  String get more_less_robot_right_1 => 'Ezt én is tudtam!';

  @override
  String get more_less_robot_right_2 => 'Bip-bop, megvan.';

  @override
  String get more_less_robot_right_3 => 'Kiszámoltam mindent.';

  @override
  String get more_less_robot_wrong_1 => 'Hibás adat. Biztosan.';

  @override
  String get more_less_robot_wrong_2 => 'Ezt nem tanították nekem.';

  @override
  String get more_less_robot_wrong_3 => 'Újraszámolom…';

  @override
  String more_less_said(String choice, String name, String isRight) {
    String _temp0 = intl.Intl.selectLogic(
      choice,
      {
        'more': '$name többet mondott',
        'less': '$name kevesebbet mondott',
        'other': '$name nem válaszolt',
      },
    );
    String _temp1 = intl.Intl.selectLogic(
      isRight,
      {
        'true': ', és eltalálta.',
        'other': '.',
      },
    );
    return '$_temp0$_temp1';
  }

  @override
  String more_less_later(String name) {
    return '$name később ugyanezt a kérdést kapja.';
  }

  @override
  String get more_less_later_all => 'A többiek később ugyanezt a kérdést kapják.';

  @override
  String get more_less_all_right => 'Mindenki más is eltalálta.';

  @override
  String get more_less_only_you => 'Csak te találtad el!';

  @override
  String get more_less_nobody => 'Senki nem találta el!';

  @override
  String more_less_some_right(int count) {
    return '$count játékos eltalálta rajtad kívül.';
  }

  @override
  String get more_less_you => 'Te';

  @override
  String get more_less_later_short => 'később jön';

  @override
  String get more_less_somebody => 'Egy játékos';

  @override
  String more_less_score_label(int mine, int theirs) {
    return 'Állás: $mine–$theirs';
  }

  @override
  String more_less_goals(int count) {
    return '$count gól';
  }

  @override
  String get more_less_leading => 'Te vezetsz!';

  @override
  String get more_less_level => 'Fej fej mellett!';

  @override
  String get more_less_behind => 'Még fordíthatsz!';

  @override
  String more_less_have_goals(int count) {
    return '$count gólod van';
  }

  @override
  String get more_less_next_half => 'A második félidőben';

  @override
  String get more_less_next_extra => 'Döntetlen! Jön a ráadás';

  @override
  String get more_less_go_second => 'Mehet a második félidő';

  @override
  String get more_less_go_extra => 'Mehet a ráadás';

  @override
  String get more_less_starts_soon => 'Mindjárt kezdődik…';

  @override
  String get more_less_ready => 'Kezdhetjük?';

  @override
  String more_less_ready_text(int seconds) {
    return 'Minden kérdésre $seconds másodperced van. Az óra akkor indul, amikor a gombra koppintasz.';
  }

  @override
  String get more_less_start => 'Kezdjük!';

  @override
  String get more_less_continue => 'Folytatom';

  @override
  String get more_less_lobby_title => 'Szóltunk a barátaidnak';

  @override
  String get more_less_lobby_text => 'Akik itt vannak, veled együtt játszanak. A többiek később pótolják.';

  @override
  String get more_less_lobby_wait => 'Megvárjuk, amíg mindenki válaszol, vagy a szervező elindítja.';

  @override
  String get more_less_lobby_ready => 'Kész';

  @override
  String get more_less_lobby_waiting => 'Rá várunk…';

  @override
  String get more_less_lobby_later => 'Később pótolja';

  @override
  String get more_less_lobby_declined => 'Most nem ér rá';

  @override
  String get more_less_cancel => 'Mégsem játszom';

  @override
  String more_less_invited(String name) {
    return '$name játszani hív!';
  }

  @override
  String more_less_invited_live(String name) {
    return '$name most itt van, és rád vár. Tíz kérdés, két félidő.';
  }

  @override
  String get more_less_invited_text => 'Tíz kérdés, két félidő. Mindenki ugyanazokat a kérdéseket kapja.';

  @override
  String get more_less_accept => 'Jöhet!';

  @override
  String get more_less_decline => 'Most nem';

  @override
  String get more_less_cancelled => 'Ez a játék elmaradt';

  @override
  String get more_less_cancelled_text => 'Senki nem tudott csatlakozni, vagy a szervező lemondta.';

  @override
  String get more_less_missed => 'Erről most lemaradtál';

  @override
  String get more_less_missed_text => 'Lejárt az idő, vagy nemet mondtál. A következőn ott lehetsz!';

  @override
  String more_less_sent_title(int count) {
    return '$count gólt szereztél!';
  }

  @override
  String more_less_sent_text(String time) {
    return 'A többiek még játszanak, erre legkésőbb $time múlva jön eredmény. Szólunk, ha megvan.';
  }

  @override
  String get more_less_sent_soon => 'A többiek még játszanak. Szólunk, ha megvan az eredmény.';

  @override
  String more_less_sent_hours(int hours) {
    return '$hours óra';
  }

  @override
  String get more_less_meanwhile => 'Addig játszom a gép ellen';

  @override
  String get more_less_back => 'Vissza a játékokhoz';

  @override
  String get more_less_won_group => 'Te nyertél!';

  @override
  String get more_less_won_shared => 'Holtversenyben az élen!';

  @override
  String more_less_place(int place, String name) {
    return '$place. lettél, $name nyert';
  }

  @override
  String get more_less_robot_won => '„Bip-bop. A tabella biztosan elromlott.”';

  @override
  String get more_less_robot_lost => '„Majd legközelebb. Vagy nem.”';

  @override
  String get more_less_rematch => 'Visszavágó';

  @override
  String get more_less_again => 'Újra ugyanezekkel';

  @override
  String get more_less_other_opponent => 'Másik ellenfél';

  @override
  String more_less_status_waiting(String time) {
    return 'Több vagy kevesebb? $time';
  }

  @override
  String get more_less_status_open => 'Több vagy kevesebb? Folytathatod!';

  @override
  String get more_less_status_sent => 'Több vagy kevesebb? A többiek jönnek';

  @override
  String get more_less_status_lobby => 'Több vagy kevesebb? Mindjárt kezdődik';

  @override
  String more_less_versus_group(int count) {
    return 'Te és $count barátod';
  }

  @override
  String get more_less_play => 'Játszom!';

  @override
  String event_more_less_body(String code) {
    String _temp0 = intl.Intl.selectLogic(
      code,
      {
        'invited': 'Egy barátod játszani hív: Több vagy kevesebb?',
        'invited_live': 'Egy barátod most rád vár: Több vagy kevesebb?',
        'won': 'Megnyerted a játékot!',
        'lost': 'Megvan a játékotok eredménye. Most nem te nyertél.',
        'draw': 'Döntetlen lett a játékotok.',
        'expired': 'Senki nem ért rá a játékodra.',
        'other': 'Több vagy kevesebb?',
      },
    );
    return '$_temp0';
  }

  @override
  String get card_battle_title => 'Focikártya-csata';

  @override
  String get card_battle_hint => 'Öt lap, három téma. Kinek jön ki jobban?';

  @override
  String get card_battle_tag_time => '3 perc';

  @override
  String get card_battle_tag_players => '2 játékos';

  @override
  String get card_battle_tag_skill => 'Taktika';

  @override
  String get card_battle_league_title => 'Melyik bajnokság lapjaival?';

  @override
  String get card_battle_send => 'Kihívom';

  @override
  String card_battle_away_hint(int hours) {
    return 'Ha a barátod nincs itt, felváltva léptek. Egy lépésre $hours óra van.';
  }

  @override
  String get card_battle_no_data => 'Most nincs elég adat a kártyákhoz. Nézz vissza később!';

  @override
  String get card_battle_error_open => 'Már van egy nyitott játékotok. Előbb azt fejezzétek be!';

  @override
  String card_battle_round(int round) {
    return '$round. kör';
  }

  @override
  String card_battle_topic(String topic) {
    String _temp0 = intl.Intl.selectLogic(
      topic,
      {
        'goals': 'Lőtt gólok',
        'form': 'Forma',
        'won': 'Győzelmek',
        'other': 'Helyezés',
      },
    );
    return '$_temp0';
  }

  @override
  String card_battle_topic_short(String topic) {
    String _temp0 = intl.Intl.selectLogic(
      topic,
      {
        'goals': 'Gólok',
        'form': 'Forma',
        'won': 'Győzelem',
        'other': 'Helyezés',
      },
    );
    return '$_temp0';
  }

  @override
  String card_battle_place(int place) {
    return '$place.';
  }

  @override
  String card_battle_rule(String topic) {
    String _temp0 = intl.Intl.selectLogic(
      topic,
      {
        'goals': 'Ebben a szezonban ki lőtt több gólt?',
        'form': 'Az utolsó 5 bajnokin ki szerzett több pontot?',
        'other': 'Ki áll előrébb a tabellán?',
      },
    );
    return '$_temp0';
  }

  @override
  String card_battle_rule_previous(String topic) {
    String _temp0 = intl.Intl.selectLogic(
      topic,
      {
        'goals': 'Az előző szezonban ki lőtt több gólt?',
        'won': 'Az előző szezonban ki nyert több meccset?',
        'other': 'Az előző szezonban ki végzett előrébb?',
      },
    );
    return '$_temp0';
  }

  @override
  String card_battle_league(String league, String isPrevious) {
    String _temp0 = intl.Intl.selectLogic(
      isPrevious,
      {
        'true': 'az előző szezon',
        'other': 'ez a szezon',
      },
    );
    return '$league, $_temp0, csak a bajnoki meccsek';
  }

  @override
  String card_battle_deal_title(String topic) {
    return 'Az utolsó kör témája: $topic';
  }

  @override
  String get card_battle_deal_text => 'Tegyél el rá egy jó lapot!';

  @override
  String get card_battle_last_topic => 'Az utolsó kör témája:';

  @override
  String get card_battle_your_call => 'Te választasz témát!';

  @override
  String get card_battle_pick_card => 'Bökj arra a lapra, amelyiket leteszed!';

  @override
  String card_battle_what_for(String name) {
    return 'Miben mérkőzzön $name?';
  }

  @override
  String get card_battle_used => 'már volt';

  @override
  String card_battle_their_call(String name) {
    return '$name választ témát…';
  }

  @override
  String get card_battle_their_call_text => 'Utána te is leteszel egy lapot.';

  @override
  String get card_battle_wait => 'Várj egy kicsit!';

  @override
  String card_battle_has_laid(String name) {
    return '$name választott, és már letette a lapját.';
  }

  @override
  String get card_battle_has_laid_machine => 'A gép választott, és már letette a lapját.';

  @override
  String card_battle_their_card(String name) {
    return '$name lapot választ…';
  }

  @override
  String get card_battle_their_card_machine => 'A gép lapot választ…';

  @override
  String get card_battle_reveal => 'Lássuk a lapokat!';

  @override
  String get card_battle_one_left => 'Mindkettőtöknél egy lap maradt!';

  @override
  String get card_battle_slot => 'Ide jön a lapod';

  @override
  String get card_battle_you_next => 'Te jössz!';

  @override
  String card_battle_they_next(String name) {
    return '$name jön';
  }

  @override
  String card_battle_worth(int points) {
    return 'Ez a kör $points pontot ér';
  }

  @override
  String card_battle_score(int first, int second) {
    return '$first–$second';
  }

  @override
  String card_battle_draw(String values, int points) {
    return '$values, egyforma! A következő kör $points pontot ér.';
  }

  @override
  String card_battle_draw_last(String values, String name) {
    return '$values, egyforma. A helyezés dönt: $name áll előrébb.';
  }

  @override
  String card_battle_places(String isPrevious, String first, int firstPlace, String second, int secondPlace) {
    String _temp0 = intl.Intl.selectLogic(
      isPrevious,
      {
        'true': '$first a $firstPlace., $second a $secondPlace. helyen végzett',
        'other': '$first a $firstPlace., $second a $secondPlace. helyen áll',
      },
    );
    return '$_temp0';
  }

  @override
  String card_battle_better(String topic, String values, String name) {
    String _temp0 = intl.Intl.selectLogic(
      topic,
      {
        'goals': '$values: $name lőtt több gólt',
        'won': '$values: $name nyert többször',
        'other': '$values: $name van jobb formában',
      },
    );
    return '$_temp0';
  }

  @override
  String get card_battle_yours => 'Tiéd a kör!';

  @override
  String get card_battle_robots => 'A gépé a kör!';

  @override
  String card_battle_theirs(String name) {
    return '$name viszi a kört!';
  }

  @override
  String get card_battle_even => 'Egyforma!';

  @override
  String get card_battle_robot_won_1 => 'Ezt kiszámoltam.';

  @override
  String get card_battle_robot_won_2 => 'Bip-bop, az enyém!';

  @override
  String get card_battle_robot_won_3 => 'Pont így terveztem.';

  @override
  String get card_battle_robot_lost_1 => 'Hibás lapot kaptam. Biztosan.';

  @override
  String get card_battle_robot_lost_2 => 'Újrakeverést kérek!';

  @override
  String get card_battle_robot_lost_3 => 'Ezt nem tanították nekem.';

  @override
  String get card_battle_robot_even => 'Ezt a gép sem látta előre.';

  @override
  String card_battle_card(String name, int goals, String formKind, int form, int place) {
    String _temp0 = intl.Intl.selectLogic(
      formKind,
      {
        'won': '$form győzelem',
        'other': 'forma $form pont',
      },
    );
    return '$name: $goals gól, $_temp0, $place. hely';
  }

  @override
  String get card_battle_card_back => 'Letett lap';

  @override
  String card_battle_invited(String name) {
    return '$name kihívott!';
  }

  @override
  String card_battle_invited_live(String name) {
    return '$name most itt van, és rád vár. Öt lap, három téma, három pontig.';
  }

  @override
  String card_battle_invited_text(int hours) {
    return 'Öt lap, három téma, három pontig. Felváltva léptek, egy lépésre $hours óra van. Aki nem lép időben, az veszít.';
  }

  @override
  String get card_battle_waiting_title => 'Szóltunk neki';

  @override
  String card_battle_waiting_text(String name) {
    return 'Amint $name elfogadja, kezdődik a játék. Maradj itt!';
  }

  @override
  String get card_battle_begin => 'Kezdem nélküle';

  @override
  String card_battle_sent_title(String name) {
    return 'Most $name jön';
  }

  @override
  String card_battle_sent_text(String time) {
    return 'Még $time van a lépésre. Szólunk, ha te következel.';
  }

  @override
  String card_battle_sent_hours(int hours) {
    return '$hours óra';
  }

  @override
  String get card_battle_sent_soon => 'Szólunk, ha te következel.';

  @override
  String get card_battle_over => 'Ez a játék elmaradt';

  @override
  String get card_battle_over_text => 'Lejárt az idő, vagy valaki most nem ért rá.';

  @override
  String card_battle_last_card(String name) {
    return 'A döntő lap: $name';
  }

  @override
  String card_battle_timeout_won(String name) {
    return '$name nem lépett időben.';
  }

  @override
  String get card_battle_timeout_lost => 'Lejárt az időd, mielőtt léptél volna.';

  @override
  String card_battle_status_waiting(String time) {
    return 'Focikártya-csata, $time';
  }

  @override
  String get card_battle_status_open => 'Focikártya-csata. Folytathatod!';

  @override
  String get card_battle_status_sent => 'Focikártya-csata. A barátod jön';

  @override
  String get card_battle_play => 'Lapot teszek!';

  @override
  String event_card_battle_body(String code) {
    String _temp0 = intl.Intl.selectLogic(
      code,
      {
        'invited': 'Egy barátod kihívott Focikártya-csatára.',
        'invited_live': 'Egy barátod most rád vár egy Focikártya-csatára!',
        'your_turn': 'Lépett a barátod, te jössz!',
        'won': 'Megnyerted a Focikártya-csatát!',
        'lost': 'Vége a Focikártya-csatának. Most nem te nyertél.',
        'declined': 'A barátod most nem ér rá.',
        'expired': 'A kihívásodra nem jött időben válasz.',
        'other': 'Focikártya-csata',
      },
    );
    return '$_temp0';
  }

  @override
  String get football_quiz_title => 'Focikvíz';

  @override
  String get football_quiz_hint => 'Hívd ki a barátaidat öt focis kérdésre!';

  @override
  String get football_quiz_invite => 'Barátok kihívása';

  @override
  String football_quiz_friends_hint(int hours) {
    return 'Válassz legfeljebb hét barátot. Mindenkinek $hours órája van ugyanarra az öt kérdésre.';
  }

  @override
  String get football_quiz_games => 'Focikvíz-kihívásaid';

  @override
  String get football_quiz_invited => 'Meghívás';

  @override
  String football_quiz_invited_by(String name) {
    return '$name Focikvízre hívott.';
  }

  @override
  String get football_quiz_accept => 'Jöhet az öt kérdés!';

  @override
  String get football_quiz_declined => 'Kihagyta';

  @override
  String get football_quiz_playing => 'Játékban';

  @override
  String get football_quiz_waiting => 'Te kész vagy, a többiek még játszhatnak.';

  @override
  String get football_quiz_player_done => 'Végigjátszotta';

  @override
  String get football_quiz_player_missed => 'Kifutott az időből';

  @override
  String get football_quiz_expired => 'Ez a kihívás nálad eredmény nélkül zárult.';

  @override
  String get football_quiz_won => 'Megnyerted a Focikvízt!';

  @override
  String get football_quiz_lost => 'Ezúttal más találta el a legtöbbet.';

  @override
  String get football_quiz_draw => 'Holtverseny az első helyen!';

  @override
  String football_quiz_deadline(String date, String time) {
    return 'Határidő: $date, $time';
  }

  @override
  String get football_quiz_already_open => 'Valaki már kapott tőled nyitott Focikvíz-meghívást.';

  @override
  String get football_quiz_invite_unavailable => 'Valakit most nem tudsz kihívni. Frissítsd a barátlistát, és próbáld újra.';

  @override
  String football_quiz_correct_option(String option) {
    return 'Helyes válasz: $option';
  }

  @override
  String football_quiz_your_option(String option) {
    return 'A te válaszod: $option';
  }

  @override
  String football_quiz_machine_option(String option) {
    return 'A gép válasza: $option';
  }

  @override
  String football_quiz_sudden_death(int score) {
    return 'Hirtelen halál ($score–$score) · A következő különbség dönt!';
  }

  @override
  String football_quiz_sudden_question(int round) {
    return 'Hirtelen halál · $round. ráadáskérdés';
  }

  @override
  String get football_quiz_next_question => 'Következő';

  @override
  String get football_quiz_see_result => 'Eredmény';

  @override
  String get football_quiz_right => 'Helyes!';

  @override
  String get football_quiz_wrong => 'Nem talált';

  @override
  String football_quiz_review_toggle(int count) {
    return 'Kérdések visszanézése ($count)';
  }

  @override
  String event_football_quiz_body(String code) {
    String _temp0 = intl.Intl.selectLogic(
      code,
      {
        'invited': 'Focikvízre hívtak. Öt kérdés, benne vagy?',
        'won': 'Megnyerted a Focikvízt!',
        'lost': 'Megvan a Focikvíz eredménye.',
        'draw': 'Holtverseny lett a Focikvízben.',
        'expired': 'Lejárt a Focikvíz-kihívás.',
        'other': 'Hír érkezett a Focikvízről.',
      },
    );
    return '$_temp0';
  }

  @override
  String get football_quiz_empty => 'Még nincs elég kérdés egy körhöz.';

  @override
  String football_quiz_progress(int position, int total) {
    return '$position. kérdés / $total';
  }

  @override
  String football_quiz_score(int score, int total) {
    return 'Helyes válaszok: $score/$total';
  }

  @override
  String get football_quiz_import_hint => 'Illessz be 1–250 kétnyelvű kérdést JSON-tömbként. A meglévő azonosítók frissülnek. Az active: false állapot kiveszi a kérdést a következő körökből.';

  @override
  String get football_quiz_import_json => 'Kérdéscsomag (JSON)';

  @override
  String get football_quiz_import_submit => 'Kérdések feltöltése';

  @override
  String football_quiz_import_done(int count) {
    return 'Mentett kérdések: $count';
  }

  @override
  String get football_quiz_import_invalid => 'Adj meg egy érvényes, 1–250 kérdést tartalmazó JSON-tömböt.';

  @override
  String football_quiz_import_row(int row) {
    return 'A(z) $row. kérdésben hibás vagy ismétlődő adat van. A csomag mentése elmaradt.';
  }

  @override
  String get football_quiz_import_failed => 'Nem sikerült feltölteni a kérdéseket. Próbáld újra.';

  @override
  String get football_quiz_export_download => 'Kérdésbank letöltése (JSON)';

  @override
  String get football_quiz_export_failed => 'Nem sikerült letölteni a kérdésbankot. Próbáld újra.';

  @override
  String get play_all_quick_games => 'Összes játék';

  @override
  String get play_quick_games_empty => 'Most nincs elérhető gyors játék.';
}
