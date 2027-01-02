// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Tipsterino';

  @override
  String get loginTitle => 'Log in';

  @override
  String get loginSubtitle => 'Access your Tipsterino profile.';

  @override
  String get registerTitle => 'Register';

  @override
  String get registerSubtitle => 'Create a new Tipsterino account.';

  @override
  String get emailLabel => 'Email address';

  @override
  String get passwordLabel => 'Password';

  @override
  String get passwordRepeatLabel => 'Confirm password';

  @override
  String get enterPasswordError => 'Please enter a password';

  @override
  String get invalidEmailError => 'Please enter a valid email';

  @override
  String get passwordMismatchError => 'Passwords must match';

  @override
  String get logInButton => 'Log in';

  @override
  String get registerButton => 'Register';

  @override
  String get dontHaveAccountPrompt => 'Don\'t have an account? Register';

  @override
  String get alreadyHaveAccount => 'Already have an account? Log in';

  @override
  String get offlineNotice => 'Supabase not configured';

  @override
  String get offlineDescription => 'Define SUPABASE_URL and SUPABASE_ANON_KEY via --dart-define to enable authentication.';

  @override
  String get service_unavailable => 'The service is not available right now. Please try again later.';

  @override
  String get authGenericError => 'Authentication failed';

  @override
  String get auth_error_invalid_credentials => 'Wrong email address or password.';

  @override
  String get auth_error_email_not_confirmed => 'Confirm your email address first, using the message we sent you.';

  @override
  String get auth_error_try_later => 'Too many attempts. Try again later.';

  @override
  String get auth_error_connection => 'Could not connect. Check your internet connection and try again.';

  @override
  String get auth_password_show => 'Show password';

  @override
  String get auth_password_hide => 'Hide password';

  @override
  String get auth_forgot_password_link => 'Forgot password';

  @override
  String get auth_forgot_password_title => 'Request a new password';

  @override
  String get auth_forgot_password_body => 'Enter your email address and we will send you a link to set a new password.';

  @override
  String get auth_forgot_password_send => 'Send link';

  @override
  String auth_forgot_password_send_again(int seconds) {
    return 'Send again in $seconds s';
  }

  @override
  String get auth_forgot_password_sent => 'If there is an account with this address, we have sent the link.';

  @override
  String get auth_forgot_password_sent_app => 'If there is an account with this address, we have sent the link. Open it here, on this device, it does not work elsewhere.';

  @override
  String get auth_reset_password_title => 'New password';

  @override
  String get auth_reset_password_body => 'Choose a new password for your account.';

  @override
  String get auth_reset_password_new_label => 'New password';

  @override
  String get auth_reset_password_save => 'Save password';

  @override
  String get auth_reset_password_saved => 'Your new password is set and you are signed in.';

  @override
  String get auth_reset_password_same => 'The new password must differ from the old one.';

  @override
  String get auth_reset_password_weak => 'This password is too weak. Choose another one.';

  @override
  String get auth_reset_password_link_expired => 'The link has expired or was already used. It may also have been requested in the app on another device.';

  @override
  String get auth_reset_password_request_new => 'Request a new link';

  @override
  String get common_retry => 'Retry';

  @override
  String get common_cancel => 'Cancel';

  @override
  String get registerSuccess => 'Account created! Check your inbox for confirmation.';

  @override
  String get homeTab => 'Home';

  @override
  String get settingsTab => 'Settings';

  @override
  String get settings_language => 'Language';

  @override
  String get settings_language_system => 'Device language';

  @override
  String get settings_theme => 'Light or dark mode';

  @override
  String get settings_theme_system => 'Device setting';

  @override
  String get settings_theme_light => 'Light';

  @override
  String get settings_theme_dark => 'Dark';

  @override
  String get settings_private_profile => 'Private profile';

  @override
  String get settings_private_profile_info => 'Only your friends see your statistics.';

  @override
  String get settings_save_error => 'Saving failed. Please try again.';

  @override
  String get settings_terms => 'Terms of service';

  @override
  String get settings_privacy => 'Privacy policy';

  @override
  String get settings_contact => 'Contact';

  @override
  String get logoutLabel => 'Log out';

  @override
  String get delete_account_title => 'Delete account';

  @override
  String get delete_account_intro => 'Deletion is final and cannot be undone. This will happen:';

  @override
  String get delete_account_effect_data => 'Your profile, balance, friends and messages are deleted.';

  @override
  String get delete_account_effect_tickets => 'Your open tickets are cancelled and the stakes are not refunded.';

  @override
  String get delete_account_effect_nickname => 'Your nickname becomes free, someone else can register with it.';

  @override
  String get delete_account_password => 'Enter your password to delete the account';

  @override
  String get delete_account_confirm_title => 'Delete your account?';

  @override
  String get delete_account_confirm_body => 'We cannot restore it afterwards.';

  @override
  String get delete_account_confirm => 'Delete for good';

  @override
  String get delete_account_wrong_password => 'Wrong password, the account was not deleted.';

  @override
  String get delete_account_failed => 'Deletion failed. Check your connection and try again.';

  @override
  String get delete_account_done => 'Your account has been deleted.';

  @override
  String get common_next => 'Next';

  @override
  String get common_back => 'Back';

  @override
  String get common_coming_next => 'Coming next';

  @override
  String get auth_signup_step_account => 'Step 1 – Account';

  @override
  String get auth_signup_step_profile => 'Step 2 – Profile';

  @override
  String get auth_signup_step_consent => 'Step 3 – Consent';

  @override
  String get auth_password_rule_min_length => 'At least 8 characters';

  @override
  String get auth_password_rule_uppercase => 'Contains an uppercase letter';

  @override
  String get auth_password_rule_lowercase => 'Contains a lowercase letter';

  @override
  String get auth_password_rule_special => 'Contains a special character';

  @override
  String get common_done => 'Done';

  @override
  String get auth_nickname_label => 'Nickname';

  @override
  String get auth_nickname_help => '3-20 characters, lowercase letters, numbers, dot, or underscore.';

  @override
  String get auth_nickname_too_short => 'Enter at least 3 characters.';

  @override
  String get auth_nickname_checking => 'Checking availability...';

  @override
  String get auth_nickname_available => 'Nickname available';

  @override
  String get auth_nickname_unavailable => 'Nickname already taken';

  @override
  String get auth_nickname_error => 'Unable to verify nickname';

  @override
  String get auth_avatar_label => 'Avatar';

  @override
  String get auth_consent_title => 'Consent';

  @override
  String get auth_consent_terms_label => 'I agree to the Terms of Service';

  @override
  String get auth_consent_privacy_label => 'I agree to the Data Processing Policy';

  @override
  String get auth_consent_adult_label => 'I am at least 18 years old';

  @override
  String get auth_consent_open => 'Open';

  @override
  String get auth_signup_submit => 'Create account';

  @override
  String get auth_signup_submit_loading => 'Creating account...';

  @override
  String get auth_signup_submit_error => 'Unable to create account';

  @override
  String get auth_verify_pending_title => 'Verify your email';

  @override
  String auth_verify_pending_body(Object email) {
    return 'We sent a verification link to $email. Please confirm to continue.';
  }

  @override
  String get auth_verify_pending_back_to_login => 'Back to login';

  @override
  String get auth_verify_pending_resend => 'Resend verification';

  @override
  String get auth_verify_pending_resend_sent => 'If this address is still waiting for confirmation, the email is on its way.';

  @override
  String auth_verify_pending_resend_cooldown(Object seconds) {
    return 'Resend available in ${seconds}s';
  }

  @override
  String get auth_verify_request_title => 'New confirmation email';

  @override
  String get auth_verify_request_body => 'Enter the email address you signed up with, and we will send you a new link.';

  @override
  String get auth_callback_title => 'Confirm your email';

  @override
  String get auth_callback_processing => 'Confirming your email address…';

  @override
  String get auth_callback_success => 'Your account is ready, and you are signed in on this device. If you signed up on another one, sign in there with your email address and password.';

  @override
  String get auth_callback_sign_in_needed => 'Your account is ready and your email address is confirmed. You can sign in now.';

  @override
  String get auth_callback_continue => 'Continue';

  @override
  String get auth_callback_expired => 'This link no longer works: it has expired or was opened before. If you have already confirmed your address, just sign in. If not, request a new email.';

  @override
  String get auth_callback_error_generic => 'This link could not confirm your address. Try signing in, or request a new email.';

  @override
  String get auth_callback_resend => 'Send a new email';

  @override
  String get auth_callback_back_to_login => 'Back to login';

  @override
  String get betsTab => 'My tickets';

  @override
  String get matchesTab => 'Matches';

  @override
  String get matches_refresh => 'Refresh';

  @override
  String get matches_load_error => 'The matches could not be loaded.';

  @override
  String get matches_empty => 'There are no matches in the next 7 days.';

  @override
  String get matches_empty_filtered => 'No match fits the filters.';

  @override
  String get matches_filter_all_days => 'All days';

  @override
  String get matches_own_leagues => 'My leagues';

  @override
  String get matches_other_leagues => 'More leagues';

  @override
  String get matches_extra => 'Extra matches';

  @override
  String matches_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count matches',
      one: '1 match',
    );
    return '$_temp0';
  }

  @override
  String get leagues_title => 'Leagues';

  @override
  String get leagues_search => 'League or country';

  @override
  String get leagues_search_empty => 'No such league.';

  @override
  String get leagues_no_matches => 'no match within 7 days';

  @override
  String leagues_add(String league) {
    return 'Add to my leagues: $league';
  }

  @override
  String leagues_remove(String league) {
    return 'Remove from my leagues: $league';
  }

  @override
  String league_country(String code) {
    String _temp0 = intl.Intl.selectLogic(
      code,
      {
        'HU': 'Hungary',
        'EU': 'Europe',
        'GB_ENG': 'England',
        'GB_SCT': 'Scotland',
        'ES': 'Spain',
        'IT': 'Italy',
        'DE': 'Germany',
        'FR': 'France',
        'NL': 'Netherlands',
        'PT': 'Portugal',
        'TR': 'Turkey',
        'BE': 'Belgium',
        'AU': 'Australia',
        'NO': 'Norway',
        'SE': 'Sweden',
        'BR': 'Brazil',
        'US': 'USA',
        'AT': 'Austria',
        'CH': 'Switzerland',
        'DK': 'Denmark',
        'GR': 'Greece',
        'RO': 'Romania',
        'HR': 'Croatia',
        'SA': 'Saudi Arabia',
        'MX': 'Mexico',
        'AR': 'Argentina',
        'other': '',
      },
    );
    return '$_temp0';
  }

  @override
  String get admin_tab_leagues => 'Leagues';

  @override
  String get admin_league_on_info => 'Its matches appear within half an hour. Without odds from the source nobody can bet on them, so check here later.';

  @override
  String get admin_league_off_info => 'Its matches disappear from the list. The results of submitted tickets are still downloaded.';

  @override
  String get admin_league_reserve_info => 'Its matches appear only when one of the next 3 days has few. The limit is fill_days_below on the Settings tab. A match that appeared stays until its kickoff.';

  @override
  String get admin_league_on => 'On';

  @override
  String get admin_league_reserve => 'Reserve';

  @override
  String get admin_league_off => 'Off';

  @override
  String admin_league_odds(int matches, int withOdds) {
    return '$matches matches in 7 days, $withOdds with odds';
  }

  @override
  String get matches_filter_clear => 'Clear filters';

  @override
  String get matches_no_odds => 'No odds';

  @override
  String get matches_odds_stale => 'Waiting for update';

  @override
  String matches_odds_updated(String time) {
    return 'Odds updated: $time';
  }

  @override
  String get matches_betting_closed => 'Betting closed';

  @override
  String get matches_market_note => 'Results count for regular time only, without extra time and penalties.';

  @override
  String bet_slip_summary(int count, String odds) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count picks',
      one: '1 pick',
    );
    return '$_temp0 · total odds $odds';
  }

  @override
  String get bet_slip_clear => 'Clear';

  @override
  String get bet_slip_open => 'Bet slip';

  @override
  String get bet_slip_title => 'Bet slip';

  @override
  String get bet_slip_empty => 'Your bet slip is still empty. Pick a match and make your tip!';

  @override
  String get bet_slip_to_matches => 'Open matches';

  @override
  String get bet_slip_remove => 'Remove tip';

  @override
  String bet_slip_full(int limit) {
    return 'A ticket can hold at most $limit tips.';
  }

  @override
  String get bet_slip_locked => 'The ticket you sent has to be checked first. Open the bet slip.';

  @override
  String get bet_slip_tip_closed => 'Betting has closed for this match.';

  @override
  String get bet_slip_tip_stale => 'The odds are waiting for an update.';

  @override
  String bet_slip_tip_changed(String oldOdds, String newOdds) {
    return 'The odds have changed: $oldOdds → $newOdds';
  }

  @override
  String get bet_slip_closed_notice => 'Remove the closed match to submit the ticket.';

  @override
  String get bet_slip_stale_notice => 'Some odds are waiting for an update. Try again later.';

  @override
  String get bet_slip_stake => 'Stake';

  @override
  String bet_slip_stake_range(String min, String max) {
    return 'The stake must be between $min and $max TippCoins.';
  }

  @override
  String bet_slip_stake_no_profit(String stake) {
    return 'At these odds, stake at least $stake TippCoins to make a profit.';
  }

  @override
  String get bet_slip_odds_too_low => 'At these odds even the highest stake makes no profit. Add another match!';

  @override
  String get bet_slip_stake_max => 'Max';

  @override
  String bet_slip_low_balance(String balance) {
    return 'You do not have enough TippCoins. Your balance: $balance.';
  }

  @override
  String get bet_slip_total_odds => 'Total odds';

  @override
  String get bet_slip_submit => 'Submit ticket';

  @override
  String get bet_slip_challenge => 'Challenge a friend with it';

  @override
  String get bet_slip_machine => 'Play the machine with it';

  @override
  String get bet_slip_login_notice => 'Sign in to submit. Your tips are kept.';

  @override
  String get bet_slip_checking => 'Checking your ticket…';

  @override
  String get bet_slip_unconfirmed => 'The connection was lost, so we do not know if the ticket was created. Checking will not submit a second one.';

  @override
  String get bet_slip_check_again => 'Check again';

  @override
  String get bet_slip_failed => 'The ticket could not be submitted. Please try again.';

  @override
  String get odds_change_title => 'The odds have changed';

  @override
  String get odds_change_accept => 'Accept new odds';

  @override
  String get odds_change_cancel => 'Cancel';

  @override
  String bet_pick_choice(String outcome) {
    return 'Tip: $outcome';
  }

  @override
  String get bet_outcome_home => 'Home (1)';

  @override
  String get bet_outcome_draw => 'Draw (X)';

  @override
  String get bet_outcome_away => 'Away (2)';

  @override
  String get tickets_tab_open => 'Open';

  @override
  String get tickets_tab_settled => 'Settled';

  @override
  String get tickets_empty_open => 'You have no open tickets.';

  @override
  String get tickets_empty_settled => 'You have no settled tickets yet.';

  @override
  String get tickets_load_error => 'Could not load your tickets.';

  @override
  String get tickets_guest_notice => 'Sign in to see your tickets.';

  @override
  String get ticket_title => 'Ticket details';

  @override
  String get ticket_load_error => 'Could not load the ticket.';

  @override
  String get ticket_not_found => 'The ticket was not found.';

  @override
  String ticket_tips_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tips',
      one: '1 tip',
    );
    return '$_temp0';
  }

  @override
  String get ticket_expected_payout => 'Expected winnings';

  @override
  String get ticket_payout => 'Winnings';

  @override
  String get ticket_created_at => 'Submitted';

  @override
  String ticket_settled_at(String time) {
    return 'Settled: $time';
  }

  @override
  String ticket_id(String id) {
    return 'ID: $id';
  }

  @override
  String ticket_tip_result(int home, int away) {
    return 'Result: $home–$away';
  }

  @override
  String get ticket_waiting_for_result => 'Waiting for result';

  @override
  String ticket_starts_in_days(int days, int hours) {
    return 'Starts in ${days}d ${hours}h';
  }

  @override
  String ticket_starts_in_hours(int hours, int minutes) {
    return 'Starts in ${hours}h ${minutes}m';
  }

  @override
  String ticket_starts_in_minutes(int minutes) {
    return 'Starts in ${minutes}m';
  }

  @override
  String get ticket_status_open => 'Open';

  @override
  String get ticket_status_won => 'Won!';

  @override
  String get ticket_status_lost => 'Lost';

  @override
  String get ticket_status_refunded => 'Refunded';

  @override
  String get ticket_status_unknown => 'Unknown';

  @override
  String get ticket_reuse_title => 'Use these tips elsewhere';

  @override
  String get ticket_reuse_subtitle => 'Use your still-open tips to challenge a friend, play the machine, or put them back on your slip.';

  @override
  String get ticket_reuse_to_slip => 'Back to bet slip';

  @override
  String get ticket_reuse_no_open_matches => 'None of the matches on this ticket are open for betting anymore.';

  @override
  String get ticket_reuse_load_error => 'Could not load the matches. Please try again.';

  @override
  String tip_chooser_prefill_trimmed(int max) {
    return 'We brought over the first $max open tips; you can adjust them here.';
  }

  @override
  String get tip_status_open => 'Open';

  @override
  String get tip_status_won => 'Won';

  @override
  String get tip_status_lost => 'Lost';

  @override
  String get tip_status_void => 'Void';

  @override
  String get forumTab => 'Forum';

  @override
  String get profileTab => 'Profile';

  @override
  String get profile_stats => 'Statistics';

  @override
  String get profile_stats_empty => 'It appears after your first settled ticket.';

  @override
  String get profile_stats_empty_other => 'No settled tickets yet.';

  @override
  String get profile_stats_private => 'This profile is private, only friends see the statistics.';

  @override
  String get profile_stat_settled => 'Settled tickets';

  @override
  String get profile_stat_won => 'Won';

  @override
  String get profile_stat_lost => 'Lost';

  @override
  String get profile_stat_hit_rate => 'Hit rate';

  @override
  String get profile_stat_net => 'Net result, TippCoins';

  @override
  String get profile_stat_biggest_win => 'Biggest payout, TippCoins';

  @override
  String get profile_stat_streak => 'Current winning streak';

  @override
  String get profile_unavailable => 'This profile is not available';

  @override
  String get profile_load_error => 'The profile could not be loaded.';

  @override
  String get guestInfoTitle => 'Guest access info';

  @override
  String get guestInfoBody => 'Enjoy a peek at Tipsterino while you decide to log in or register.';

  @override
  String get guestInfoLoginCta => 'Log in';

  @override
  String get guestInfoRegisterCta => 'Register';

  @override
  String get homeGuestLoginCta => 'Log in';

  @override
  String get homeGuestRegisterCta => 'Register';

  @override
  String get home_guest_intro => 'Bet on real matches with TippCoins, no real money involved. Sign up and start with a bonus.';

  @override
  String get home_imprint => 'Imprint';

  @override
  String get home_open_tickets => 'Open tickets';

  @override
  String get home_last_result => 'Latest result';

  @override
  String get home_today_matches => 'Today\'s matches';

  @override
  String get home_no_matches_today => 'No more matches today.';

  @override
  String get home_all_matches => 'All matches';

  @override
  String get home_block_error => 'This could not be loaded.';

  @override
  String highlight_waiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'challenges waiting',
      one: 'challenge waiting',
    );
    return '$_temp0';
  }

  @override
  String get highlight_team_score => 'team match';

  @override
  String highlight_running(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'challenges running',
      one: 'challenge running',
    );
    return '$_temp0';
  }

  @override
  String highlight_open_tips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'open tips',
      one: 'open tip',
    );
    return '$_temp0';
  }

  @override
  String get highlight_challenge_won => 'Challenge won';

  @override
  String get highlight_team_won => 'Your team won';

  @override
  String get highlight_machine_won => 'You beat the machine';

  @override
  String get highlight_badge_earned => 'New badge';

  @override
  String get highlight_ticket_won => 'TippCoins won';

  @override
  String get highlight_hit_streak => 'hits in a row';

  @override
  String get highlight_question_streak => 'right daily answers in a row';

  @override
  String get highlight_badge_near => 'to your next badge';

  @override
  String get highlight_best_odds => 'highest odds hit';

  @override
  String highlight_hits(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'hits in total',
      one: 'hit in total',
    );
    return '$_temp0';
  }

  @override
  String highlight_challenge_wins(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'challenges won',
      one: 'challenge won',
    );
    return '$_temp0';
  }

  @override
  String highlight_machine_wins(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'wins against the machine',
      one: 'win against the machine',
    );
    return '$_temp0';
  }

  @override
  String highlight_badges(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'badges earned',
      one: 'badge earned',
    );
    return '$_temp0';
  }

  @override
  String get highlight_do_machine => 'Take on the machine!';

  @override
  String get highlight_do_friend => 'Invite a friend!';

  @override
  String get highlight_do_challenge => 'Challenge a friend!';

  @override
  String get highlight_do_tip => 'Tip on a match!';

  @override
  String get highlight_do_task => 'See your tasks!';

  @override
  String highlight_level_near(int level) {
    return 'to level $level';
  }

  @override
  String highlight_score(String mine, String theirs) {
    return '$mine – $theirs';
  }

  @override
  String highlight_missing(String count) {
    return '$count more';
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
  String get settings_install => 'Add to home screen';

  @override
  String get settings_install_title => 'How to add it';

  @override
  String get settings_install_done => 'Done! The icon will be on your home screen in a few seconds.';

  @override
  String get settings_install_in_app => 'This page is open inside another app, which cannot add it. Open it in your browser!';

  @override
  String get settings_install_in_app_menu => 'Tap the menu at the edge of the screen.';

  @override
  String get settings_install_in_app_open => 'Choose to open it in the browser. If there is no such option, copy the link and paste it into your browser.';

  @override
  String get settings_install_android_menu => 'Open the menu of the browser.';

  @override
  String get settings_install_android_add => 'Choose “Add to Home screen” or “Install”.';

  @override
  String get settings_install_page_menu => 'Tap this at the left end of the address bar. If you cannot see it, tap the address first.';

  @override
  String get settings_install_dots => 'Tap this next to the address bar. If you see the Share button, start with that.';

  @override
  String get settings_install_share => 'Choose “Share”.';

  @override
  String get settings_install_share_bottom => 'Tap the Share button at the bottom of the screen.';

  @override
  String get settings_install_share_top => 'Tap the Share button at the address bar.';

  @override
  String get settings_install_share_other => 'Find Share in the menu of the browser.';

  @override
  String get settings_install_ios_add => 'Choose “Add to Home Screen”. It is further down or under the arrow pointing down.';

  @override
  String get settings_install_ios_confirm => 'Tap “Add”, and you are done!';

  @override
  String get settings_install_ios_sign_in => 'Opened from the icon, it asks you to sign in once more.';

  @override
  String home_unread_events(int count) {
    return 'Notifications, $count unread';
  }

  @override
  String get eventsInboxTitle => 'Events';

  @override
  String get eventsEmptyTitle => 'No events yet';

  @override
  String get eventsEmptyBody => 'We will tell you here when somebody challenges you or your match is over.';

  @override
  String get eventsFilterAll => 'All';

  @override
  String get eventsFilterCredits => 'Credits';

  @override
  String get eventsFilterTickets => 'Tickets';

  @override
  String get eventsFilterSocial => 'Social';

  @override
  String get eventsFilterSystem => 'System';

  @override
  String get eventsMarkAllReadTooltip => 'Mark all as read';

  @override
  String get eventsMarkAllReadSuccess => 'All marked as read';

  @override
  String eventsMarkAllReadPartial(Object failed, Object succeeded) {
    return 'Marked $succeeded, failed $failed';
  }

  @override
  String get eventSignupBonusTitle => 'Signup bonus';

  @override
  String eventSignupBonusBody(Object amount) {
    return 'You earned $amount TippCoins as a signup bonus.';
  }

  @override
  String get event_daily_bonus_title => 'Daily bonus';

  @override
  String event_daily_bonus_body(Object amount) {
    return 'Daily bonus credited: +$amount TippCoins.';
  }

  @override
  String get daily_bonus_title => 'Daily bonus';

  @override
  String get daily_bonus_body_available => 'Claim your daily TippCoins.';

  @override
  String daily_bonus_body_claimed(Object time) {
    return 'Already claimed today. Next bonus at $time.';
  }

  @override
  String get daily_bonus_body_disabled => 'Daily bonus is not active.';

  @override
  String get daily_bonus_body_not_verified => 'Verify your email to claim the daily bonus.';

  @override
  String get daily_bonus_body_profile_incomplete => 'Complete your profile to claim the daily bonus.';

  @override
  String get daily_bonus_cta_claim => 'Claim';

  @override
  String get daily_bonus_cta_claimed => 'Claimed';

  @override
  String daily_bonus_snackbar_granted(Object amount) {
    return 'Daily bonus claimed: +$amount TippCoins!';
  }

  @override
  String get daily_bonus_body_not_configured => 'Daily bonus is unavailable (not configured).';

  @override
  String get daily_bonus_body_rate_limited => 'Too many claim attempts. Please try again shortly.';

  @override
  String get daily_bonus_body_offline => 'You appear to be offline. Try again.';

  @override
  String get daily_bonus_cta_retry => 'Retry';

  @override
  String daily_bonus_body_available_amount(Object amount) {
    return 'Claim today\'s $amount TippCoins.';
  }

  @override
  String get event_ticket_won_title => 'Your ticket won';

  @override
  String event_ticket_won_body(String amount) {
    return 'Winnings credited: +$amount TippCoins.';
  }

  @override
  String get event_ticket_lost_title => 'Your ticket lost';

  @override
  String get event_ticket_lost_body => 'Tap to see the results.';

  @override
  String get event_challenge_title => 'Challenge';

  @override
  String event_challenge_body(String code, String xp) {
    String _temp0 = intl.Intl.selectLogic(
      code,
      {
        'invited': 'A friend challenged you.',
        'accepted': 'Your challenge was accepted.',
        'declined': 'Your challenge was declined.',
        'expired': 'Your challenge was not answered in time.',
        'won': 'You won! +$xp XP',
        'lost': 'Your opponent won.',
        'draw': 'It ended in a draw.',
        'phrase': 'Your opponent sent you an emoji.',
        'other': 'Challenge',
      },
    );
    return '$_temp0';
  }

  @override
  String get event_task_completed_title => 'Task completed';

  @override
  String event_task_completed_body(String title, String xp) {
    return '$title (+$xp XP)';
  }

  @override
  String get event_ticket_refunded_title => 'Your ticket was refunded';

  @override
  String event_ticket_refunded_body(String amount) {
    return 'Every tip was void, so you got your stake back: +$amount TippCoins.';
  }

  @override
  String get event_adjustment_title => 'Balance correction';

  @override
  String event_adjustment_body(Object amount, Object reason) {
    return '$amount TippCoins. Reason: $reason';
  }

  @override
  String get wallet_balance_label => 'Balance';

  @override
  String wallet_amount(Object amount) {
    return '$amount TippCoins';
  }

  @override
  String get wallet_balance_error => 'Could not load your balance.';

  @override
  String get wallet_retry => 'Retry';

  @override
  String get wallet_transactions_title => 'Transactions';

  @override
  String get wallet_transactions_empty => 'No transactions yet.';

  @override
  String get wallet_transactions_error => 'Could not load your transactions.';

  @override
  String wallet_balance_after(Object balance) {
    return 'Balance: $balance';
  }

  @override
  String get wallet_type_opening_balance => 'Opening balance';

  @override
  String get wallet_type_signup_bonus => 'Signup bonus';

  @override
  String get wallet_type_daily_bonus => 'Daily bonus';

  @override
  String get wallet_type_stake => 'Stake';

  @override
  String get wallet_type_payout => 'Winnings';

  @override
  String get wallet_type_refund => 'Refund';

  @override
  String get wallet_type_adjustment => 'Correction';

  @override
  String get wallet_type_unknown => 'Other transaction';

  @override
  String get chat_title => 'Chat';

  @override
  String get chat_message_hint => 'Type a message...';

  @override
  String get chat_empty_state => 'No messages yet';

  @override
  String get chat_sent => 'Sent';

  @override
  String get chat_read => 'Read';

  @override
  String teams_chat_read_by(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Read by $count teammates',
      one: 'Read by 1 teammate',
    );
    return '$_temp0';
  }

  @override
  String get chat_error_empty => 'Cannot send an empty message.';

  @override
  String get chat_error_too_long => 'Message is too long (max 2000 characters).';

  @override
  String get chat_error_not_friends => 'You are no longer friends.';

  @override
  String get chat_error_generic => 'Failed to send message. Please try again.';

  @override
  String get friends_title => 'Friends';

  @override
  String get friends_search_placeholder => 'Search by username...';

  @override
  String get friends_search_clear => 'Clear search';

  @override
  String get friends_search_no_results => 'No profiles found';

  @override
  String get friends_search_title => 'Already playing?';

  @override
  String get friends_search_intro => 'Search for their username and add them as a friend.';

  @override
  String get friends_add => 'Add';

  @override
  String get friends_section_friends => 'Friends';

  @override
  String get friends_empty_state => 'Search above by username, or send an invite link.';

  @override
  String get friends_requests_title => 'Incoming Requests';

  @override
  String get friends_request_subtitle => 'wants to be friends';

  @override
  String get friends_send_request => 'Send friend request';

  @override
  String get friends_accept => 'Accept';

  @override
  String get friends_decline => 'Decline';

  @override
  String get friends_open_chat => 'Open chat';

  @override
  String get friends_open_profile => 'Open profile';

  @override
  String get friends_answer_request => 'Tap to answer.';

  @override
  String get friends_remove => 'Remove friend';

  @override
  String get friends_remove_confirm_title => 'Remove friend?';

  @override
  String friends_remove_confirm_message(Object nickname) {
    return 'Are you sure you want to remove $nickname from your friends?';
  }

  @override
  String get friends_remove_confirm_yes => 'Remove';

  @override
  String get friends_remove_confirm_no => 'Cancel';

  @override
  String get friends_request_sent => 'Friend request sent';

  @override
  String get friends_accept_success => 'Friend request accepted';

  @override
  String get friends_decline_success => 'Friend request declined';

  @override
  String get friends_remove_success => 'Friend removed';

  @override
  String get friends_remove_error => 'Failed to remove friend';

  @override
  String get friends_request_error => 'Failed to process request';

  @override
  String get friends_status_friend => 'Friend';

  @override
  String get friends_status_request_sent => 'Request sent';

  @override
  String get friends_status_request_received => 'Request received';

  @override
  String get friends_error_self => 'You cannot add yourself as a friend.';

  @override
  String get friends_error_already_friends => 'You are already friends.';

  @override
  String get friends_error_request_exists => 'You already sent a request to this user.';

  @override
  String get friends_error_incoming_exists => 'This user has already sent you a request.';

  @override
  String get friends_error_request_missing => 'Request not found.';

  @override
  String get friends_error_not_pending => 'This request is no longer pending.';

  @override
  String get friends_error_not_found => 'Friendship not found.';

  @override
  String get friends_error_search_limited => 'Too many searches. Try again in an hour.';

  @override
  String get friends_error_generic => 'Something went wrong. Please try again.';

  @override
  String get friends_withdraw_request => 'Withdraw request';

  @override
  String get friends_withdraw_success => 'Request withdrawn';

  @override
  String friends_unread(int count) {
    return '$count unread messages';
  }

  @override
  String notice_message(String nickname) {
    return '$nickname sent you a message.';
  }

  @override
  String notice_friend_request(String nickname) {
    return '$nickname sent you a friend request.';
  }

  @override
  String get event_new_player_title => 'New player';

  @override
  String event_new_player_body(String nickname) {
    return '$nickname signed up.';
  }

  @override
  String get notice_close => 'Close';

  @override
  String get update_available => 'Fresh pitch! Reload and play on.';

  @override
  String get update_reload => 'Reload';

  @override
  String get safety_menu => 'More actions';

  @override
  String get safety_block => 'Block';

  @override
  String safety_block_title(String nickname) {
    return 'Block $nickname?';
  }

  @override
  String get safety_block_body => 'You will no longer be friends, cannot message each other and will not see each other\'s profile. They are not notified.';

  @override
  String get safety_block_done => 'User blocked';

  @override
  String get safety_unblock => 'Unblock';

  @override
  String get safety_unblock_done => 'User unblocked';

  @override
  String get safety_blocked_users => 'Blocked users';

  @override
  String get safety_blocked_empty => 'You have not blocked anyone.';

  @override
  String get safety_error => 'That did not work. Please try again.';

  @override
  String get safety_report_profile => 'Report profile';

  @override
  String get safety_report_message => 'Report message';

  @override
  String get safety_report_message_info => 'The moderator only sees this message, not the conversation.';

  @override
  String get safety_report_reason_spam => 'Spam';

  @override
  String get safety_report_reason_offensive => 'Offensive content';

  @override
  String get safety_report_reason_off_topic => 'Off topic';

  @override
  String get safety_report_reason_other => 'Other';

  @override
  String get safety_report_note => 'Note';

  @override
  String get safety_report_note_required => 'Describe the problem.';

  @override
  String get safety_report_send => 'Send report';

  @override
  String get safety_report_done => 'Thank you, we received your report.';

  @override
  String get safety_report_duplicate => 'You have already reported this.';

  @override
  String get safety_report_rate_limited => 'You have sent too many reports. Try again in an hour.';

  @override
  String get unknown_error_try_again => 'An error occurred. Please try again.';

  @override
  String get events_screen_refresh => 'Retry';

  @override
  String get settings_look => 'Look';

  @override
  String get look_stickers => 'Stickers';

  @override
  String get look_stands => 'Stands';

  @override
  String get avatar_monogram => 'Initials';

  @override
  String get avatar_fox => 'Fox';

  @override
  String get avatar_bear => 'Bear';

  @override
  String get avatar_owl => 'Owl';

  @override
  String get avatar_frog => 'Frog';

  @override
  String get avatar_bunny => 'Bunny';

  @override
  String get avatar_cat => 'Cat';

  @override
  String get avatar_fan_orange => 'Fan in an orange hat';

  @override
  String get avatar_fan_blue => 'Fan in a blue cap';

  @override
  String get avatar_fan_yellow => 'Fan in a yellow hat';

  @override
  String get avatar_fan_green => 'Fan in a green shirt';

  @override
  String get avatar_fan_pink => 'Fan in a pink hat';

  @override
  String get avatar_fan_purple => 'Fan in a purple cap';

  @override
  String get leaderboardTab => 'Leaderboard';

  @override
  String get playTab => 'Play';

  @override
  String get play_guest_notice => 'Sign in to play with your friends or against the machine!';

  @override
  String get play_challenges_hint => 'Challenge a friend!';

  @override
  String get play_machine_hint => 'A new round every week, without TippCoins.';

  @override
  String get play_team_hint => 'Tip together against other teams!';

  @override
  String get play_leaderboard_hint => 'Weekly, monthly and all-time places';

  @override
  String play_challenges_open(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count open challenges',
      one: '$count open challenge',
    );
    return '$_temp0';
  }

  @override
  String get play_tip => 'Tip';

  @override
  String get play_look => 'View';

  @override
  String get play_waiting => 'Your turn';

  @override
  String get play_running => 'In progress';

  @override
  String get play_results => 'Latest results';

  @override
  String get play_new => 'New game';

  @override
  String get play_new_friend => 'Against a friend';

  @override
  String get play_new_friend_hint => 'Pick a few matches!';

  @override
  String get play_new_friend_used => 'You have used your challenges for today. Start new ones tomorrow!';

  @override
  String get play_new_machine => 'Against the machine';

  @override
  String get play_new_machine_hint => 'On your matches, no stakes';

  @override
  String get play_team_and_results => 'Team and results';

  @override
  String get play_results_title => 'Results';

  @override
  String get play_closed => 'Finished games';

  @override
  String get play_closed_hint => 'All your finished games in one place';

  @override
  String get play_closed_empty => 'You have no finished games yet.';

  @override
  String get play_chat => 'Chat';

  @override
  String get play_machine_week => 'Weekly machine battle';

  @override
  String play_challenged(String name) {
    return '$name challenged you!';
  }

  @override
  String get play_robot_1 => 'I\'ll win anyway!';

  @override
  String get play_robot_2 => 'Do you dare?';

  @override
  String get play_robot_3 => 'This is my day!';

  @override
  String get play_robot_tomorrow => 'See you tomorrow!';

  @override
  String get machine_says_lost => 'I want a rematch!';

  @override
  String get machine_says_won => 'I told you so!';

  @override
  String get machine_says_draw => 'We will settle it next time!';

  @override
  String get tasks_kind_shared => 'Weekly task with others';

  @override
  String play_place(String place) {
    return 'You are number $place this week';
  }

  @override
  String get leaderboard_week => 'Week';

  @override
  String get leaderboard_month => 'Month';

  @override
  String get leaderboard_all => 'All time';

  @override
  String get leaderboard_everyone => 'Everyone';

  @override
  String get leaderboard_friends => 'Friends';

  @override
  String leaderboard_rules(int count) {
    return 'The net result of won and lost tickets counts, in TippCoins. A place needs at least $count of them.';
  }

  @override
  String leaderboard_ends(String time) {
    return 'Ends: $time.';
  }

  @override
  String leaderboard_tickets(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tickets',
      one: '1 ticket',
    );
    return '$_temp0';
  }

  @override
  String leaderboard_hit_rate(String rate) {
    return '$rate hits';
  }

  @override
  String leaderboard_me(String nickname) {
    return '$nickname (you)';
  }

  @override
  String leaderboard_missing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more settled tickets',
      one: '1 more settled ticket',
    );
    return '$_temp0 needed for a place.';
  }

  @override
  String get leaderboard_empty => 'Nobody has a place in this period yet. You could be the first!';

  @override
  String get leaderboard_no_friends => 'Add friends to see here who predicts better.';

  @override
  String get leaderboard_load_error => 'The leaderboard could not be loaded.';

  @override
  String get home_leaderboard => 'This week';

  @override
  String get home_leaderboard_all => 'Full list';

  @override
  String get first_steps_title => 'First steps';

  @override
  String get first_steps_hide => 'Hide';

  @override
  String get tasks_title => 'Tasks';

  @override
  String get tasks_all => 'All';

  @override
  String get tasks_day => 'Today';

  @override
  String get tasks_week => 'This week';

  @override
  String get tasks_kind_day => 'Today\'s task';

  @override
  String get tasks_kind_week => 'Weekly task';

  @override
  String tasks_progress(int done, int target) {
    return '$done of $target done';
  }

  @override
  String get tasks_completed => 'Completed';

  @override
  String tasks_level(int level) {
    return 'Level $level';
  }

  @override
  String get level_title_substitute => 'Substitute';

  @override
  String get level_title_starter => 'Starter';

  @override
  String get level_title_captain => 'Captain';

  @override
  String get level_title_playmaker => 'Playmaker';

  @override
  String get level_title_international => 'International';

  @override
  String get level_title_club_legend => 'Club legend';

  @override
  String get level_title_hall_of_fame => 'Hall of Famer';

  @override
  String level_title_stage(String title, int stage) {
    return '$title $stage';
  }

  @override
  String level_reward_frame(String title) {
    return 'Frame and title: $title';
  }

  @override
  String level_reward_color(String color) {
    return 'Frame color: $color';
  }

  @override
  String level_reward_reaction(String name) {
    return 'New reaction: $name';
  }

  @override
  String level_reward_pin(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You can pin $count badges',
      one: 'You can pin a badge',
    );
    return '$_temp0';
  }

  @override
  String level_color(String color) {
    String _temp0 = intl.Intl.selectLogic(
      color,
      {
        'blue': 'blue',
        'orange': 'orange',
        'purple': 'purple',
        'red': 'red',
        'teal': 'teal',
        'pink': 'pink',
        'silver': 'silver',
        'lime': 'lime',
        'gold': 'gold',
        'rainbow': 'rainbow',
        'other': 'other',
      },
    );
    return '$_temp0';
  }

  @override
  String get level_rewards_endless => 'The levels never end. Your level goes on the last frame, and your title gets a new number every ten levels.';

  @override
  String get look_avatar => 'Avatar';

  @override
  String get look_frame => 'Frame';

  @override
  String get look_title => 'Title';

  @override
  String get look_color => 'Frame color';

  @override
  String get look_none => 'None';

  @override
  String get look_color_page => 'color of the page';

  @override
  String get event_level_up_title => 'Level up';

  @override
  String event_level_up_body(int level) {
    return 'You reached level $level. Your reward is on your profile.';
  }

  @override
  String get feed_reaction_target => 'Bullseye';

  @override
  String get feed_reaction_goal => 'Goal';

  @override
  String get feed_reaction_gloves => 'Great save';

  @override
  String get feed_reaction_party => 'Celebration';

  @override
  String get feed_reaction_crown => 'King';

  @override
  String get feed_reaction_rocket => 'Flying high';

  @override
  String get feed_reaction_hundred => 'Hundred';

  @override
  String get feed_reaction_goat => 'Greatest of all time';

  @override
  String get feed_reaction_trophy => 'Deserves a trophy';

  @override
  String get feed_reaction_unicorn => 'Rare as a unicorn';

  @override
  String profile_xp_to_level(String xp, int level, String article) {
    String _temp0 = intl.Intl.selectLogic(
      article,
      {
        'other': '$xp XP to level $level',
      },
    );
    return '$_temp0';
  }

  @override
  String profile_level_reached(int level, String article) {
    String _temp0 = intl.Intl.selectLogic(
      article,
      {
        'other': 'You reached level $level!',
      },
    );
    return '$_temp0';
  }

  @override
  String profile_goal(int level) {
    return 'Goal! Level $level';
  }

  @override
  String get level_rewards_title => 'Level rewards';

  @override
  String get level_rewards_info => 'You can wear on your profile what you have reached. Others see it too, for example on the leaderboard.';

  @override
  String get level_rewards_reached => 'Reached';

  @override
  String level_rewards_next(int level, String title) {
    return 'Next reward (level $level): $title';
  }

  @override
  String tasks_xp(String xp) {
    return '$xp XP';
  }

  @override
  String tasks_next_level(String xp) {
    return '$xp XP to the next level';
  }

  @override
  String get tasks_xp_note => 'XP comes from tasks. It cannot be spent and does not count on the leaderboard.';

  @override
  String get tasks_none => 'No tasks right now. New ones start tomorrow.';

  @override
  String get tasks_all_done => 'All your tasks are done. New ones start tomorrow.';

  @override
  String get tasks_none_left_today => 'Nothing left to do today. New tasks start tomorrow.';

  @override
  String get tasks_closed_today => 'Closed for today';

  @override
  String get tasks_load_error => 'The tasks could not be loaded.';

  @override
  String tasks_days_left(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days left',
      one: '1 day left',
    );
    return '$_temp0';
  }

  @override
  String tasks_hours_left(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hours left',
      one: '1 hour left',
    );
    return '$_temp0';
  }

  @override
  String tasks_minutes_left(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutes left',
      one: '1 minute left',
    );
    return '$_temp0';
  }

  @override
  String get challenges_title => 'Challenges';

  @override
  String get challenges_one => 'Challenge';

  @override
  String get challenges_new => 'New challenge';

  @override
  String get challenges_start => 'Challenge';

  @override
  String get challenges_rematch => 'Rematch';

  @override
  String get challenges_open => 'Open';

  @override
  String get challenges_closed => 'Closed';

  @override
  String get challenges_empty_open => 'You have no open challenges';

  @override
  String get challenges_empty_closed => 'You have no closed challenges yet.';

  @override
  String get challenges_load_error => 'The challenges could not be loaded.';

  @override
  String get challenges_not_found => 'This challenge is no longer available.';

  @override
  String get challenges_pick_friend => 'Who do you challenge?';

  @override
  String get challenges_no_friends => 'You need a friend to challenge first.';

  @override
  String get challenges_find_friends => 'Find friends';

  @override
  String challenges_versus(String name) {
    return 'You vs $name';
  }

  @override
  String get challenges_you => 'You';

  @override
  String challenges_choose(int min, int max, String name) {
    return 'Pick $min–$max matches and tip on them. $name will tip on the same ones.';
  }

  @override
  String challenges_choose_any(String name) {
    return 'Pick matches and tip on them. $name will tip on the same ones.';
  }

  @override
  String challenges_chosen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count matches chosen',
      one: '1 match chosen',
      zero: 'No match chosen yet',
    );
    return '$_temp0';
  }

  @override
  String get challenges_send => 'Send challenge';

  @override
  String challenges_max(int max) {
    return 'A challenge can have at most $max matches.';
  }

  @override
  String get challenges_accept => 'Accept';

  @override
  String get challenges_accept_hint => 'Tip on every match to accept.';

  @override
  String get challenges_decline => 'Decline';

  @override
  String challenges_decline_question(String name) {
    return 'Decline the challenge of $name? This cannot be undone.';
  }

  @override
  String get challenges_save => 'Save tips';

  @override
  String get challenges_saved => 'Your tips are saved.';

  @override
  String challenges_deadline(String time) {
    return 'Until $time';
  }

  @override
  String challenges_status_invited_me(String name) {
    return '$name challenged you. Your turn to tip!';
  }

  @override
  String challenges_status_invited(String name) {
    return 'Waiting for $name';
  }

  @override
  String get challenges_status_ready => 'You have both tipped';

  @override
  String get challenges_status_running => 'In progress';

  @override
  String get challenges_status_won => 'You won!';

  @override
  String challenges_result_won(String name) {
    return 'You won against $name!';
  }

  @override
  String challenges_result_draw(String name) {
    return 'Draw against $name';
  }

  @override
  String challenges_result_lost(String name) {
    return 'You lost against $name';
  }

  @override
  String get challenges_status_declined => 'Declined';

  @override
  String get challenges_status_expired => 'Not answered in time';

  @override
  String challenges_score(String mine, String theirs) {
    return '$mine – $theirs';
  }

  @override
  String challenges_points(String outcome, String points) {
    return '$outcome, $points points';
  }

  @override
  String get challenges_hidden => 'Hidden until kickoff';

  @override
  String get challenges_no_tip => 'No tip';

  @override
  String challenges_record(int won, int draw, int lost) {
    return 'Against each other: $won won, $draw drawn, $lost lost';
  }

  @override
  String get challenges_rules => 'Every hit is worth its odds in points. The one with more points wins. No TippCoins are at stake.';

  @override
  String challenges_rules_xp(int xp) {
    return 'The winner gets $xp XP.';
  }

  @override
  String challenges_error_count(int min, int max) {
    return 'Pick $min–$max matches.';
  }

  @override
  String get challenges_error_not_friends => 'You can only challenge your friends.';

  @override
  String get challenges_used => 'You have no challenges left to start today. Challenge your friends again tomorrow! You can still accept the ones you get.';

  @override
  String challenges_left(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You can start $count more challenges today.',
      one: 'You can start 1 more challenge today.',
    );
    return '$_temp0';
  }

  @override
  String get challenges_friend_declined => 'Cannot be challenged again today, try tomorrow.';

  @override
  String get challenges_error_declined_today => 'They have declined your challenge more than once today. Challenge them again tomorrow!';

  @override
  String challenges_error_limit(int limit) {
    return 'You can start at most $limit challenges a day.';
  }

  @override
  String get challenges_error_unavailable => 'One of the matches is no longer open. Pick another one.';

  @override
  String get challenges_error_over => 'This challenge is over, tips are closed.';

  @override
  String get challenges_error_generic => 'It did not work. Try again.';

  @override
  String get challenges_friend => 'Your friend';

  @override
  String get leaderboard_guest_notice => 'Sign in to see the leaderboard.';

  @override
  String get invites_title => 'Add friends';

  @override
  String get invites_send_link => 'Send an invite link';

  @override
  String get invites_intro => 'Send your link to your friends. Whoever signs up with it gets a friend request from you.';

  @override
  String get invites_share => 'Share';

  @override
  String get invites_copy => 'Copy link';

  @override
  String get invites_copied => 'The link is copied.';

  @override
  String invites_message(String link) {
    return 'Tip with me on Tipsterino! It is free, with no real money. $link';
  }

  @override
  String get invites_replace => 'Get a new link';

  @override
  String get invites_replace_question => 'The links you have sent so far will stop working. Get a new one?';

  @override
  String get invites_replaced => 'Your new link is ready.';

  @override
  String get invites_load_error => 'The invite could not be loaded.';

  @override
  String get invites_landing_title => 'Invite';

  @override
  String invites_landing_heading(String name) {
    return '$name invited you to Tipsterino';
  }

  @override
  String get invites_landing_text => 'Tip on real matches with virtual TippCoins, challenge your friends and climb the leaderboard. No real money is involved.';

  @override
  String invites_landing_request(String name) {
    return 'After you sign up, a friend request from $name will be waiting.';
  }

  @override
  String get invites_landing_member => 'Become friends and challenge each other.';

  @override
  String get invites_redeem => 'Let us be friends';

  @override
  String invites_redeem_requested(String name) {
    return 'A friend request from $name is waiting among your friends.';
  }

  @override
  String get invites_redeem_exists => 'You are already connected, see your friends.';

  @override
  String get invites_redeem_self => 'This is your own invite. Send it to a friend.';

  @override
  String get invites_redeem_rate_limited => 'Too many tries. Try again in an hour.';

  @override
  String get invites_invalid => 'This invite is not valid. Ask for a new one from whoever sent it.';

  @override
  String get invites_to_friends => 'My friends';

  @override
  String get safety_report_team => 'Report team name';

  @override
  String event_team_body(String code, String xp, String opponent) {
    String _temp0 = intl.Intl.selectLogic(
      code,
      {
        'round': 'The weekly team match is on. Send your tips!',
        'won': 'Your team won this week! +$xp XP',
        'lost': 'Your opponent won this week.',
        'draw': 'The weekly team match ended in a draw.',
        'captain': 'You are now the captain.',
        'removed': 'You are no longer in the team.',
        'challenged': '$opponent challenged your team!',
        'challenge_agreed': 'Your challenge was accepted! Next opponent: $opponent',
        'other': 'Team news',
      },
    );
    return '$_temp0';
  }

  @override
  String get teams_title => 'My team';

  @override
  String get teams_unavailable => 'Teams are not available yet.';

  @override
  String get teams_load_error => 'The team could not be loaded.';

  @override
  String get teams_intro_title => 'Play in a team with your friends!';

  @override
  String get teams_intro => 'One match a week against another team: everybody tips on the same games, and the average of the tippers counts. No stakes, no real money.';

  @override
  String get teams_create => 'Create a team';

  @override
  String get teams_join_hint => 'When somebody invites you into their team, you can answer here and under the bell.';

  @override
  String get teams_name => 'Team name';

  @override
  String get teams_match => 'Weekly team match';

  @override
  String teams_versus(String name) {
    return 'Opponent: $name';
  }

  @override
  String get teams_no_match => 'The next team match starts on Tuesday, once the weekend games are known.';

  @override
  String get teams_average => 'Average points of the tippers';

  @override
  String get teams_opponent_ended => 'A team that ended';

  @override
  String get teams_opponent_field => 'Average of all other teams';

  @override
  String get teams_opponent_favourites => 'The favourites';

  @override
  String teams_status_open(String time) {
    return 'You have not tipped yet. Deadline: $time';
  }

  @override
  String teams_status_tipped(String time) {
    return 'You have tipped. You can change it until $time';
  }

  @override
  String get teams_status_next_round => 'You were in another team this week. You can tip from next week.';

  @override
  String teams_status_running(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count games to go',
      one: '1 game to go',
      zero: 'The final result is coming soon',
    );
    return '$_temp0';
  }

  @override
  String get teams_status_won => 'Your team won!';

  @override
  String teams_status_won_xp(int xp) {
    return 'Your team won! +$xp XP';
  }

  @override
  String get teams_status_lost => 'Your opponent won.';

  @override
  String get teams_status_draw => 'It ended in a draw.';

  @override
  String get teams_tip => 'Send my tips';

  @override
  String get teams_change_tips => 'Change my tips';

  @override
  String get teams_show_tips => 'Games and tips';

  @override
  String get teams_invite_title => 'Team invite';

  @override
  String get teams_players_open => 'Who has tipped?';

  @override
  String get teams_players => 'Who scored what?';

  @override
  String teams_me(String name) {
    return '$name (you)';
  }

  @override
  String get teams_hidden_member => 'Hidden member';

  @override
  String get teams_player_tipped => 'Has tipped';

  @override
  String get teams_player_waiting => 'Has not tipped yet';

  @override
  String teams_player_hits(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hits',
      one: '1 hit',
    );
    return '$_temp0';
  }

  @override
  String get teams_player_out => 'Sat this one out';

  @override
  String get teams_out_note => 'Who sat this one out does not lower the average.';

  @override
  String teams_min_tippers(int count) {
    return 'The points are divided by at least $count, so it is better if at least that many of you tip.';
  }

  @override
  String get teams_record_title => 'Record so far';

  @override
  String teams_record(int won, int draw, int lost) {
    return '$won won, $draw drawn, $lost lost';
  }

  @override
  String get teams_letter_won => 'W';

  @override
  String get teams_letter_draw => 'D';

  @override
  String get teams_letter_lost => 'L';

  @override
  String get teams_tips_title => 'Weekly tips';

  @override
  String get teams_rules => 'Every hit is worth the odds of the tip. There is no stake. You see the tips of the others after the kickoff.';

  @override
  String teams_tippers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count members of the team have tipped so far.',
      one: '1 member of the team has tipped so far.',
      zero: 'Nobody in the team has tipped yet.',
    );
    return '$_temp0';
  }

  @override
  String teams_tip_all(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more games to tip on',
      one: '1 more game to tip on',
    );
    return '$_temp0';
  }

  @override
  String get teams_others => 'Others';

  @override
  String get teams_members => 'Members';

  @override
  String get teams_captain => 'Captain';

  @override
  String get teams_resting => 'Resting';

  @override
  String teams_member_menu(String name) {
    return 'Manage $name';
  }

  @override
  String get teams_rename => 'Rename team';

  @override
  String get teams_leave => 'Leave the team';

  @override
  String get teams_leave_question => 'Leave the team? You can only come back with a new invite.';

  @override
  String get teams_leave_last_question => 'You are the last member. If you leave, the team ends.';

  @override
  String get teams_hand_over => 'Make captain';

  @override
  String teams_hand_over_question(String name) {
    return 'Make $name the captain instead of you?';
  }

  @override
  String get teams_remove => 'Remove from the team';

  @override
  String teams_remove_question(String name) {
    return 'Remove $name from the team? They can only come back with your invite.';
  }

  @override
  String get teams_invite => 'Invite a player';

  @override
  String teams_invite_intro(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count places are left in the team.',
      one: '1 place is left in the team.',
      zero: 'The team is full, nobody else can join now.',
    );
    return '$_temp0';
  }

  @override
  String teams_invite_message(String team, String link) {
    return 'Join my team on Tipsterino: $team! It is free, with no real money. $link';
  }

  @override
  String get teams_invite_one => 'Invite';

  @override
  String get teams_invite_invited => 'Invited';

  @override
  String get teams_invite_member => 'Member';

  @override
  String get teams_invite_unavailable => 'Can\'t be invited';

  @override
  String get teams_invite_no_friends => 'You have no friends yet. Search for somebody by username!';

  @override
  String get teams_invite_rate_limited => 'You have no invitations left for today. You can invite players again tomorrow.';

  @override
  String get teams_invite_link_title => 'No account yet?';

  @override
  String get teams_invite_link_intro => 'Send them this link. They will be in your team after signing up.';

  @override
  String teams_invitation(String nickname, String team) {
    return '$nickname invited you to their team: $team';
  }

  @override
  String get teams_invitation_gone => 'This invitation is no longer valid.';

  @override
  String get teams_reset_invites => 'Cancel all links sent so far';

  @override
  String get teams_reset_invites_question => 'Every link sent for the team so far stops working, also those of the other members. Continue?';

  @override
  String get teams_reset_invites_done => 'The old links no longer work, here is a new one.';

  @override
  String teams_landing_heading(String name, String team) {
    return '$name invites you to the team $team';
  }

  @override
  String teams_landing_size(int count, int max) {
    return '$count of $max places are taken.';
  }

  @override
  String get teams_landing_guest => 'You will be in the team right after signing up.';

  @override
  String get teams_join => 'Join';

  @override
  String get teams_not_now => 'Not now';

  @override
  String get teams_error_name => 'The name must be 3–30 characters long.';

  @override
  String get teams_error_in_team => 'You are already in a team. You have to leave it first.';

  @override
  String get teams_error_full => 'This team is full.';

  @override
  String get teams_error_closed => 'The time for tips is over.';

  @override
  String get teams_error_rate_limited => 'Too many tries. Try again later!';

  @override
  String get notice_team_message => 'New message in the team chat.';

  @override
  String teams_rival_challenged(String name) {
    return '$name challenged your team';
  }

  @override
  String teams_rival_size(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count members',
      one: '1 member',
    );
    return '$_temp0';
  }

  @override
  String get teams_rival_new => 'New team';

  @override
  String get teams_rival_accept => 'Accept';

  @override
  String get teams_rival_gone => 'This challenge is not valid any more.';

  @override
  String get teams_rival_next => 'Next opponent';

  @override
  String teams_rival_next_at(String time) {
    return 'Tipping opens: $time';
  }

  @override
  String get teams_rival_next_soon => 'Tipping opens once the weekend games are known.';

  @override
  String get teams_rival_none => 'None yet. Choose one, or we will find one for you.';

  @override
  String teams_rival_too_small(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Your team needs at least $count members to play another team.',
    );
    return '$_temp0';
  }

  @override
  String get teams_rival_list => 'Teams to challenge';

  @override
  String teams_rival_until(String time) {
    return 'You challenge them to the next weekly team match. They can answer until $time';
  }

  @override
  String get teams_rival_until_start => 'You challenge them to the next weekly team match. They can answer until it starts.';

  @override
  String teams_rival_limit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You can challenge $count teams at a time. The first to accept is your opponent.',
      one: 'You can challenge 1 team at a time.',
    );
    return '$_temp0';
  }

  @override
  String get teams_rival_challenge => 'Challenge';

  @override
  String get teams_rival_sent => 'Challenged';

  @override
  String get teams_rival_empty => 'There is no team to challenge right now. If you have no opponent, we will find one for you.';

  @override
  String get teams_rival_load_error => 'The teams could not be loaded.';

  @override
  String get teams_rival_unavailable => 'This team cannot be challenged now.';

  @override
  String get teams_rival_has_opponent => 'Your team already has its next opponent.';

  @override
  String get teams_rival_full => 'You have reached the limit. Wait until one of the teams answers!';

  @override
  String get teams_rival_listed => 'Other teams can challenge us';

  @override
  String get teams_rival_listed_hint => 'When off, your team is not on the list of others.';

  @override
  String teams_chat_challenge_sent(String name, String team) {
    return '$name challenged $team';
  }

  @override
  String teams_chat_challenge_received(String team) {
    return '$team challenged us!';
  }

  @override
  String teams_chat_challenge_accepted(String name, String team) {
    return '$name accepted the challenge. Next opponent: $team';
  }

  @override
  String teams_chat_challenge_declined(String name, String team) {
    return '$name declined the challenge of $team';
  }

  @override
  String teams_chat_challenge_agreed(String team) {
    return 'Our challenge was accepted! Next opponent: $team';
  }

  @override
  String get teams_chat => 'Team chat';

  @override
  String get teams_chat_load_error => 'The chat could not be loaded.';

  @override
  String get teams_chat_empty => 'Talk about your tips here. News of the team match arrives here too. Write the first message!';

  @override
  String get teams_chat_deleted => 'This message was deleted.';

  @override
  String get teams_chat_delete => 'Delete message';

  @override
  String get teams_chat_delete_question => 'Delete this message? Nobody will see it any more.';

  @override
  String teams_chat_joined(String name) {
    return '$name joined the team.';
  }

  @override
  String teams_chat_left(String name) {
    return '$name is no longer in the team.';
  }

  @override
  String teams_chat_round(String name) {
    return 'New team match! Opponent: $name';
  }

  @override
  String teams_chat_result(String score, String status) {
    return 'The team match is over: $score. $status';
  }

  @override
  String teams_chat_fixture(String home, String away, String score) {
    return 'Full time: $home – $away $score';
  }

  @override
  String teams_chat_fixture_void(String home, String away) {
    return 'Not played: $home – $away. Nobody gets points for it.';
  }

  @override
  String teams_chat_hits(String names) {
    return 'Tipped it right: $names';
  }

  @override
  String get teams_chat_no_hits => 'Nobody tipped it right.';

  @override
  String get feed_title => 'Friends\' tips';

  @override
  String get feed_started => 'Started';

  @override
  String get feed_finished => 'Finished';

  @override
  String feed_friends_tipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count friends have tipped.',
      one: '1 friend has tipped.',
    );
    return '$_temp0';
  }

  @override
  String get feed_hidden_info => 'The tips turn over at kickoff.';

  @override
  String feed_my_tip(String tip) {
    return 'Your tip: $tip';
  }

  @override
  String get feed_tip => 'Tip now';

  @override
  String get feed_result => 'This was the result';

  @override
  String get feed_hit => 'You got it right!';

  @override
  String get feed_missed => 'Not this time.';

  @override
  String feed_hit_share(int percent) {
    return 'You got it right, like $percent% of the players.';
  }

  @override
  String feed_missed_share(int percent) {
    return 'Not this time. $percent% of the players got it right.';
  }

  @override
  String get feed_only_me => 'Only you got it right!';

  @override
  String get feed_nobody => 'Nobody got it right.';

  @override
  String get feed_everybody => 'Everybody got it right!';

  @override
  String feed_more_people(int count) {
    return '$count more';
  }

  @override
  String get feed_empty => 'Matches that you or your friends tipped on appear here.';

  @override
  String get feed_load_error => 'The tips could not be loaded.';

  @override
  String get feed_shared_info => 'After kickoff your friends see your tips too. You can turn this off in the settings.';

  @override
  String get feed_invite_title => 'Curious who tipped what?';

  @override
  String get feed_invite_text => 'Find or invite your first friend, and you will see their tips here.';

  @override
  String get feed_reaction_clap => 'Applause';

  @override
  String get feed_reaction_sweat => 'That was close';

  @override
  String get feed_reaction_fire => 'On fire';

  @override
  String get feed_reaction_shock => 'Unbelievable';

  @override
  String get feed_reaction_gone => 'This tip is no longer visible.';

  @override
  String get feed_reaction_error => 'The reaction could not be sent.';

  @override
  String get settings_push => 'Notifications while the page is closed';

  @override
  String get settings_push_info => 'About messages, friend requests, challenges and your team. Only on this device, switch it off at any time.';

  @override
  String get settings_push_install => 'On an iPhone, first add the page to your home screen. Opened from there, you can switch it on.';

  @override
  String get settings_push_blocked => 'You have blocked the notifications of this page in your browser. Allow them there, then reload the page.';

  @override
  String get settings_push_tickets => 'When a ticket of mine is settled';

  @override
  String get settings_push_tickets_info => 'Without any amount in it.';

  @override
  String get settings_push_reminders => 'Reminder to tip';

  @override
  String get settings_push_reminders_info => 'When a weekly round or the question of the day closes soon and you have not tipped. At most one a day.';

  @override
  String get admin_tab_visits => 'Statistics';

  @override
  String get admin_visits_off => 'Visits are not collected now, so returning players cannot be shown.';

  @override
  String admin_visits_active(int count) {
    return 'Players here in the last 7 days: $count';
  }

  @override
  String get admin_visits_games => 'Players of the last 7 days by game';

  @override
  String admin_visits_game(String code) {
    String _temp0 = intl.Intl.selectLogic(
      code,
      {
        'ticket': 'Ticket',
        'challenge': 'Challenge',
        'daily_question': 'Question of the day',
        'machine': 'Beat the machine',
        'team_match': 'Team match',
        'other': 'Other',
      },
    );
    return '$_temp0';
  }

  @override
  String get admin_visits_returns => 'Returning players';

  @override
  String get admin_visits_returns_info => 'By the week of registration: on the next day, on days 7–13 and on days 28–34. A dash means that those days are not over yet.';

  @override
  String get admin_visits_week => 'Week';

  @override
  String get admin_visits_registered => 'Registered';

  @override
  String get admin_visits_next_day => 'Next day';

  @override
  String get admin_visits_week_after => 'A week later';

  @override
  String get admin_visits_month => 'A month later';

  @override
  String get settings_tips_shared => 'Friends see my tips';

  @override
  String get settings_tips_shared_info => 'Only after kickoff. They do not see your stake or winnings.';

  @override
  String get event_reactions_title => 'Reactions to your tips';

  @override
  String event_reactions_body(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You got $count reactions from your friends.',
      one: 'You got 1 reaction from your friends.',
    );
    return '$_temp0';
  }

  @override
  String get look_buttons => 'Button football';

  @override
  String get look_comic => 'Comic book';

  @override
  String get look_arcade => 'Arcade';

  @override
  String get look_calm => 'Calm';

  @override
  String get avatar_buttons_fox => 'Star button';

  @override
  String get avatar_buttons_bear => 'Striped button';

  @override
  String get avatar_buttons_owl => 'Sun button';

  @override
  String get avatar_buttons_frog => 'Clover button';

  @override
  String get avatar_buttons_bunny => 'Heart button';

  @override
  String get avatar_buttons_cat => 'Lightning button';

  @override
  String get avatar_comic_fox => 'Flame';

  @override
  String get avatar_comic_bear => 'Armour';

  @override
  String get avatar_comic_owl => 'Lightning';

  @override
  String get avatar_comic_frog => 'Venom';

  @override
  String get avatar_comic_bunny => 'Star';

  @override
  String get avatar_comic_cat => 'Shadow';

  @override
  String get avatar_arcade_fox => 'Robot';

  @override
  String get avatar_arcade_bear => 'Knight';

  @override
  String get avatar_arcade_owl => 'Ghost';

  @override
  String get avatar_arcade_frog => 'Alien';

  @override
  String get avatar_arcade_bunny => 'Wizard';

  @override
  String get avatar_arcade_cat => 'Dragon';

  @override
  String get avatar_calm_fox => 'Whistle';

  @override
  String get avatar_calm_bear => 'Trophy';

  @override
  String get avatar_calm_owl => 'Ball';

  @override
  String get avatar_calm_frog => 'Pitch';

  @override
  String get avatar_calm_bunny => 'Flag';

  @override
  String get avatar_calm_cat => 'Card';

  @override
  String get league_table => 'Table';

  @override
  String get league_scorers => 'Top scorers';

  @override
  String get league_load_error => 'Could not load the table.';

  @override
  String get league_empty => 'This league has no table yet.';

  @override
  String get league_scorers_empty => 'Nobody has scored this season yet.';

  @override
  String get league_club => 'Club';

  @override
  String get league_played => 'P';

  @override
  String get league_won => 'W';

  @override
  String get league_drawn => 'D';

  @override
  String get league_lost => 'L';

  @override
  String get league_goals => 'Goals';

  @override
  String get league_goal_difference => 'GD';

  @override
  String get league_points => 'Pts';

  @override
  String get league_legend => 'P: played, GD: goal difference, Pts: points';

  @override
  String get league_legend_wide => 'P: played, W: won, D: drawn, L: lost, GD: goal difference, Pts: points';

  @override
  String get league_zone_promotion => 'Promotion or international cup';

  @override
  String get league_zone_relegation => 'Relegation';

  @override
  String league_updated(String time) {
    return 'Updated: $time';
  }

  @override
  String league_scorer_goals(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count goals',
      one: '1 goal',
    );
    return '$_temp0';
  }

  @override
  String league_scorer_detail(String club, int assists) {
    String _temp0 = intl.Intl.pluralLogic(
      assists,
      locale: localeName,
      other: '$assists assists',
      one: '1 assist',
    );
    return '$club · $_temp0';
  }

  @override
  String get match_title => 'Match';

  @override
  String get match_open => 'Match page';

  @override
  String get match_load_error => 'Could not load the match.';

  @override
  String get match_not_found => 'This match was not found.';

  @override
  String match_halftime(String score) {
    return 'Half-time: $score';
  }

  @override
  String get match_regular_time => 'The score is for regular time.';

  @override
  String get match_status_finished => 'Finished';

  @override
  String get match_status_postponed => 'Postponed';

  @override
  String get match_status_cancelled => 'Cancelled or abandoned';

  @override
  String get match_status_under_way => 'Waiting for the result';

  @override
  String get match_events => 'Events';

  @override
  String get match_event_goal => 'Goal';

  @override
  String get match_event_own_goal => 'Own goal';

  @override
  String get match_event_penalty => 'Penalty';

  @override
  String get match_event_missed_penalty => 'Missed penalty';

  @override
  String get match_event_yellow => 'Yellow card';

  @override
  String get match_event_red => 'Red card';

  @override
  String get match_event_substitution => 'Substitution';

  @override
  String match_event_assist(String player) {
    return 'Assist: $player';
  }

  @override
  String get match_statistics => 'Statistics';

  @override
  String get match_stat_possession => 'Possession';

  @override
  String get match_stat_expected_goals => 'Expected goals (xG)';

  @override
  String get match_stat_shots => 'Shots';

  @override
  String get match_stat_shots_on => 'Shots on target';

  @override
  String get match_stat_corners => 'Corners';

  @override
  String get match_stat_fouls => 'Fouls';

  @override
  String get match_stat_offsides => 'Offsides';

  @override
  String get match_stat_saves => 'Saves';

  @override
  String get match_places => 'League position';

  @override
  String match_place(int rank, int points) {
    String _temp0 = intl.Intl.pluralLogic(
      points,
      locale: localeName,
      other: '$points points',
      one: '1 point',
    );
    return 'No. $rank · $_temp0';
  }

  @override
  String get match_absences => 'Absences';

  @override
  String get match_absences_none => 'No known absences';

  @override
  String get match_absence_out => 'Out';

  @override
  String get match_absence_doubtful => 'Doubtful';

  @override
  String get match_absence_suspended => 'Suspended';

  @override
  String get match_lineups => 'Lineups';

  @override
  String get match_lineups_later => 'The lineups usually appear in the hour before kickoff.';

  @override
  String get match_substitutes => 'Substitutes';

  @override
  String match_coach(String name) {
    return 'Coach: $name';
  }

  @override
  String match_venue(String name) {
    return 'Stadium: $name';
  }

  @override
  String match_referee(String name) {
    return 'Referee: $name';
  }

  @override
  String get question_title => 'Question of the day';

  @override
  String get question_moved => 'Your answer is in. You can still change it further down until kick-off.';

  @override
  String get question_none => 'No question yet today.';

  @override
  String get question_first_half_goal => 'Will there be a goal in the first half?';

  @override
  String get question_both_score => 'Will both teams score?';

  @override
  String get question_three_goals => 'Will there be at least three goals?';

  @override
  String get question_more_shots_on => 'Which team will have more shots on target?';

  @override
  String get question_more_corners => 'Which team will have more corners?';

  @override
  String get question_ten_corners => 'Will there be at least ten corners?';

  @override
  String get question_yes => 'Yes';

  @override
  String get question_no => 'No';

  @override
  String get question_equal => 'Equal';

  @override
  String question_reward(int xp) {
    return 'A right answer is worth $xp XP.';
  }

  @override
  String get question_can_change => 'You can change your answer until kickoff.';

  @override
  String get question_waiting => 'The answer comes after the match.';

  @override
  String question_right(int xp) {
    return 'You got it right! +$xp XP';
  }

  @override
  String question_wrong(String answer) {
    return 'Not this time. The right answer: $answer';
  }

  @override
  String question_correct_answer(String answer) {
    return 'The right answer: $answer';
  }

  @override
  String get question_void => 'This question does not count, because the match gave no result.';

  @override
  String question_previous(String question, String result) {
    return 'Last time: $question $result';
  }

  @override
  String question_streak(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count right answers in a row',
      one: '1 right answer',
    );
    return '$_temp0';
  }

  @override
  String get question_friends => 'Streaks of your friends';

  @override
  String question_friend_streak(String name, int count) {
    return '$name: $count';
  }

  @override
  String get question_closed => 'This question has closed in the meantime.';

  @override
  String get question_over_today => 'Today\'s question is closed. A new one comes tomorrow.';

  @override
  String get question_send_error => 'Could not send your answer.';

  @override
  String get badges_title => 'Badges';

  @override
  String get badges_load_error => 'Could not load the badges.';

  @override
  String badges_progress(int progress, int threshold) {
    return '$progress/$threshold';
  }

  @override
  String badges_earned_at(String time) {
    return 'Earned: $time';
  }

  @override
  String badges_xp(int xp) {
    return '+$xp XP';
  }

  @override
  String get badge_first_hit => 'First hit';

  @override
  String get badge_hits_25 => 'Good eye';

  @override
  String get badge_hits_100 => 'Sharpshooter';

  @override
  String get badge_long_odds => 'Bold pick';

  @override
  String get badge_goal_feast => 'Goal feast';

  @override
  String get badge_comeback => 'Big comeback';

  @override
  String get badge_tasks_10 => 'Busy bee';

  @override
  String get badge_tasks_50 => 'Persistent';

  @override
  String get badge_streak_3 => 'Warming up';

  @override
  String get badge_streak_7 => 'On a roll';

  @override
  String get badge_streak_15 => 'Unstoppable';

  @override
  String get badge_challenge_wins_5 => 'Duel hero';

  @override
  String badge_hits_description(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Get $count matches right.',
      one: 'Get a match right.',
    );
    return '$_temp0';
  }

  @override
  String badge_long_odds_description(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Get $count matches right at odds of 3 or more.',
      one: 'Get a match right at odds of 3 or more.',
    );
    return '$_temp0';
  }

  @override
  String badge_goal_feast_description(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Get $count matches with at least four goals right.',
      one: 'Get a match with at least four goals right.',
    );
    return '$_temp0';
  }

  @override
  String badge_comeback_description(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Get $count matches right that the half-time leader does not win.',
      one: 'Get a match right that the half-time leader does not win.',
    );
    return '$_temp0';
  }

  @override
  String badge_tasks_description(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Complete $count tasks.',
      one: 'Complete a task.',
    );
    return '$_temp0';
  }

  @override
  String badge_streak_description(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Get $count daily questions right in a row.',
      one: 'Get a daily question right.',
    );
    return '$_temp0';
  }

  @override
  String badge_challenge_wins_description(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Win $count challenges.',
      one: 'Win a challenge.',
    );
    return '$_temp0';
  }

  @override
  String get event_badge_title => 'New badge';

  @override
  String event_badge_body(String name, int xp) {
    return '$name (+$xp XP)';
  }

  @override
  String get machine_title => 'Beat the machine';

  @override
  String get machine_name => 'The machine';

  @override
  String get machine_versus => 'You vs Machine';

  @override
  String get machine_none => 'No round this week yet. Check back after Tuesday!';

  @override
  String get machine_load_error => 'Could not load the round.';

  @override
  String get machine_error_closed => 'This round has closed, tips are no longer accepted.';

  @override
  String get machine_rules => 'Every hit is worth the odds of the tip. The machine tips from a forecast, and you see its tip only after kickoff. No TippCoins needed.';

  @override
  String machine_status_won_xp(int xp) {
    return 'You won against the machine! +$xp XP';
  }

  @override
  String get machine_status_won => 'You won against the machine!';

  @override
  String get machine_status_draw => 'Draw against the machine';

  @override
  String get machine_status_lost => 'You lost against the machine';

  @override
  String get machine_status_missed => 'You did not tip in this round.';

  @override
  String machine_record(int won, int draw, int lost) {
    return 'Against the machine: $won won, $draw drawn, $lost lost';
  }

  @override
  String get play_machine_any_time => 'On matches you pick, without TippCoins.';

  @override
  String get machine_games_title => 'Your own matches against the machine';

  @override
  String get machine_games_hint => 'Pick the matches yourself and play the machine!';

  @override
  String machine_choose(int min, int max) {
    return 'Pick $min–$max matches and tip on them. The machine tips on the same ones.';
  }

  @override
  String get machine_choose_any => 'Pick matches and tip on them. The machine tips on the same ones.';

  @override
  String get machine_start => 'Start the game';

  @override
  String get machine_games_used => 'You have played the machine today. Take it on again tomorrow!';

  @override
  String machine_games_limit(int limit) {
    String _temp0 = intl.Intl.pluralLogic(
      limit,
      locale: localeName,
      other: 'You can start $limit games a day.',
      one: 'You can start 1 game a day.',
    );
    return '$_temp0';
  }

  @override
  String machine_game_rules_win(int xp) {
    return 'The first win of the day is worth $xp XP.';
  }

  @override
  String get machine_game_not_found => 'This game is no longer available.';

  @override
  String machine_error_limit(int limit) {
    return 'You can start at most $limit games a day against the machine.';
  }

  @override
  String event_machine_body(String code, String xp) {
    String _temp0 = intl.Intl.selectLogic(
      code,
      {
        'won': 'You beat the machine! +$xp XP',
        'lost': 'The machine won this time.',
        'draw': 'It was a draw.',
        'other': 'The round is over.',
      },
    );
    return '$_temp0';
  }

  @override
  String get match_questions_title => 'Match questions';

  @override
  String get match_questions_hint => 'Your answer is saved at once. It only counts if you tip on the matches too.';

  @override
  String match_questions_points(String points) {
    return 'A right answer is worth $points points.';
  }

  @override
  String match_questions_right(String points) {
    return 'You got it right! +$points points';
  }

  @override
  String get auth_error_suspended => 'Your account is suspended. We emailed you the reason, and you can reply to that email.';

  @override
  String get admin_title => 'Admin';

  @override
  String get admin_tab_reports => 'Reports';

  @override
  String get admin_tab_users => 'Users';

  @override
  String get admin_tab_decisions => 'Decisions';

  @override
  String get admin_tab_settings => 'Settings';

  @override
  String get admin_refresh => 'Refresh';

  @override
  String get admin_reports_open => 'Open';

  @override
  String get admin_reports_closed => 'Closed';

  @override
  String get admin_reports_none => 'There are no open reports.';

  @override
  String get admin_reports_none_closed => 'There are no closed reports yet.';

  @override
  String get admin_target_message => 'Message';

  @override
  String get admin_target_profile => 'Nickname';

  @override
  String get admin_target_team_message => 'Team chat';

  @override
  String get admin_target_team => 'Team name';

  @override
  String admin_earlier_decisions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count earlier decisions about this user',
      one: '1 earlier decision about this user',
    );
    return '$_temp0';
  }

  @override
  String admin_reported_user(String nickname) {
    return 'Reported: $nickname';
  }

  @override
  String get admin_decide => 'Take action';

  @override
  String get admin_dismiss => 'No action needed';

  @override
  String get admin_report_dismissed => 'Report closed';

  @override
  String get admin_resolution_dismissed => 'Closed without action';

  @override
  String get admin_resolution_actioned => 'Closed with action';

  @override
  String admin_decision_title(String nickname) {
    return 'Take action: $nickname';
  }

  @override
  String get admin_decision_submit => 'Apply';

  @override
  String get admin_decision_done => 'Done. The email to the user is waiting on the Decisions tab.';

  @override
  String get admin_decision_none => 'Choose at least one measure.';

  @override
  String get admin_decision_name_missing => 'Enter the new name.';

  @override
  String get admin_action_remove_content => 'Delete the message';

  @override
  String get admin_action_rename_user => 'Replace the nickname';

  @override
  String get admin_action_rename_team => 'Replace the team name';

  @override
  String get admin_new_name => 'New name';

  @override
  String get admin_new_name_rules => '3–20 characters: lowercase letters without accents, digits, dot and underscore.';

  @override
  String get admin_sanction_none => 'No warning or suspension';

  @override
  String get admin_sanction_warn => 'Warning';

  @override
  String get admin_sanction_suspend => 'Suspension';

  @override
  String admin_suspend_days(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get admin_suspend_forever => 'Without an end';

  @override
  String get admin_reason => 'Reason';

  @override
  String get admin_reason_info => 'The user gets this in the email.';

  @override
  String get admin_reason_missing => 'Enter the reason.';

  @override
  String get admin_refusal_protected => 'You cannot take action against this user.';

  @override
  String get admin_refusal_already_resolved => 'This report has already been closed.';

  @override
  String get admin_refusal_content_gone => 'The message is already gone.';

  @override
  String get admin_refusal_invalid_name => 'This name is not valid.';

  @override
  String get admin_refusal_name_taken => 'This nickname is taken.';

  @override
  String get admin_refusal_no_team => 'This user is no longer the captain of a team.';

  @override
  String get admin_refusal_insufficient_balance => 'The balance is lower than this.';

  @override
  String get admin_refusal_wrong_name => 'This is not their nickname.';

  @override
  String get admin_refusal_out_of_range => 'The value is out of range.';

  @override
  String get admin_refusal_conflict => 'This conflicts with another setting. The smallest stake cannot exceed the largest, and that cannot exceed the largest payout.';

  @override
  String get admin_done_warn => 'Warning';

  @override
  String get admin_done_remove_content => 'The reported message was deleted';

  @override
  String admin_done_rename_user(String old, String name) {
    return 'New nickname: $name instead of $old';
  }

  @override
  String admin_done_rename_team(String old, String name) {
    return 'New team name: $name instead of $old';
  }

  @override
  String admin_done_suspend_until(String time) {
    return 'The account is suspended until $time';
  }

  @override
  String get admin_done_suspend => 'The account is suspended without an end';

  @override
  String get admin_done_lift_suspension => 'The suspension was lifted';

  @override
  String admin_done_adjust_balance(String amount) {
    return 'Balance correction: $amount';
  }

  @override
  String admin_decision_reason(String reason) {
    return 'Reason: $reason';
  }

  @override
  String get admin_decisions_none => 'There are no decisions yet.';

  @override
  String get admin_decisions_unsent => 'Email not sent';

  @override
  String get admin_decisions_none_unsent => 'Every email has been sent.';

  @override
  String admin_email_to(String email) {
    return 'To: $email';
  }

  @override
  String get admin_email_write => 'Write email';

  @override
  String get admin_email_mark_sent => 'I sent it';

  @override
  String get admin_email_copy => 'Copy text';

  @override
  String get admin_email_copied => 'The text of the email was copied.';

  @override
  String get admin_email_no_app => 'No email app opened. Copy the text and send it that way.';

  @override
  String get admin_email_waiting => 'The email has not been sent yet.';

  @override
  String admin_email_sent_at(String time) {
    return 'Email sent: $time';
  }

  @override
  String get admin_email_subject => 'Decision about your Tipsterino account';

  @override
  String admin_email_greeting(String nickname) {
    return 'Hi $nickname,';
  }

  @override
  String get admin_email_decision => 'We made this decision about your account:';

  @override
  String admin_email_reason(String reason) {
    return 'The reason: $reason';
  }

  @override
  String admin_email_content(String content) {
    return 'The content concerned: \"$content\"';
  }

  @override
  String get admin_email_appeal => 'The rules are in sections 8 and 9 of the Terms and Conditions. If you disagree with the decision, reply to this email and we will review it. You can also go to court.';

  @override
  String get admin_users_search => 'Nickname or email address';

  @override
  String get admin_nickname => 'Nickname';

  @override
  String get admin_users_suspended => 'Only suspended';

  @override
  String get admin_users_none => 'No such user.';

  @override
  String get admin_users_cut => 'Only the first 50 are shown. Narrow the search.';

  @override
  String admin_registered(String time) {
    return 'Registered: $time';
  }

  @override
  String get admin_staff => 'staff';

  @override
  String get admin_suspended => 'Suspended';

  @override
  String admin_open_reports(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count open reports',
      one: '1 open report',
    );
    return '$_temp0';
  }

  @override
  String admin_until(String time) {
    return 'until $time';
  }

  @override
  String get admin_user_title => 'User';

  @override
  String get admin_user_gone => 'This user no longer exists.';

  @override
  String get admin_user_role => 'Role';

  @override
  String get admin_role_moderator => 'Moderator';

  @override
  String get admin_user_email => 'Email address';

  @override
  String admin_user_email_unconfirmed(String email) {
    return '$email (not confirmed)';
  }

  @override
  String get admin_user_registered => 'Registered';

  @override
  String get admin_user_last_sign_in => 'Last sign-in';

  @override
  String get admin_user_balance => 'Balance';

  @override
  String get admin_user_team => 'Team';

  @override
  String admin_user_captain(String team) {
    return '$team (captain)';
  }

  @override
  String get admin_user_reports => 'Reports about them';

  @override
  String admin_user_reports_count(int all, int open) {
    return '$all, open: $open';
  }

  @override
  String get admin_lift_suspension => 'Lift suspension';

  @override
  String get admin_adjust_balance => 'Correct TippCoins';

  @override
  String get admin_adjust_credit => 'Credit';

  @override
  String get admin_adjust_debit => 'Deduct';

  @override
  String get admin_adjust_balance_amount => 'TippCoin';

  @override
  String get admin_adjust_balance_reason_info => 'The user also sees it among their TippCoin movements.';

  @override
  String get admin_adjust_balance_invalid => 'Enter a whole number above zero, at most one million.';

  @override
  String get admin_adjust_points => 'Correct TippDucks';

  @override
  String get admin_adjust_points_amount => 'TippDuck';

  @override
  String get admin_adjust_points_reason_info => 'The player is not told about it in the app.';

  @override
  String admin_adjust_points_invalid(int max) {
    return 'Enter a whole number above zero, at most $max.';
  }

  @override
  String get admin_make_moderator => 'Make moderator';

  @override
  String get admin_remove_moderator => 'Remove as moderator';

  @override
  String get admin_moderator_info => 'A moderator decides about reports and can suspend for up to 30 days. They do not see email addresses, balances or settings.';

  @override
  String get admin_delete_user => 'Delete account';

  @override
  String get admin_delete_user_submit => 'Delete for good';

  @override
  String admin_delete_user_info(String nickname) {
    return 'The account of $nickname is deleted for good with all its data, including the email address. If they have to be told, write to them first. To confirm, enter the nickname.';
  }

  @override
  String get admin_delete_user_done => 'Account deleted';

  @override
  String get admin_setting_info => 'The change applies at once, to every player.';

  @override
  String get admin_setting_feed_info => 'Friends will only see tips made after this change. Earlier tips will not appear.';

  @override
  String admin_setting_range(String min, String max) {
    return 'Between $min and $max';
  }

  @override
  String get admin_setting_save => 'Save';

  @override
  String get admin_setting_turn_on => 'Turn on';

  @override
  String get admin_setting_turn_off => 'Turn off';

  @override
  String get admin_setting_saved => 'Saved';

  @override
  String get admin_setting_changes => 'Latest changes';

  @override
  String get admin_setting_changes_none => 'There are no changes yet.';

  @override
  String get admin_role_tester => 'Tester';

  @override
  String get admin_make_tester => 'Make a tester';

  @override
  String get admin_remove_tester => 'No longer a tester';

  @override
  String get admin_tester_info => 'A tester also sees the features set to “Testers only”. The staff always sees them.';

  @override
  String get admin_setting_off => 'Off';

  @override
  String get admin_setting_testers => 'Testers only';

  @override
  String get admin_setting_on => 'On';

  @override
  String get result_week => 'The week is over';

  @override
  String get result_month => 'The month is over';

  @override
  String get result_close => 'Close';

  @override
  String get result_no_place => 'No place for you this time';

  @override
  String result_place(String place, int players) {
    return 'You finished no. $place of $players players';
  }

  @override
  String result_summary(String net, int won, int tickets) {
    return '$net, $won of $tickets tickets won';
  }

  @override
  String result_best_tip(String match, String outcome, String odds) {
    return 'Your best hit: $match, $outcome, $odds';
  }

  @override
  String result_friends(String name) {
    return '$name finished first among your friends.';
  }

  @override
  String get result_friends_me => 'You finished first among your friends!';

  @override
  String get medals_title => 'Medals';

  @override
  String medals_week(int place) {
    return 'No. $place on the weekly leaderboard';
  }

  @override
  String medals_month(int place) {
    return 'No. $place on the monthly leaderboard';
  }

  @override
  String medals_count(int count) {
    return '$count×';
  }

  @override
  String get event_medal_title => 'You won a medal';

  @override
  String get shop_title => 'Shop';

  @override
  String shop_points(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count TippDucks',
      one: '$count TippDuck',
    );
    return '$_temp0';
  }

  @override
  String shop_how(String game, String win) {
    return 'You get these for playing: challenges, team matches and games against the machine. A finished game: $game. A won game: $win.';
  }

  @override
  String shop_week(int challenges, int maxChallenges, int machine, int maxMachine) {
    return 'Counted this week: challenges $challenges/$maxChallenges, games against the machine $machine/$maxMachine';
  }

  @override
  String get shop_no_money => 'Nothing here can be bought with money. What you have collected does not expire, and cannot be sent or cashed in.';

  @override
  String get shop_load_error => 'The shop could not be loaded.';

  @override
  String get shop_owned => 'Yours';

  @override
  String get shop_used => 'In use';

  @override
  String shop_buy(String points) {
    return 'Buy ($points)';
  }

  @override
  String shop_missing(String points) {
    return 'You still need $points.';
  }

  @override
  String get shop_use => 'Use this';

  @override
  String get shop_take_off => 'Stop using this';

  @override
  String get shop_price_changed => 'The price has changed. Have a look at the new one.';

  @override
  String get shop_not_enough => 'You have not collected enough yet.';

  @override
  String get shop_not_available => 'This is not available now.';

  @override
  String get shop_emoji => 'Emoji';

  @override
  String get shop_emoji_hint => 'Send them at the end of a challenge and in messages.';

  @override
  String get shop_emoji_owned => 'Choose from them at the end of a challenge and in your messages.';

  @override
  String get shop_emoji_joy => 'Good mood';

  @override
  String get shop_emoji_mad => 'Bad day';

  @override
  String get shop_emoji_match => 'Match day';

  @override
  String get emoji_choose => 'Send your opponent an emoji!';

  @override
  String get emoji_send => 'Send an emoji';

  @override
  String get emoji_more => 'More in the shop';

  @override
  String get shop_card_crowd => 'Home end';

  @override
  String get shop_celebration_smash => 'Screamer';

  @override
  String get shop_crest_lion => 'Lion';

  @override
  String get shop_crest_wolf => 'Wolf';

  @override
  String get shop_crest_bear => 'Bear';

  @override
  String get shop_crest_eagle => 'Eagle';

  @override
  String get shop_crest_shark => 'Shark';

  @override
  String get shop_crest_fox => 'Fox';

  @override
  String get shop_crest_tiger => 'Tiger';

  @override
  String get shop_crest_boar => 'Boar';

  @override
  String get shop_crest_dragon => 'Dragon';

  @override
  String get shop_crest_octopus => 'Octopus';

  @override
  String get emoji_wink => 'Winking ball';

  @override
  String get emoji_high_five => 'Ball giving a high five';

  @override
  String get emoji_laugh => 'Ball crying with laughter';

  @override
  String get emoji_cool => 'Ball in sunglasses';

  @override
  String get emoji_love => 'Ball in love';

  @override
  String get emoji_king => 'Ball with a crown';

  @override
  String get emoji_party => 'Ball at a party';

  @override
  String get emoji_cheeky => 'Ball sticking its tongue out';

  @override
  String get emoji_cry => 'Crying ball';

  @override
  String get emoji_angry => 'Angry ball';

  @override
  String get emoji_shock => 'Shocked ball';

  @override
  String get emoji_dizzy => 'Dizzy ball';

  @override
  String get emoji_nervous => 'Nervous ball';

  @override
  String get emoji_sleepy => 'Sleeping ball';

  @override
  String get emoji_red_card => 'Red card';

  @override
  String get emoji_yellow_card => 'Yellow card';

  @override
  String get emoji_whistle => 'Referee blowing the whistle';

  @override
  String get emoji_gloves => 'Ball in goalkeeper gloves';

  @override
  String get emoji_fan => 'Ball in a fan scarf';

  @override
  String get emoji_on_fire => 'Ball on fire';

  @override
  String get shop_shirts => 'Shirts';

  @override
  String get shop_shirts_hint => 'Shown beside your avatar. If you have designed a shirt, it gets that number, and your own shirt is back when you take this one off.';

  @override
  String get shop_shirt_tiger => 'Tiger stripes';

  @override
  String get shop_shirt_galaxy => 'Galaxy';

  @override
  String get shop_shirt_flames => 'Flames';

  @override
  String get shop_shirt_retro => 'Retro';

  @override
  String get shop_shirt_ice => 'Ice';

  @override
  String get shop_shirt_nineties => 'Nineties';

  @override
  String get shop_shelves => 'Shelves';

  @override
  String get shop_shelf_now => 'Now';

  @override
  String get shop_shelf_challenge => 'Challenge';

  @override
  String get shop_shelf_team => 'Team';

  @override
  String get shop_new => 'New in the shop';

  @override
  String get shop_hats => 'Hats';

  @override
  String get shop_hats_hint => 'They fit every avatar, and are seen wherever your avatar is.';

  @override
  String get shop_season_snow => 'Snow match';

  @override
  String get shop_season_carnival => 'Carnival';

  @override
  String get shop_season_finals => 'Month of finals';

  @override
  String get shop_season_halloween => 'Halloween';

  @override
  String shop_season_until(String day, String isFirst) {
    return 'Available until $day';
  }

  @override
  String get shop_season_again => 'It is back next year. What you buy stays yours.';

  @override
  String shop_season_next(String day) {
    return 'The next collection arrives on $day.';
  }

  @override
  String shop_season_item(String until) {
    return '$until, and again next year. If you buy it, it stays yours.';
  }

  @override
  String get shop_season_kept => 'It is yours, and stays yours.';

  @override
  String get shop_season_over => 'It is not sold now, but it is yours, and you can use it.';

  @override
  String get shop_celebration_snowballs => 'Snowball storm';

  @override
  String get shop_celebration_pinata => 'Piñata';

  @override
  String get shop_celebration_trophy => 'Trophy lift';

  @override
  String get shop_celebration_pumpkin => 'Pumpkin head';

  @override
  String get shop_celebration_ducks => 'Raining ducks';

  @override
  String get shop_celebration_wave => 'The wave';

  @override
  String get shop_card_snow => 'Snow match';

  @override
  String get shop_card_carnival => 'Carnival night';

  @override
  String get shop_card_podium => 'Trophy ceremony';

  @override
  String get shop_card_spooky => 'Haunted pitch';

  @override
  String get shop_card_rain => 'Rainy match';

  @override
  String get shop_card_street => 'Street football';

  @override
  String get shop_shirt_knit => 'Knitted';

  @override
  String get shop_shirt_harlequin => 'Harlequin';

  @override
  String get shop_shirt_gold => 'Gold';

  @override
  String get shop_shirt_bones => 'Skeleton';

  @override
  String get shop_shirt_ducky => 'Rubber ducks';

  @override
  String get shop_shirt_melon => 'Watermelon';

  @override
  String get shop_shirt_neon => 'Neon';

  @override
  String get shop_hat_cap => 'Baseball cap';

  @override
  String get shop_hat_viking => 'Viking helmet';

  @override
  String get shop_hat_propeller => 'Propeller hat';

  @override
  String get shop_hat_crown => 'Crown';

  @override
  String get shop_hat_cowboy => 'Cowboy hat';

  @override
  String get shop_hat_chef => 'Chef’s hat';

  @override
  String get shop_hat_bobble => 'Bobble hat';

  @override
  String get shop_hat_jester => 'Jester hat';

  @override
  String get shop_hat_laurel => 'Laurel wreath';

  @override
  String get shop_hat_witch => 'Witch’s hat';

  @override
  String get shop_emoji_duck => 'TippDuck';

  @override
  String get emoji_duck_laugh => 'Laughing duck';

  @override
  String get emoji_duck_cool => 'Cool duck in sunglasses';

  @override
  String get emoji_duck_love => 'Duck in love';

  @override
  String get emoji_duck_cry => 'Crying duck';

  @override
  String get emoji_duck_angry => 'Angry duck';

  @override
  String get emoji_duck_shock => 'Surprised duck';

  @override
  String get shop_cards => 'Challenge cards';

  @override
  String get shop_cards_hint => 'The background of the challenges you start. Your friend sees it too.';

  @override
  String get shop_card_night => 'Night match';

  @override
  String get shop_card_derby => 'Derby';

  @override
  String get shop_card_final => 'Final';

  @override
  String get shop_celebrations => 'Celebrations';

  @override
  String get shop_celebrations_hint => 'Shown when you win a challenge. Your opponent sees it too.';

  @override
  String get shop_celebration_confetti => 'Confetti';

  @override
  String get shop_celebration_fireworks => 'Fireworks';

  @override
  String get shop_crests => 'Team crests';

  @override
  String get shop_crests_hint => 'It belongs to the whole team, and your opponents see it too. The captain decides which one to show.';

  @override
  String get shop_crest_captain => 'Your team already has it. The captain decides which crest to show.';

  @override
  String get shop_crest_fire => 'Fire';

  @override
  String get shop_crest_bolt => 'Lightning';

  @override
  String get shop_crest_paw => 'Paw';

  @override
  String get shop_crest_rocket => 'Rocket';

  @override
  String get shop_crest_anchor => 'Anchor';

  @override
  String get rescue_title => 'VAR';

  @override
  String get rescue_item => 'Review of a lost ticket';

  @override
  String rescue_hint(int tips, String coins, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'If one single tip loses a ticket of at least $tips tips, you can ask for a VAR review on its page. The wrong tip is taken out, and you get back up to $coins. $count times a month.',
      one: 'If one single tip loses a ticket of at least $tips tips, you can ask for a VAR review on its page. The wrong tip is taken out, and you get back up to $coins. Once a month.',
    );
    return '$_temp0';
  }

  @override
  String get rescue_waiting => 'One of your tips was wrong. If the others are right, you can ask for a VAR review.';

  @override
  String rescue_available(String coins) {
    return 'Only one tip was wrong. With a VAR review it is taken out, and you get back $coins. On the leaderboard the ticket stays lost.';
  }

  @override
  String rescue_button(String points) {
    return 'Ask for a VAR review ($points)';
  }

  @override
  String rescue_question(String points, String coins) {
    return 'Ask for a VAR review? It costs $points, and you get back $coins.';
  }

  @override
  String get rescue_confirm => 'Ask for it';

  @override
  String rescue_until(String date) {
    return 'Available until $date';
  }

  @override
  String get rescue_month_used => 'You have no VAR review left this month.';

  @override
  String rescue_next(String date) {
    return 'The next one is available from $date';
  }

  @override
  String rescue_used(String coins) {
    return 'You got back $coins after the VAR review.';
  }

  @override
  String get wallet_type_rescue => 'VAR, TippCoin returned';

  @override
  String get cups_title => 'Friends\' cups';

  @override
  String get cups_one => 'Cup';

  @override
  String get cups_new => 'New cup';

  @override
  String get cups_new_hint => 'The same games every week or every day, no stakes';

  @override
  String get cups_load_error => 'The cup could not be loaded.';

  @override
  String get cups_not_found => 'This cup is not available any more.';

  @override
  String get cups_intro_title => 'Your own cup for your friends';

  @override
  String get cups_intro => 'You all tip on the same games every week or every day, without stakes. The winner\'s name goes on the trophy.';

  @override
  String get cups_name => 'What should the cup be called?';

  @override
  String get cups_pick_trophy => 'Pick a trophy!';

  @override
  String cups_trophy(String shape) {
    String _temp0 = intl.Intl.selectLogic(
      shape,
      {
        'classic': 'Classic gold cup',
        'ball': 'Cup with a football',
        'stars': 'Cup with stars',
        'mug': 'Mug',
        'other': 'Cup',
      },
    );
    return '$_temp0';
  }

  @override
  String get cups_pick_rhythm => 'How often do you tip?';

  @override
  String get cups_rhythm_week => 'Weekly';

  @override
  String get cups_rhythm_day => 'Daily';

  @override
  String cups_rhythm_week_hint(int matches) {
    String _temp0 = intl.Intl.pluralLogic(
      matches,
      locale: localeName,
      other: '$matches shared games each weekend.',
      one: 'One shared game each weekend.',
    );
    return '$_temp0';
  }

  @override
  String cups_rhythm_day_hint(int matches) {
    String _temp0 = intl.Intl.pluralLogic(
      matches,
      locale: localeName,
      other: '$matches shared games a day. A day without enough games is skipped, and the cup lasts longer.',
      one: 'One shared game a day. A day without enough games is skipped, and the cup lasts longer.',
    );
    return '$_temp0';
  }

  @override
  String get cups_pick_length => 'How long should it last?';

  @override
  String cups_length_weeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count weeks',
      one: '1 week',
    );
    return '$_temp0';
  }

  @override
  String cups_length_days(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get cups_pick_friends => 'Who do you invite?';

  @override
  String get cups_invite_later => 'You can invite players later too, and those without an account by a link.';

  @override
  String get cups_no_friends_yet => 'You can start the cup without friends too. Then invite anybody by a link, even those without an account.';

  @override
  String get cups_beta_perk => 'A perk for beta testers: you can start cups for free now. In the final version this will be part of the paid membership.';

  @override
  String get cups_create => 'Start the cup';

  @override
  String cups_round_week(int number) {
    return 'Week $number';
  }

  @override
  String cups_round_day(int number) {
    return 'Day $number';
  }

  @override
  String cups_plan_week(int length, int matches) {
    String _temp0 = intl.Intl.pluralLogic(
      matches,
      locale: localeName,
      other: 'For $length weeks you all tip on the same $matches games every week. No stakes, the most points win.',
      one: 'For $length weeks you all tip on the same game every week. No stakes, the most points win.',
    );
    return '$_temp0';
  }

  @override
  String cups_plan_day(int length, int matches) {
    String _temp0 = intl.Intl.pluralLogic(
      matches,
      locale: localeName,
      other: 'For $length days you all tip on the same $matches games every day. No stakes, the most points win.',
      one: 'For $length days you all tip on the same game every day. No stakes, the most points win.',
    );
    return '$_temp0';
  }

  @override
  String cups_status_missing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more players are needed to start.',
      one: '1 more player is needed to start.',
    );
    return '$_temp0';
  }

  @override
  String get cups_status_ready_week => 'You are enough! The first round opens on Tuesday or later, once the weekend\'s games are known.';

  @override
  String get cups_status_ready_day => 'You are enough! You can start tomorrow if there are enough games.';

  @override
  String cups_status_open(String round, String time) {
    return '$round: you have not tipped yet. Deadline: $time';
  }

  @override
  String cups_status_running(String round) {
    return '$round: the games are on';
  }

  @override
  String get cups_status_next => 'The next round opens soon.';

  @override
  String get cups_status_won => 'You won!';

  @override
  String cups_status_winner(String names) {
    return 'Winner: $names';
  }

  @override
  String get cups_status_no_winner => 'Nobody won this cup.';

  @override
  String cups_points(String points) {
    return '$points points';
  }

  @override
  String cups_invitation(String name) {
    return '$name invited you to their cup';
  }

  @override
  String get cups_join => 'I\'m in';

  @override
  String get cups_joined => 'You are in the cup!';

  @override
  String get cups_free => 'It is free for you, and needs no TippCoins.';

  @override
  String cups_edition(String name, int edition) {
    return '$name, edition $edition';
  }

  @override
  String cups_edition_number(int edition) {
    return 'Edition $edition';
  }

  @override
  String get cups_table => 'Standings';

  @override
  String cups_players(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count players',
      one: '1 player',
    );
    return '$_temp0';
  }

  @override
  String get cups_my_rounds => 'Your rounds';

  @override
  String get cups_dropped => 'Your weakest, so it does not count';

  @override
  String get cups_missed => 'You did not tip';

  @override
  String get cups_history => 'Names on the trophy';

  @override
  String get cups_rules => 'Every hit is worth the odds of the tip. With equal points more hits decide, and if those are equal too, you win together. The cup gives no XP and no TippCoins.';

  @override
  String get cups_rules_week => 'From the second week on your weakest week does not count.';

  @override
  String get cups_rules_day => 'Of every seven days your weakest one does not count, from the second day on.';

  @override
  String cups_tippers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count players have tipped so far.',
      one: '1 player has tipped so far.',
      zero: 'Nobody has tipped yet.',
    );
    return '$_temp0';
  }

  @override
  String get cups_invite => 'Invite a player';

  @override
  String get cups_invite_player => 'Player';

  @override
  String cups_places(int count, int max) {
    return '$count of $max places are taken.';
  }

  @override
  String get cups_no_friends => 'You have no friends here yet. Send them the link!';

  @override
  String get cups_link_intro => 'Send them this link. After signing up they will be in your cup.';

  @override
  String cups_invite_message(String cup, String link) {
    return 'Join my cup in Tipsterino: $cup! It is free, and we do not play for real money. $link';
  }

  @override
  String get cups_share_button => 'Share';

  @override
  String cups_share(String cup, String names, String points) {
    return 'The cup is over! $cup, winner: $names, $points points. #Tipsterino';
  }

  @override
  String get cups_repeat => 'Start the next edition';

  @override
  String get cups_call_off => 'Call off the cup';

  @override
  String get cups_call_off_question => 'Call off the cup? The other players will be told.';

  @override
  String get cups_leave => 'Leave the cup';

  @override
  String get cups_leave_question => 'Leave the cup? Your points will be lost, and you cannot come back.';

  @override
  String cups_wins(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cups won',
      one: '1 cup won',
    );
    return '$_temp0';
  }

  @override
  String get cups_error_too_many => 'You cannot organise more cups at the same time. Finish one first!';

  @override
  String get cups_error_full => 'This cup is full.';

  @override
  String get cups_error_closed => 'This cup has already started, nobody can join any more.';

  @override
  String get cups_error_unavailable => 'This player cannot be invited now.';

  @override
  String cups_landing_heading(String name, String cup) {
    return '$name invites you to a cup: $cup';
  }

  @override
  String get cups_landing_guest => 'You will be in the cup right after signing up.';

  @override
  String event_cup_body(String code, String place) {
    String _temp0 = intl.Intl.selectLogic(
      code,
      {
        'invited': 'You are invited to this cup. Are you in?',
        'started': 'The cup has started. Send your tips!',
        'won': 'You won the cup! Your name is on it.',
        'over': 'The cup is over. Your place: $place.',
        'called_off': 'This cup was called off.',
        'other': 'Cup news',
      },
    );
    return '$_temp0';
  }

  @override
  String get guide_title => 'Guide';

  @override
  String get guide_hint => 'Shows you around the app in a few short steps';

  @override
  String guide_welcome_name(String name) {
    return 'Hi, $name!';
  }

  @override
  String get guide_welcome => 'Hi!';

  @override
  String get guide_welcome_text => 'In Tipsterino you tip on matches against your friends and the machine, without real money. Shall we look around? It takes half a minute.';

  @override
  String get guide_begin => 'Let\'s start!';

  @override
  String get guide_skip => 'Skip';

  @override
  String get guide_next => 'Next';

  @override
  String get guide_play => 'Here you play with others';

  @override
  String get guide_play_text => 'Challenge a friend, or play against the machine! Neither needs any TippCoin.';

  @override
  String get guide_friends => 'Bring your friends too!';

  @override
  String get guide_friends_text => 'Here you can search for them by name, or send them an invite link.';

  @override
  String get guide_team => 'Easier in a team';

  @override
  String get guide_team_together => 'If you have a bad week, the others can still turn the weekly team match around.';

  @override
  String get guide_team_week_off => 'If you miss a week, the others still play for the team.';

  @override
  String get guide_team_chat => 'You can talk about the tips in the team chat.';

  @override
  String get guide_team_xp => 'If you win, everybody who tipped gets XP.';

  @override
  String get guide_shop => 'Playing with others pays off';

  @override
  String guide_shop_points(String game, String win) {
    return 'A challenge, a team match or a game against the machine brings $game, and $win if you win.';
  }

  @override
  String get guide_shop_items => 'In the shop you can spend them on shirts, emoji and goal celebrations, for example.';

  @override
  String get guide_shop_place => 'You can open the shop from your profile.';

  @override
  String get guide_shop_no_money => 'Nothing can be bought with money, and what you have collected does not expire.';

  @override
  String get guide_ticket => 'You can build tickets too';

  @override
  String get guide_ticket_text => 'Tap an odds, and it is on your slip. Tickets need TippCoin, and you can pick up a little more every day.';

  @override
  String get guide_start => 'Let the game begin!';

  @override
  String get guide_start_machine => 'You can play against the machine right now.';

  @override
  String get guide_start_steps => '“First steps” shows what else is worth trying.';

  @override
  String get guide_start_again => 'You can restart this guide from the settings at any time.';

  @override
  String get guide_play_machine => 'Play the machine';

  @override
  String get guide_look_around => 'Look around';

  @override
  String guide_progress(int step, int count) {
    return 'Step $step of $count';
  }

  @override
  String get shirt_title => 'My shirt';

  @override
  String get shirt_design => 'Design a shirt';

  @override
  String get shirt_change => 'Change my shirt';

  @override
  String get shirt_pattern => 'Pattern';

  @override
  String get shirt_colors => 'Colours';

  @override
  String get shirt_save => 'Save the shirt';

  @override
  String get shirt_saved => 'Done, this is your shirt now!';

  @override
  String get shirt_remove => 'Take the shirt off';

  @override
  String get shirt_not_allowed => 'You can’t design a new shirt right now. The one you have stays.';

  @override
  String get shirt_load_error => 'The shirt could not be loaded.';

  @override
  String get shirt_where => 'Your shirt shows on your profile, in challenges, in cups and in your team, with your nickname on the back. Whoever sees your avatar sees your shirt too.';

  @override
  String shirt_number(int number) {
    return 'Number $number';
  }

  @override
  String get shirt_number_less => 'Lower number';

  @override
  String get shirt_number_more => 'Higher number';

  @override
  String shirt_pattern_name(String pattern) {
    String _temp0 = intl.Intl.selectLogic(
      pattern,
      {
        'plain': 'Plain',
        'stripes': 'Stripes',
        'hoops': 'Hoops',
        'halves': 'Halves',
        'sash': 'Sash',
        'checks': 'Checks',
        'chevron': 'Chevron',
        'band': 'Chest band',
        'lightning': 'Lightning',
        'rays': 'Sun rays',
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
        'red': 'Red',
        'burgundy': 'Burgundy',
        'orange': 'Orange',
        'yellow': 'Yellow',
        'green': 'Green',
        'teal': 'Teal',
        'sky': 'Sky blue',
        'blue': 'Blue',
        'purple': 'Purple',
        'pink': 'Pink',
        'white': 'White',
        'black': 'Black',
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
        'main': 'Base',
        'pattern': 'Pattern',
        'sleeves': 'Sleeves and collar',
        'other': '?',
      },
    );
    return '$_temp0';
  }

  @override
  String get gifts_title => 'My gifts';

  @override
  String get gifts_intro => 'A new gift comes on the first day of every month: an avatar or a goal celebration. What is yours stays yours.';

  @override
  String gifts_of_month(String month) {
    return 'Monthly gift: $month';
  }

  @override
  String gifts_arrived(String month) {
    return 'Your $month gift is here!';
  }

  @override
  String get gifts_avatar => 'Avatar';

  @override
  String get gifts_celebration => 'Goal celebration: it plays at the end of the challenges you win, and your opponent sees it too.';

  @override
  String get gifts_use_avatar => 'Make it my avatar';

  @override
  String get gifts_use_celebration => 'Celebrate with this';

  @override
  String get gifts_stop_celebration => 'Stop celebrating with this';

  @override
  String get gifts_later => 'Keep it for later';

  @override
  String get gifts_avatar_used => 'This is your avatar now. You can choose another one on your profile at any time.';

  @override
  String get gifts_forever => 'This one stays yours.';

  @override
  String gifts_coming(String month) {
    return 'This gift comes on the first of $month.';
  }

  @override
  String get gifts_missed => 'You missed this one.';

  @override
  String get gifts_used => 'In use';

  @override
  String get gifts_load_error => 'Your gifts could not be loaded.';

  @override
  String gift_name(String gift) {
    String _temp0 = intl.Intl.selectLogic(
      gift,
      {
        'polar': 'Polar bear keeper',
        'slide': 'Knee slide',
        'panda': 'Panda referee',
        'ducks': 'Ducks on the pitch',
        'lion': 'Lion champion',
        'seal': 'Juggling seal',
        'tiger': 'Tiger striker',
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
        'bronze': 'Bronze member',
        'silver': 'Silver member',
        'gold': 'Gold member',
        'other': 'Member',
      },
    );
    return '$_temp0';
  }

  @override
  String gifts_club_months(int months) {
    String _temp0 = intl.Intl.pluralLogic(
      months,
      locale: localeName,
      other: 'for $months months',
      one: 'for 1 month',
    );
    return '$_temp0';
  }

  @override
  String get gifts_club_show => 'Show my badge on my profile';

  @override
  String get tip_helper_title => 'Tip helper';

  @override
  String get tip_helper_info => 'Short facts under the matches while you tip';

  @override
  String tip_helper_place(int rank, int other) {
    return 'No. $rank in the table, the opponent is No. $other.';
  }

  @override
  String tip_helper_run(String run) {
    String _temp0 = intl.Intl.selectLogic(
      run,
      {
        'allWon': 'won all of the last 5 matches.',
        'fourWon': 'won 4 of the last 5 matches.',
        'unbeaten': 'unbeaten in the last 5 matches.',
        'allLost': 'lost all of the last 5 matches.',
        'fourLost': 'lost 4 of the last 5 matches.',
        'winless': 'no win in the last 5 matches.',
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
      other: '$count players are surely out.',
      one: 'one player is surely out.',
    );
    return '$_temp0';
  }

  @override
  String tip_helper_own_team(int hits, int tips) {
    String _temp0 = intl.Intl.pluralLogic(
      hits,
      locale: localeName,
      other: '$hits of your $tips tips on their win were right.',
      one: 'one of your $tips tips on their win was right.',
      zero: 'none of your $tips tips on their win was right.',
    );
    return '$_temp0';
  }

  @override
  String tip_helper_own_league(int hits, int tips) {
    String _temp0 = intl.Intl.pluralLogic(
      hits,
      locale: localeName,
      other: '$hits of your $tips tips in this league were right.',
      one: 'One of your $tips tips in this league was right.',
      zero: 'None of your $tips tips in this league was right.',
    );
    return '$_temp0';
  }

  @override
  String get membership_title => 'Club membership';

  @override
  String get membership_open => 'More games with a membership';

  @override
  String get membership_for_members => 'For members';

  @override
  String get membership_headline => 'Play more with your friends!';

  @override
  String get membership_intro => 'As a member you play more games a day, and you can organise the cup.';

  @override
  String get membership_gives => 'What you get';

  @override
  String get membership_yours => 'All of this is yours';

  @override
  String get membership_machine => 'Games against the machine';

  @override
  String get membership_challenges => 'Challenges you start';

  @override
  String get membership_daily => 'a day';

  @override
  String membership_free(int count) {
    return '$count for free';
  }

  @override
  String get membership_cups => 'Organise your own cups';

  @override
  String get membership_cups_hint => 'Your friends play in them for free.';

  @override
  String get membership_shirt => 'Design your own shirt';

  @override
  String get membership_gifts => 'A new gift every month';

  @override
  String get membership_badge => 'And a member badge on your profile';

  @override
  String get membership_past => 'It also tells about your own earlier tips.';

  @override
  String get membership_fair_title => 'Fair play';

  @override
  String membership_paid(String interval) {
    String _temp0 = intl.Intl.selectLogic(
      interval,
      {
        'year': 'a year',
        'other': 'a month',
      },
    );
    return '$_temp0';
  }

  @override
  String get membership_fair => 'It gives no TippCoin and no advantage in the rankings. Accepting challenges and joining cups stays free for everybody.';

  @override
  String get membership_price => 'Choose one';

  @override
  String membership_market(String market) {
    String _temp0 = intl.Intl.selectLogic(
      market,
      {
        'hu': 'Hungary',
        'other': 'Another country',
      },
    );
    return '$_temp0';
  }

  @override
  String membership_interval(String interval) {
    String _temp0 = intl.Intl.selectLogic(
      interval,
      {
        'year': 'Yearly membership',
        'other': 'Monthly membership',
      },
    );
    return '$_temp0';
  }

  @override
  String membership_per_month(String price) {
    return 'about $price a month';
  }

  @override
  String membership_renews(String interval) {
    String _temp0 = intl.Intl.selectLogic(
      interval,
      {
        'year': 'It renews every year until you cancel.',
        'other': 'It renews every month until you cancel.',
      },
    );
    return '$_temp0 You can cancel at any time and stay a member until the end of the paid period.';
  }

  @override
  String get membership_only_hungary => 'For now it can only be bought with a billing address in Hungary.';

  @override
  String get membership_consent => 'I accept the terms and ask for the membership to start right away. I can withdraw within 14 days of the purchase without giving a reason and get the full price back.';

  @override
  String get membership_pay => 'Order with obligation to pay';

  @override
  String get membership_stripe => 'You pay on the page of Stripe. We do not see your card details.';

  @override
  String get membership_member => 'You are a member';

  @override
  String get membership_welcome => 'Welcome to the club!';

  @override
  String membership_renews_on(String date) {
    return 'Renews on $date';
  }

  @override
  String membership_ends(String date) {
    return 'Cancelled. You are a member until $date';
  }

  @override
  String get membership_payment_failed => 'Your card could not be charged for the renewal. Please check it to stay a member.';

  @override
  String get membership_manage_info => 'You can change your card and cancel the membership on the page of Stripe.';

  @override
  String get membership_manage => 'Card and cancellation';

  @override
  String get membership_withdraw_section => 'Changed your mind?';

  @override
  String membership_withdraw_info(String date) {
    return 'You can withdraw from the purchase without giving a reason until the end of $date. The membership ends right away and you get the full price back.';
  }

  @override
  String get membership_withdraw => 'Withdraw from the purchase';

  @override
  String get membership_withdraw_title => 'Withdraw from the purchase?';

  @override
  String get membership_withdraw_body => 'Your membership ends now. The money goes back to the card you paid with, which can take a few days.';

  @override
  String get membership_withdraw_keep => 'Stay a member';

  @override
  String get membership_withdraw_confirm => 'Confirm withdrawal';

  @override
  String get membership_withdrawn => 'Your membership ended and the money is on its way back.';

  @override
  String get membership_processing => 'Your payment is still being processed. Please check again in a few minutes.';

  @override
  String get membership_unavailable => 'The membership is not available right now.';

  @override
  String get membership_load_error => 'The membership could not be loaded.';

  @override
  String get membership_error_member => 'You are already a member.';

  @override
  String get membership_error_too_late => 'The time for withdrawal is over. You can cancel the membership at any time.';

  @override
  String get cups_members_only => 'Members can organise cups. If you are invited to one, you play for free.';

  @override
  String get delete_account_effect_membership => 'Your membership ends right away, and the remaining time is not refunded.';

  @override
  String get load_error => 'Could not load this';

  @override
  String get load_error_hint => 'Check your internet connection and try again.';

  @override
  String get robot_load_error => 'Oops, the ball went out!';

  @override
  String get robot_quiet => 'Even the bench is asleep…';

  @override
  String get tickets_empty_hint => 'Pick a match and make your tip!';

  @override
  String ticket_tips_won(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tips have already come in.',
      one: '1 tip has already come in.',
    );
    return '$_temp0';
  }

  @override
  String ticket_tips_won_of(int count, int total) {
    return '$count of $total tips came in.';
  }

  @override
  String get friends_empty_title => 'No friends yet';

  @override
  String get challenges_empty_hint => 'Challenge a friend!';

  @override
  String get play_closed_empty_hint => 'Your first finished game will show up here.';

  @override
  String get chat_empty_hint => 'Send the first one!';

  @override
  String get surprise_names => 'Frannie|Neil|Lily';

  @override
  String get surprise_players => 'Pelé|Maradona|Cruyff\nMessi|Ronaldo|Neymar\nBest|Charlton|Law\nMoore|Hurst|Banks\nZizou|CR7|Fenomeno\nKaiser|Bomber|The Flea\nFerguson|Mourinho|Klopp\nClough|Shankly|Busby\nBeckham|Scholes|Keane\nHenry|Bergkamp|Vieira\nGerrard|Lampard|Rooney\nYashin|Buffon|Neuer\nPuskás|Kocsis|Czibor\nShearer|Lineker|Kane';

  @override
  String get surprise_sentences => 'That was|not|offside!\nOne|more|game!\nRef!|Need|glasses?\nWho saw|the|ball?\nShh!|Keeper|asleep\nThe duck|was|here\nPost!|Post|again!\nNearly|a|goal!\nJust|five|minutes!\nNot|a bug,|a dummy!\nHi mum,|I’m on|telly!\nWe|nearly|won!\nBest|seat|here\nSnacks|before|tactics\n4-4-2|or|4-3-3?\nLook|behind|you!\nIs it|half-time|yet?\nFootball|is|fun!\nWarm up|your|thumbs\nStill|in|this!\nMore|tea,|anyone?\nCheer|with|me!';

  @override
  String get surprise_days => '01-01=Happy|New|Year!\n02-14=I love|this|game\n04-01=This is|not|a joke\n05-25=Istanbul|2005|3 : 3\n05-26=Barcelona|1999|90+3\n06-21=Mexico City|1970|4 : 1\n06-22=The Hand|of God|1986\n07-08=Brazil|1 : 7|2014\n07-10=Rose Bowl|90,185|1999\n07-13=The first|World Cup|1930\n07-16=Maracanã|1950|1 : 2\n07-30=Wembley|1966|4 : 2\n11-30=The first|match ever|1872\n12-18=Lusail|2022|3 : 3\n12-25=Happy|holidays|to you!\n12-31=Same|place|next year!';

  @override
  String surprise_cheer(String first, String second, String third) {
    return 'Go $first,\n$second and $third!';
  }

  @override
  String get surprise_records => 'HIGH SCORES';

  @override
  String get surprise_quack => 'Quack!';

  @override
  String get surprise_robot_poked => 'Hey!\nThat tickles!\nWill you stop it?\nOkay, I’ll tell you a secret…';

  @override
  String surprise_robot_secret(String first, String second, String third) {
    return '$first, $second and $third taught me football.';
  }

  @override
  String get surprise_robot_again => 'What did you expect? There can’t always be a surprise!\nNo secrets today. Just a robot.\nI’m out of secrets. I’ll collect some more.\nYou again? Fine, I’m glad to see you.';

  @override
  String get surprise_robot_kind => 'My developer is glad you’re here. So am I.\nA human dreamt me up, and thinks I turned out well.\nEvery button here was made with love.\nThank you for playing! All of this is made for you.\nLike something? Tell my developer, it will be a happy day!';

  @override
  String get og_name => 'OG Duck';

  @override
  String get og_badge_hint => 'Here from the start.';

  @override
  String get og_not_sold => 'Not for sale. First players only.';

  @override
  String get og_surprise => 'Surprise';

  @override
  String get og_someone => 'Someone’s in there!';

  @override
  String get og_card_hint => 'See who is in the ice!';

  @override
  String get og_ice_0 => 'Tap the ice to set them free!';

  @override
  String get og_ice_1 => 'It’s cracking! Two more!';

  @override
  String get og_ice_2 => 'Almost out!';

  @override
  String get og_won_title => 'You’re an OG Duck!';

  @override
  String get og_won_text => 'You’ve been here from the start. This shirt and badge are yours forever, and no one can ever buy them.';

  @override
  String get og_wear => 'Put the shirt on';

  @override
  String get og_later => 'Save it for later';

  @override
  String get room_title => 'Changing room';

  @override
  String get room_open => 'Change your avatar and shirt in the changing room';

  @override
  String get room_load_error => 'The changing room could not be loaded.';

  @override
  String get room_shelves => 'Shelves';

  @override
  String get room_shirt => 'Shirt';

  @override
  String get room_hats => 'Your hats';

  @override
  String get room_hat_none => 'No hat';

  @override
  String get room_badge => 'Badge';

  @override
  String get room_mix => 'Mix it!';

  @override
  String get room_undo => 'Bring back the previous one';

  @override
  String get room_shirt_own => 'Your own shirt';

  @override
  String get room_shirt_none => 'No shirt';

  @override
  String get room_title_none => 'No title';

  @override
  String get room_gift => 'gift';

  @override
  String room_locked(int level) {
    return 'You get this at level $level.';
  }

  @override
  String get room_badge_first => 'This one goes on your avatar. Pick a badge!';

  @override
  String get room_badge_other => 'This one goes under your name. Pick a badge!';

  @override
  String get room_badge_on_avatar => 'on avatar';

  @override
  String get room_badge_under_name => 'under name';

  @override
  String room_badge_place(int number) {
    return 'Place of badge $number';
  }

  @override
  String get room_badges_empty => 'You have no badge yet. Once you earn one, you can pin it here.';

  @override
  String get shirt_delete => 'Delete the shirt';

  @override
  String get shirt_deleted => 'You deleted the shirt.';

  @override
  String get play_tip_games => 'Prediction games';

  @override
  String get play_tip_games_hint => 'They last until the matches end.';

  @override
  String get play_quick_games => 'Quick games';

  @override
  String get play_quick_games_hint => 'A few minutes, and you have the result.';

  @override
  String get penalty_title => 'Penalty duel';

  @override
  String get penalty_hint => 'Five shots, five dives. Can you fool the keeper?';

  @override
  String get penalty_tag_time => '1 minute';

  @override
  String get penalty_tag_players => '2 players';

  @override
  String get penalty_tag_bluff => 'Bluff';

  @override
  String get penalty_opponents => 'Who do you play against?';

  @override
  String get penalty_machine => 'Machine';

  @override
  String get penalty_machine_ready => 'Always has time';

  @override
  String get penalty_machine_used => 'No more duels against the machine today';

  @override
  String get penalty_play => 'Play';

  @override
  String get penalty_is_here => 'Here now';

  @override
  String get penalty_is_away => 'Not here now';

  @override
  String get penalty_live => 'Live';

  @override
  String get penalty_send => 'Send';

  @override
  String get penalty_away_hint => 'If your friend is not here, you take your shots in advance and they answer later.';

  @override
  String get penalty_no_friends => 'You can play against friends too. Add someone!';

  @override
  String get penalty_add_friend => 'Find a friend';

  @override
  String get penalty_load_error => 'The duel could not be loaded.';

  @override
  String get penalty_not_found => 'This duel is not available any more.';

  @override
  String penalty_error_limit(int limit) {
    return 'You can play at most $limit duels against the machine a day.';
  }

  @override
  String get penalty_error_open => 'You two already have an open duel. Finish that one first!';

  @override
  String get penalty_error_declined => 'You cannot invite this friend again today. Try tomorrow!';

  @override
  String penalty_error_away(String name) {
    return '$name is not available live now. Send them your shots!';
  }

  @override
  String penalty_direction(String direction) {
    String _temp0 = intl.Intl.selectLogic(
      direction,
      {
        'left': 'Left',
        'right': 'Right',
        'other': 'Middle',
      },
    );
    return '$_temp0';
  }

  @override
  String penalty_shoot_to(String direction) {
    String _temp0 = intl.Intl.selectLogic(
      direction,
      {
        'left': 'Shoot left',
        'right': 'Shoot right',
        'other': 'Shoot to the middle',
      },
    );
    return '$_temp0';
  }

  @override
  String penalty_dive_to(String direction) {
    String _temp0 = intl.Intl.selectLogic(
      direction,
      {
        'left': 'Dive left',
        'right': 'Dive right',
        'other': 'Stay in the middle',
      },
    );
    return '$_temp0';
  }

  @override
  String get penalty_you_shoot => 'You shoot!';

  @override
  String get penalty_you_dive => 'You are the keeper!';

  @override
  String get penalty_sudden => 'Every kick counts now';

  @override
  String penalty_they_shoot(String name) {
    return '$name shoots';
  }

  @override
  String get penalty_hint_title => 'Give the keeper a hint!';

  @override
  String get penalty_hint_text => 'Will you tell the truth or trick them? You do not have to say anything.';

  @override
  String penalty_hint_say(String direction) {
    String _temp0 = intl.Intl.selectLogic(
      direction,
      {
        'left': 'Left',
        'right': 'Right',
        'other': 'Middle',
      },
    );
    return '“$_temp0!”';
  }

  @override
  String get penalty_shoot_title => 'Where do you shoot?';

  @override
  String get penalty_sent_text => 'You both take all five shots, so it can end in a draw.';

  @override
  String get penalty_dive_title => 'Which way do you dive?';

  @override
  String penalty_hinted(String direction, String name) {
    String _temp0 = intl.Intl.selectLogic(
      direction,
      {
        'left': 'left',
        'right': 'right',
        'other': 'to the middle',
      },
    );
    return '$name says it goes $_temp0. Do you believe it?';
  }

  @override
  String penalty_hinted_machine(String direction) {
    String _temp0 = intl.Intl.selectLogic(
      direction,
      {
        'left': 'left',
        'right': 'right',
        'other': 'to the middle',
      },
    );
    return 'The machine says it goes $_temp0. Do you believe it?';
  }

  @override
  String penalty_not_hinted(String name) {
    return '$name does not tell where it goes.';
  }

  @override
  String get penalty_not_hinted_machine => 'The machine does not tell where it goes.';

  @override
  String penalty_say_shoot(String direction) {
    String _temp0 = intl.Intl.selectLogic(
      direction,
      {
        'left': 'left',
        'right': 'right',
        'other': 'to the middle',
      },
    );
    return 'I shoot $_temp0!';
  }

  @override
  String get penalty_say_nothing => 'Hm, where should I shoot?';

  @override
  String get penalty_say_choosing => 'Still choosing…';

  @override
  String get penalty_say_1 => 'Come on, then!';

  @override
  String get penalty_say_2 => 'I know where you will shoot.';

  @override
  String get penalty_say_3 => 'This one is mine!';

  @override
  String get penalty_say_4 => 'I will save it, you will see.';

  @override
  String get penalty_say_5 => 'Nervous?';

  @override
  String get penalty_robot_1 => 'I can see it in your eyes!';

  @override
  String get penalty_robot_2 => 'You will never score here!';

  @override
  String get penalty_robot_3 => 'I have calculated everything.';

  @override
  String get penalty_robot_4 => 'Beep-boop, bring it on!';

  @override
  String get penalty_robot_5 => 'This is too hard for you.';

  @override
  String get penalty_goal => 'Goal!';

  @override
  String get penalty_saved => 'Saved!';

  @override
  String get penalty_you_saved => 'You saved it!';

  @override
  String get penalty_conceded => 'It went in!';

  @override
  String get penalty_you => 'You';

  @override
  String penalty_score(int mine, int theirs) {
    return '$mine–$theirs';
  }

  @override
  String penalty_score_label(int mine, int theirs) {
    return 'Score: $mine–$theirs';
  }

  @override
  String get penalty_waiting_title => 'We told them';

  @override
  String penalty_waiting_text(String name) {
    return 'The duel starts as soon as $name accepts. Stay here!';
  }

  @override
  String get penalty_cancel => 'Stop waiting';

  @override
  String penalty_declined(String name) {
    return '$name cannot play now';
  }

  @override
  String penalty_no_answer(String name) {
    return '$name did not answer';
  }

  @override
  String get penalty_send_instead => 'Send them your shots in advance, and they answer when they have time.';

  @override
  String get penalty_send_action => 'Take my shots';

  @override
  String get penalty_interrupted => 'The duel was interrupted';

  @override
  String get penalty_interrupted_text => 'You both left, so there is no result.';

  @override
  String penalty_invited(String name) {
    return '$name invited you to a duel!';
  }

  @override
  String penalty_invited_live(String name) {
    return '$name is here now, waiting for you.';
  }

  @override
  String get penalty_accept => 'Let’s go!';

  @override
  String get penalty_decline => 'Not now';

  @override
  String penalty_status_waiting(String time) {
    return 'Penalties, $time';
  }

  @override
  String penalty_status_sent(String name) {
    return 'Penalties. It is $name’s turn';
  }

  @override
  String get penalty_status_open => 'Penalties. You can go on!';

  @override
  String get penalty_shoot => 'Shoot!';

  @override
  String penalty_pre_title(String name) {
    return 'Against $name';
  }

  @override
  String get penalty_pre_shots => 'Take your 5 shots!';

  @override
  String get penalty_pre_dives => 'Now dive 5 times!';

  @override
  String penalty_pre_shots_count(int count) {
    return 'Shots: $count / 5';
  }

  @override
  String penalty_pre_dives_count(int count) {
    return 'Dives: $count / 5';
  }

  @override
  String penalty_pre_shots_hint(String name) {
    return '$name only sees where you shot after choosing too.';
  }

  @override
  String penalty_pre_dives_hint(String name) {
    return '$name only sees which way you dived after choosing too.';
  }

  @override
  String get penalty_pre_next => 'On to the dives';

  @override
  String get penalty_pre_redo => 'These five again';

  @override
  String get penalty_sent_title => 'Sent!';

  @override
  String penalty_sent_wait(String name, int hours) {
    return '$name has $hours hours to answer. We will tell you the result, and you can watch it too.';
  }

  @override
  String penalty_sent_open(String name) {
    return '$name has not answered yet. We will tell you the result.';
  }

  @override
  String get penalty_meanwhile => 'Play the machine until then';

  @override
  String get penalty_back => 'Back to the games';

  @override
  String get penalty_replay => 'Watch it';

  @override
  String get penalty_replay_text => 'This is how your duel went. Just watch.';

  @override
  String get penalty_skip => 'Show the result';

  @override
  String get penalty_robot_won => '“That must have been a bug.”';

  @override
  String get penalty_robot_lost => '“Beep-boop. Next time, mix up your shots!”';

  @override
  String get penalty_xp_won => 'First win of the day';

  @override
  String get penalty_xp_next => 'For your first win today';

  @override
  String get penalty_rematch => 'Rematch';

  @override
  String get penalty_other_opponent => 'Another opponent';

  @override
  String event_penalty_body(String code) {
    String _temp0 = intl.Intl.selectLogic(
      code,
      {
        'invited': 'A friend invited you to a penalty duel.',
        'invited_live': 'A friend is waiting for you to start a penalty duel!',
        'won': 'You won the duel!',
        'lost': 'You lost the duel.',
        'draw': 'The duel ended in a draw.',
        'expired': 'Your duel was not answered in time.',
        'other': 'Penalty duel',
      },
    );
    return '$_temp0';
  }

  @override
  String shop_week_penalties(int count, int max) {
    return 'Quick games: $count/$max';
  }

  @override
  String get more_less_title => 'More or less?';

  @override
  String get more_less_hint => 'Who has more goals? Ten questions, two halves.';

  @override
  String get more_less_tag_time => '2 minutes';

  @override
  String get more_less_tag_players => '2–8 players';

  @override
  String get more_less_tag_skill => 'Knowledge';

  @override
  String get more_less_machine_ready => 'Always has time';

  @override
  String get more_less_machine_used => 'No games left against the machine today';

  @override
  String get more_less_friends => 'Against friends';

  @override
  String more_less_friends_hint(int hours) {
    return 'You can choose more, seven at most. Those who are not here have $hours hours to play.';
  }

  @override
  String get more_less_here => 'Here now';

  @override
  String get more_less_away => 'Not here';

  @override
  String get more_less_league => 'About which league?';

  @override
  String get more_less_any_league => 'Any';

  @override
  String get more_less_choose_friend => 'Choose at least one friend!';

  @override
  String more_less_play_friends(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Play with $count friends',
      one: 'Play with a friend',
    );
    return '$_temp0';
  }

  @override
  String get more_less_no_data => 'There are not enough numbers for questions yet. Come back later!';

  @override
  String get more_less_load_error => 'The game could not be loaded.';

  @override
  String get more_less_not_found => 'This game is not available any more.';

  @override
  String more_less_error_limit(int limit) {
    return 'You can start at most $limit games a day against the machine.';
  }

  @override
  String more_less_error_open(String name) {
    return '$name has not answered your last invitation yet.';
  }

  @override
  String more_less_error_declined(String name) {
    return '$name has no time today. Try again tomorrow!';
  }

  @override
  String more_less_half(int half) {
    String _temp0 = intl.Intl.pluralLogic(
      half,
      locale: localeName,
      other: 'Extra time',
      two: '2nd half',
      one: '1st half',
    );
    return '$_temp0';
  }

  @override
  String more_less_topic(String topic) {
    String _temp0 = intl.Intl.selectLogic(
      topic,
      {
        'goals_for': 'Goals scored',
        'goals_against': 'Goals conceded',
        'won': 'Wins',
        'drawn': 'Draws',
        'lost': 'Defeats',
        'points': 'Points',
        'home_goals': 'Goals at home',
        'away_goals': 'Goals away',
        'home_won': 'Home wins',
        'away_won': 'Away wins',
        'last5_goals': 'Goals in the last five matches',
        'other': 'Top scorers',
      },
    );
    return '$_temp0';
  }

  @override
  String more_less_season(String isPrevious) {
    String _temp0 = intl.Intl.selectLogic(
      isPrevious,
      {
        'true': 'Last season',
        'other': 'This season',
      },
    );
    return '$_temp0';
  }

  @override
  String more_less_ask(String topic, String season, String name) {
    String _temp0 = intl.Intl.selectLogic(
      topic,
      {
        'goals_for': '$season, did $name score more goals or fewer?',
        'goals_against': '$season, did $name concede more goals or fewer?',
        'won': '$season, did $name win more often or less often?',
        'drawn': '$season, did $name draw more often or less often?',
        'lost': '$season, did $name lose more often or less often?',
        'points': '$season, did $name get more points or fewer?',
        'home_goals': '$season, did $name score more goals at home or fewer?',
        'away_goals': '$season, did $name score more goals away or fewer?',
        'home_won': '$season, did $name win more often or less often at home?',
        'away_won': '$season, did $name win more often or less often away?',
        'last5_goals': 'In their last five matches, did $name score more goals or fewer?',
        'other': '$season, did $name score more goals or fewer?',
      },
    );
    return '$_temp0';
  }

  @override
  String more_less_only_league(String league) {
    return '$league, league matches only';
  }

  @override
  String get more_less_more => 'More';

  @override
  String get more_less_less => 'Fewer';

  @override
  String get more_less_captain => 'Captain\'s armband';

  @override
  String get more_less_captain_short => 'Captain’s armband: double goal';

  @override
  String get more_less_captain_hint => 'This answer is worth two goals.';

  @override
  String get more_less_captain_used => 'Used in this half.';

  @override
  String get more_less_keys => 'On a keyboard you can answer with the up and down arrows too.';

  @override
  String get more_less_reveal => 'Let\'s see!';

  @override
  String get more_less_wait_others => 'The others are still thinking…';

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
  String get more_less_right => 'You got it!';

  @override
  String get more_less_right_captain => 'Double goal!';

  @override
  String get more_less_wrong => 'Not this time!';

  @override
  String get more_less_too_late => 'Time is up!';

  @override
  String get more_less_robot_right_1 => 'I knew that too!';

  @override
  String get more_less_robot_right_2 => 'Beep-boop, got it.';

  @override
  String get more_less_robot_right_3 => 'I calculated everything.';

  @override
  String get more_less_robot_wrong_1 => 'Bad data. Surely.';

  @override
  String get more_less_robot_wrong_2 => 'Nobody taught me this.';

  @override
  String get more_less_robot_wrong_3 => 'Recalculating…';

  @override
  String more_less_said(String choice, String name, String isRight) {
    String _temp0 = intl.Intl.selectLogic(
      choice,
      {
        'more': '$name said more',
        'less': '$name said fewer',
        'other': '$name did not answer',
      },
    );
    String _temp1 = intl.Intl.selectLogic(
      isRight,
      {
        'true': ', and got it.',
        'other': '.',
      },
    );
    return '$_temp0$_temp1';
  }

  @override
  String more_less_later(String name) {
    return '$name will get the same question later.';
  }

  @override
  String get more_less_later_all => 'The others will get the same question later.';

  @override
  String get more_less_all_right => 'Everybody else got it too.';

  @override
  String get more_less_only_you => 'Only you got it!';

  @override
  String get more_less_nobody => 'Nobody got it!';

  @override
  String more_less_some_right(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count other players got it.',
      one: 'One other player got it.',
    );
    return '$_temp0';
  }

  @override
  String get more_less_you => 'You';

  @override
  String get more_less_later_short => 'plays later';

  @override
  String get more_less_somebody => 'A player';

  @override
  String more_less_score_label(int mine, int theirs) {
    return 'Score: $mine–$theirs';
  }

  @override
  String more_less_goals(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count goals',
      one: '1 goal',
    );
    return '$_temp0';
  }

  @override
  String get more_less_leading => 'You are in the lead!';

  @override
  String get more_less_level => 'Neck and neck!';

  @override
  String get more_less_behind => 'You can still turn it around!';

  @override
  String more_less_have_goals(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You have $count goals',
      one: 'You have 1 goal',
    );
    return '$_temp0';
  }

  @override
  String get more_less_next_half => 'In the second half';

  @override
  String get more_less_next_extra => 'A draw! Extra time comes next';

  @override
  String get more_less_go_second => 'Start the second half';

  @override
  String get more_less_go_extra => 'Start extra time';

  @override
  String get more_less_starts_soon => 'It starts in a moment…';

  @override
  String get more_less_ready => 'Ready?';

  @override
  String more_less_ready_text(int seconds) {
    return 'You have $seconds seconds for each question. The clock starts when you tap the button.';
  }

  @override
  String get more_less_start => 'Let\'s start!';

  @override
  String get more_less_continue => 'Continue';

  @override
  String get more_less_lobby_title => 'We told your friends';

  @override
  String get more_less_lobby_text => 'Those who are here play together with you. The others play later.';

  @override
  String get more_less_lobby_wait => 'We wait until everybody answers or the organiser starts the game.';

  @override
  String get more_less_lobby_ready => 'Ready';

  @override
  String get more_less_lobby_waiting => 'Waiting…';

  @override
  String get more_less_lobby_later => 'Plays later';

  @override
  String get more_less_lobby_declined => 'Not now';

  @override
  String get more_less_cancel => 'Never mind';

  @override
  String more_less_invited(String name) {
    return '$name invites you to play!';
  }

  @override
  String more_less_invited_live(String name) {
    return '$name is here and waiting for you. Ten questions, two halves.';
  }

  @override
  String get more_less_invited_text => 'Ten questions, two halves. Everybody gets the same questions.';

  @override
  String get more_less_accept => 'I\'m in!';

  @override
  String get more_less_decline => 'Not now';

  @override
  String get more_less_cancelled => 'This game was called off';

  @override
  String get more_less_cancelled_text => 'Nobody could join, or the organiser called it off.';

  @override
  String get more_less_missed => 'You missed this one';

  @override
  String get more_less_missed_text => 'The time was up, or you said no. You can be there next time!';

  @override
  String more_less_sent_title(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You scored $count goals!',
      one: 'You scored 1 goal!',
    );
    return '$_temp0';
  }

  @override
  String more_less_sent_text(String time) {
    return 'The others still have to play. There will be a result in $time at the latest, and we will tell you.';
  }

  @override
  String get more_less_sent_soon => 'The others still have to play. We will tell you the result.';

  @override
  String more_less_sent_hours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours hours',
      one: '1 hour',
    );
    return '$_temp0';
  }

  @override
  String get more_less_meanwhile => 'Play the machine meanwhile';

  @override
  String get more_less_back => 'Back to the games';

  @override
  String get more_less_won_group => 'You won!';

  @override
  String get more_less_won_shared => 'You share the first place!';

  @override
  String more_less_place(int place, String name) {
    return 'You finished in place $place, $name won';
  }

  @override
  String get more_less_robot_won => '“Beep-boop. The table must be broken.”';

  @override
  String get more_less_robot_lost => '“Maybe next time. Or not.”';

  @override
  String get more_less_rematch => 'Rematch';

  @override
  String get more_less_again => 'Again with the same players';

  @override
  String get more_less_other_opponent => 'Another opponent';

  @override
  String more_less_status_waiting(String time) {
    return 'More or less? $time';
  }

  @override
  String get more_less_status_open => 'More or less? You can continue!';

  @override
  String get more_less_status_sent => 'More or less? The others are next';

  @override
  String get more_less_status_lobby => 'More or less? It starts soon';

  @override
  String more_less_versus_group(int count) {
    return 'You and $count friends';
  }

  @override
  String get more_less_play => 'Play!';

  @override
  String event_more_less_body(String code) {
    String _temp0 = intl.Intl.selectLogic(
      code,
      {
        'invited': 'A friend invites you to play: More or less?',
        'invited_live': 'A friend is waiting for you: More or less?',
        'won': 'You won the game!',
        'lost': 'Your game is over. You did not win this time.',
        'draw': 'Your game ended in a draw.',
        'expired': 'Nobody had time for your game.',
        'other': 'More or less?',
      },
    );
    return '$_temp0';
  }

  @override
  String get card_battle_title => 'Football cards';

  @override
  String get card_battle_hint => 'Five cards, three topics. Who plays them better?';

  @override
  String get card_battle_tag_time => '3 minutes';

  @override
  String get card_battle_tag_players => '2 players';

  @override
  String get card_battle_tag_skill => 'Tactics';

  @override
  String get card_battle_league_title => 'Cards of which league?';

  @override
  String get card_battle_send => 'Challenge';

  @override
  String card_battle_away_hint(int hours) {
    return 'If your friend is not here, you take turns, with $hours hours for each step.';
  }

  @override
  String get card_battle_no_data => 'There is not enough data for the cards now. Come back later!';

  @override
  String get card_battle_error_open => 'You already have an open game. Finish that one first!';

  @override
  String card_battle_round(int round) {
    return 'Round $round';
  }

  @override
  String card_battle_topic(String topic) {
    String _temp0 = intl.Intl.selectLogic(
      topic,
      {
        'goals': 'Goals scored',
        'form': 'Form',
        'won': 'Wins',
        'other': 'Position',
      },
    );
    return '$_temp0';
  }

  @override
  String card_battle_topic_short(String topic) {
    String _temp0 = intl.Intl.selectLogic(
      topic,
      {
        'goals': 'Goals',
        'form': 'Form',
        'won': 'Wins',
        'other': 'Position',
      },
    );
    return '$_temp0';
  }

  @override
  String card_battle_place(int place) {
    return '#$place';
  }

  @override
  String card_battle_rule(String topic) {
    String _temp0 = intl.Intl.selectLogic(
      topic,
      {
        'goals': 'Who has scored more goals this season?',
        'form': 'Who got more points in the last 5 league matches?',
        'other': 'Who is higher in the table?',
      },
    );
    return '$_temp0';
  }

  @override
  String card_battle_rule_previous(String topic) {
    String _temp0 = intl.Intl.selectLogic(
      topic,
      {
        'goals': 'Who scored more goals last season?',
        'won': 'Who won more matches last season?',
        'other': 'Who finished higher last season?',
      },
    );
    return '$_temp0';
  }

  @override
  String card_battle_league(String league, String isPrevious) {
    String _temp0 = intl.Intl.selectLogic(
      isPrevious,
      {
        'true': 'last season',
        'other': 'this season',
      },
    );
    return '$league, $_temp0, league matches only';
  }

  @override
  String card_battle_deal_title(String topic) {
    return 'The topic of the last round: $topic';
  }

  @override
  String get card_battle_deal_text => 'Save a good card for it!';

  @override
  String get card_battle_last_topic => 'Topic of the last round:';

  @override
  String get card_battle_your_call => 'You choose the topic!';

  @override
  String get card_battle_pick_card => 'Tap the card you want to play!';

  @override
  String card_battle_what_for(String name) {
    return 'What should $name compete in?';
  }

  @override
  String get card_battle_used => 'used';

  @override
  String card_battle_their_call(String name) {
    return '$name is choosing a topic…';
  }

  @override
  String get card_battle_their_call_text => 'Then you play a card too.';

  @override
  String get card_battle_wait => 'Wait a moment!';

  @override
  String card_battle_has_laid(String name) {
    return '$name has chosen and played a card.';
  }

  @override
  String get card_battle_has_laid_machine => 'The machine has chosen and played a card.';

  @override
  String card_battle_their_card(String name) {
    return '$name is choosing a card…';
  }

  @override
  String get card_battle_their_card_machine => 'The machine is choosing a card…';

  @override
  String get card_battle_reveal => 'Let’s see the cards!';

  @override
  String get card_battle_one_left => 'You both have one card left!';

  @override
  String get card_battle_slot => 'Your card goes here';

  @override
  String get card_battle_you_next => 'Your turn!';

  @override
  String card_battle_they_next(String name) {
    return '$name’s turn';
  }

  @override
  String card_battle_worth(int points) {
    String _temp0 = intl.Intl.pluralLogic(
      points,
      locale: localeName,
      other: '$points points',
      one: '1 point',
    );
    return 'This round is worth $_temp0';
  }

  @override
  String card_battle_score(int first, int second) {
    return '$first–$second';
  }

  @override
  String card_battle_draw(String values, int points) {
    return '$values, a draw! The next round is worth $points points.';
  }

  @override
  String card_battle_draw_last(String values, String name) {
    return '$values, a draw. The table decides: $name is higher.';
  }

  @override
  String card_battle_places(String isPrevious, String first, int firstPlace, String second, int secondPlace) {
    String _temp0 = intl.Intl.selectLogic(
      isPrevious,
      {
        'true': '$first finished #$firstPlace, $second #$secondPlace',
        'other': '$first is #$firstPlace, $second is #$secondPlace',
      },
    );
    return '$_temp0';
  }

  @override
  String card_battle_better(String topic, String values, String name) {
    String _temp0 = intl.Intl.selectLogic(
      topic,
      {
        'goals': '$values: $name scored more goals',
        'won': '$values: $name won more often',
        'other': '$values: $name is in better form',
      },
    );
    return '$_temp0';
  }

  @override
  String get card_battle_yours => 'You win the round!';

  @override
  String get card_battle_robots => 'The machine wins it!';

  @override
  String card_battle_theirs(String name) {
    return '$name wins the round!';
  }

  @override
  String get card_battle_even => 'A draw!';

  @override
  String get card_battle_robot_won_1 => 'I calculated that.';

  @override
  String get card_battle_robot_won_2 => 'Beep boop, mine!';

  @override
  String get card_battle_robot_won_3 => 'Just as I planned.';

  @override
  String get card_battle_robot_lost_1 => 'I got a faulty card. Surely.';

  @override
  String get card_battle_robot_lost_2 => 'I want a reshuffle!';

  @override
  String get card_battle_robot_lost_3 => 'Nobody taught me that.';

  @override
  String get card_battle_robot_even => 'Even a machine did not see that coming.';

  @override
  String card_battle_card(String name, int goals, String formKind, int form, int place) {
    String _temp0 = intl.Intl.selectLogic(
      formKind,
      {
        'won': '$form wins',
        'other': 'form $form points',
      },
    );
    return '$name: $goals goals, $_temp0, position $place';
  }

  @override
  String get card_battle_card_back => 'A card face down';

  @override
  String card_battle_invited(String name) {
    return '$name challenged you!';
  }

  @override
  String card_battle_invited_live(String name) {
    return '$name is here and waits for you. Five cards, three topics, first to three points.';
  }

  @override
  String card_battle_invited_text(int hours) {
    return 'Five cards, three topics, first to three points. You take turns, with $hours hours for each step. Whoever does not step in time loses.';
  }

  @override
  String get card_battle_waiting_title => 'We told them';

  @override
  String card_battle_waiting_text(String name) {
    return 'The game starts as soon as $name accepts. Stay here!';
  }

  @override
  String get card_battle_begin => 'Start without them';

  @override
  String card_battle_sent_title(String name) {
    return '$name is next';
  }

  @override
  String card_battle_sent_text(String time) {
    return 'There is $time left for the step. We will tell you when it is your turn.';
  }

  @override
  String card_battle_sent_hours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours hours',
      one: '1 hour',
    );
    return '$_temp0';
  }

  @override
  String get card_battle_sent_soon => 'We will tell you when it is your turn.';

  @override
  String get card_battle_over => 'This game did not happen';

  @override
  String get card_battle_over_text => 'The time ran out, or somebody could not play.';

  @override
  String card_battle_last_card(String name) {
    return 'The card that decided it: $name';
  }

  @override
  String card_battle_timeout_won(String name) {
    return '$name did not step in time.';
  }

  @override
  String get card_battle_timeout_lost => 'Your time ran out before you made a step.';

  @override
  String card_battle_status_waiting(String time) {
    return 'Football cards, $time';
  }

  @override
  String get card_battle_status_open => 'Football cards. You can go on!';

  @override
  String get card_battle_status_sent => 'Football cards. Your friend is next';

  @override
  String get card_battle_play => 'Play a card!';

  @override
  String event_card_battle_body(String code) {
    String _temp0 = intl.Intl.selectLogic(
      code,
      {
        'invited': 'A friend challenged you to Football cards.',
        'invited_live': 'A friend is waiting for you to play Football cards!',
        'your_turn': 'Your friend has moved, it is your turn!',
        'won': 'You won the game of Football cards!',
        'lost': 'The game of Football cards is over. You did not win this time.',
        'declined': 'Your friend cannot play now.',
        'expired': 'Your challenge was not answered in time.',
        'other': 'Football cards',
      },
    );
    return '$_temp0';
  }

  @override
  String get football_quiz_title => 'Football Quiz';

  @override
  String get football_quiz_hint => 'Challenge your friends to five football questions!';

  @override
  String get football_quiz_invite => 'Challenge friends';

  @override
  String football_quiz_friends_hint(int hours) {
    return 'Pick up to seven friends. Everyone has $hours hours to answer the same five questions.';
  }

  @override
  String get football_quiz_games => 'Your quiz challenges';

  @override
  String get football_quiz_invited => 'Invitation';

  @override
  String football_quiz_invited_by(String name) {
    return '$name challenged you to a Football Quiz.';
  }

  @override
  String get football_quiz_accept => 'Let’s play!';

  @override
  String get football_quiz_declined => 'Declined';

  @override
  String get football_quiz_playing => 'Playing';

  @override
  String get football_quiz_waiting => 'You’re done. The others still have time to play.';

  @override
  String get football_quiz_player_done => 'Finished';

  @override
  String get football_quiz_player_missed => 'Ran out of time';

  @override
  String get football_quiz_expired => 'This challenge closed without a result for you.';

  @override
  String get football_quiz_won => 'You won the Football Quiz!';

  @override
  String get football_quiz_lost => 'Someone else got the most answers right this time.';

  @override
  String get football_quiz_draw => 'A tie for first place!';

  @override
  String football_quiz_deadline(String date, String time) {
    return 'Deadline: $date, $time';
  }

  @override
  String get football_quiz_already_open => 'Someone already has a pending quiz invitation from you.';

  @override
  String get football_quiz_invite_unavailable => 'Someone is unavailable for a challenge. Refresh your friend list and try again.';

  @override
  String football_quiz_correct_option(String option) {
    return 'Correct answer: $option';
  }

  @override
  String football_quiz_your_option(String option) {
    return 'Your answer: $option';
  }

  @override
  String football_quiz_machine_option(String option) {
    return 'Machine’s answer: $option';
  }

  @override
  String football_quiz_sudden_death(int score) {
    return 'Sudden death ($score–$score) · The next difference decides!';
  }

  @override
  String football_quiz_sudden_question(int round) {
    return 'Sudden death · Extra question $round';
  }

  @override
  String get football_quiz_next_question => 'Next';

  @override
  String get football_quiz_see_result => 'See result';

  @override
  String get football_quiz_right => 'Correct!';

  @override
  String get football_quiz_wrong => 'Not quite';

  @override
  String football_quiz_review_toggle(int count) {
    return 'Review questions ($count)';
  }

  @override
  String event_football_quiz_body(String code) {
    String _temp0 = intl.Intl.selectLogic(
      code,
      {
        'invited': 'You’ve been invited to a Football Quiz. Five questions. Are you in?',
        'won': 'You won the Football Quiz!',
        'lost': 'Your Football Quiz result is in.',
        'draw': 'The Football Quiz ended in a tie.',
        'expired': 'Your Football Quiz challenge has expired.',
        'other': 'There is news about your Football Quiz.',
      },
    );
    return '$_temp0';
  }

  @override
  String get football_quiz_empty => 'There aren’t enough questions for a round yet.';

  @override
  String football_quiz_progress(int position, int total) {
    return 'Question $position of $total';
  }

  @override
  String football_quiz_score(int score, int total) {
    return 'Correct answers: $score/$total';
  }

  @override
  String get football_quiz_import_hint => 'Paste 1–250 bilingual questions as a JSON array. Existing IDs are updated. Set active to false to remove a question from future rounds.';

  @override
  String get football_quiz_import_json => 'Question batch (JSON)';

  @override
  String get football_quiz_import_submit => 'Import questions';

  @override
  String football_quiz_import_done(int count) {
    return 'Questions saved: $count';
  }

  @override
  String get football_quiz_import_invalid => 'Enter a valid JSON array of 1–250 questions.';

  @override
  String football_quiz_import_row(int row) {
    return 'Question $row has invalid or duplicate data. The batch was not saved.';
  }

  @override
  String get football_quiz_import_failed => 'Couldn’t import the questions. Try again.';

  @override
  String get football_quiz_export_download => 'Download question bank (JSON)';

  @override
  String get football_quiz_export_failed => 'Couldn’t download the question bank. Try again.';

  @override
  String get play_all_quick_games => 'All games';

  @override
  String get play_quick_games_empty => 'There are no quick games available yet.';
}
