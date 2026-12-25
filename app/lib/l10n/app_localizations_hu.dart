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
  String get loginSubtitle => 'Lépj be a Tipsterino fiókodba.';

  @override
  String get registerTitle => 'Regisztráció';

  @override
  String get registerSubtitle => 'Hozz létre egy Tipsterino fiókot.';

  @override
  String get emailLabel => 'Email cím';

  @override
  String get passwordLabel => 'Jelszó';

  @override
  String get passwordRepeatLabel => 'Jelszó megerősítése';

  @override
  String get enterPasswordError => 'Add meg a jelszót';

  @override
  String get invalidEmailError => 'Érvényes email címet adj meg';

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
  String get authGenericError => 'Hitelesítési hiba';

  @override
  String get registerSuccess => 'Fiókod elkészült! Ellenőrizd az emailed.';

  @override
  String get homeTab => 'Kezdőlap';

  @override
  String get settingsTab => 'Beállítások';

  @override
  String get logoutLabel => 'Kijelentkezés';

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
  String get auth_nickname_help => '3-20 karakter, kisbetű, szám, pont vagy alulvonás.';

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
  String get auth_avatar_change => 'Változtatás';

  @override
  String get auth_avatar_sheet_title => 'Avatar választás';

  @override
  String get auth_consent_title => 'Hozzájárulás';

  @override
  String get auth_consent_terms_label => 'Elfogadom az ÁSZF-et';

  @override
  String get auth_consent_privacy_label => 'Elfogadom az Adatkezelési szabályzatot';

  @override
  String get auth_signup_submit => 'Fiók létrehozása';

  @override
  String get auth_signup_submit_loading => 'Fiók létrehozása...';

  @override
  String get auth_signup_submit_error => 'Nem sikerült a fiók létrehozása';

  @override
  String get auth_verify_pending_title => 'Ellenőrizd az emailed';

  @override
  String auth_verify_pending_body(Object email) {
    return 'Küldtünk egy megerősítő linket erre az email címre: $email. Kérjük, erősítsd meg a folytatáshoz.';
  }

  @override
  String get auth_verify_pending_back_to_login => 'Vissza a bejelentkezéshez';

  @override
  String get auth_verify_pending_resend => 'Újraküldés';

  @override
  String get auth_verify_pending_resend_sent => 'Megerősítő email elküldve';

  @override
  String auth_verify_pending_resend_cooldown(Object seconds) {
    return 'Újraküldés ${seconds}s múlva';
  }

  @override
  String get auth_callback_title => 'Hitelesítés visszahívás';

  @override
  String get auth_callback_processing => 'Hitelesítési visszahívás feldolgozása...';

  @override
  String get auth_callback_success => 'Hitelesítés sikeres';

  @override
  String get auth_callback_continue => 'Folytatás';

  @override
  String get auth_callback_expired => 'A link lejárt vagy érvénytelen.';

  @override
  String get auth_callback_error_generic => 'Nem sikerült befejezni a hitelesítést. Próbáld újra.';

  @override
  String get auth_callback_resend => 'Újraküldés';

  @override
  String auth_callback_error(Object error) {
    return 'Hiba a visszahívás során: $error';
  }

  @override
  String get auth_callback_back_to_login => 'Vissza a bejelentkezéshez';

  @override
  String get betsTab => 'Szelvények';

  @override
  String get matchesTab => 'Meccsek';

  @override
  String get matches_refresh => 'Frissítés';

  @override
  String get matches_retry => 'Újra';

  @override
  String get matches_load_error => 'Nem sikerült betölteni a meccseket. Ellenőrizd a kapcsolatot, és próbáld újra.';

  @override
  String get matches_empty => 'A következő 7 napban nincs meccs.';

  @override
  String get matches_empty_filtered => 'Nincs a szűrőknek megfelelő meccs.';

  @override
  String get matches_filter_all_days => 'Minden nap';

  @override
  String get matches_filter_all_leagues => 'Minden bajnokság';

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
  String get forumTab => 'Fórum';

  @override
  String get profileTab => 'Profil';

  @override
  String get guestInfoTitle => 'Vendég információ';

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
  String get homeAuthPlaceholder => 'Felhasználói statisztikák hamarosan.';

  @override
  String get eventsInboxTitle => 'Események';

  @override
  String get eventsInboxEntry => 'Események';

  @override
  String get eventsEmptyTitle => 'Még nincs esemény';

  @override
  String get eventsEmptyBody => 'Az események itt jelennek meg, amint történik valami.';

  @override
  String get eventsFilterAll => 'Mind';

  @override
  String get eventsFilterCredits => 'Jóváírások';

  @override
  String get eventsFilterChallenges => 'Kihívások';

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
    return '$amount TippCoin jóváírás a regisztrációért.';
  }

  @override
  String get event_daily_bonus_title => 'Napi bónusz';

  @override
  String event_daily_bonus_body(Object amount) {
    return 'Napi bónusz jóváírva: +$amount TippCoin.';
  }

  @override
  String get daily_bonus_title => 'Napi bónusz';

  @override
  String get daily_bonus_body_available => 'Igényeld a napi TippCoin jutalmad.';

  @override
  String daily_bonus_body_claimed(Object time) {
    return 'Ma már igényelted. A következő időpontja: $time.';
  }

  @override
  String get daily_bonus_body_disabled => 'A napi bónusz jelenleg nem aktív.';

  @override
  String get daily_bonus_body_not_verified => 'Email megerősítése szükséges a napi bónusz igényléséhez.';

  @override
  String get daily_bonus_body_profile_incomplete => 'Profil kitöltése szükséges a napi bónusz igényléséhez.';

  @override
  String get daily_bonus_cta_claim => 'Igénylés';

  @override
  String get daily_bonus_cta_claimed => 'Igényelve';

  @override
  String daily_bonus_snackbar_granted(Object amount) {
    return 'Napi bónusz jóváírva: +$amount TippCoin!';
  }

  @override
  String get daily_bonus_body_not_configured => 'A napi bónusz nem elérhető (nincs beállítva).';

  @override
  String get daily_bonus_body_rate_limited => 'Túl sok igénylési kísérlet történt. Próbáld újra hamarosan.';

  @override
  String get daily_bonus_body_offline => 'Úgy tűnik, nincs internetkapcsolat. Próbáld újra.';

  @override
  String get daily_bonus_cta_retry => 'Újrapróbálás';

  @override
  String daily_bonus_body_available_amount(Object amount) {
    return 'Igényeld a mai $amount TippCoint.';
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
  String get chat_title => 'Csevegés';

  @override
  String get chat_message_hint => 'Írj üzenetet...';

  @override
  String get chat_empty_state => 'Még nincs üzenet';

  @override
  String get chat_error_empty => 'Üres üzenet nem küldhető.';

  @override
  String get chat_error_too_long => 'Az üzenet túl hosszú (max 2000 karakter).';

  @override
  String get chat_error_not_friends => 'Csak a barátaidnak küldhetsz üzenetet.';

  @override
  String get chat_error_generic => 'Az üzenet küldése sikertelen. Próbáld újra.';

  @override
  String get friends_title => 'Barátok';

  @override
  String get friends_search_placeholder => 'Keresés nicknév alapján...';

  @override
  String get friends_search_clear => 'Keresés törlése';

  @override
  String get friends_search_no_results => 'Nincs találat';

  @override
  String get friends_section_friends => 'Barátok';

  @override
  String get friends_empty_state => 'Még nincs barátod. Keress profilokat, és adj hozzá barátokat.';

  @override
  String get friends_requests_title => 'Bejövő kérések';

  @override
  String get friends_requests_empty => 'Nincs bejövő kérés';

  @override
  String get friends_request_subtitle => 'barátkozni szeretne';

  @override
  String get friends_send_request => 'Barátkérés küldése';

  @override
  String get friends_accept => 'Elfogadás';

  @override
  String get friends_decline => 'Elutasítás';

  @override
  String get friends_open_chat => 'Csevegés megnyitása';

  @override
  String get friends_remove => 'Barát eltávolítása';

  @override
  String get friends_remove_confirm_title => 'Barát eltávolítása?';

  @override
  String friends_remove_confirm_message(Object nickname) {
    return 'Biztosan el szeretnéd távolítani $nickname barátait?';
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
  String get friends_remove_error => 'A barát eltávolítása sikertelen';

  @override
  String get friends_request_error => 'A kérés feldolgozása sikertelen';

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
  String get friends_error_request_exists => 'Már küldtél kérést ennek a felhasználónak.';

  @override
  String get friends_error_incoming_exists => 'Ez a felhasználó már küldött neked kérést.';

  @override
  String get friends_error_request_missing => 'A kérés nem található.';

  @override
  String get friends_error_not_pending => 'Ez a kérés már nem függőben.';

  @override
  String get friends_error_not_found => 'A barátság nem található.';

  @override
  String get friends_error_generic => 'Valami hiba történt. Próbáld újra.';

  @override
  String get unknown_error_try_again => 'Hiba történt. Próbáld újra.';

  @override
  String get events_screen_refresh => 'Újrapróbálás';
}
