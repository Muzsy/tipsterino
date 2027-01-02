import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_hu.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('hu')
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Tipsterino'**
  String get appTitle;

  /// No description provided for @loginTitle.
  ///
  /// In en, this message translates to:
  /// **'Log in'**
  String get loginTitle;

  /// No description provided for @loginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Access your Tipsterino profile.'**
  String get loginSubtitle;

  /// No description provided for @registerTitle.
  ///
  /// In en, this message translates to:
  /// **'Register'**
  String get registerTitle;

  /// No description provided for @registerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Create a new Tipsterino account.'**
  String get registerSubtitle;

  /// No description provided for @emailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email address'**
  String get emailLabel;

  /// No description provided for @passwordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get passwordLabel;

  /// No description provided for @passwordRepeatLabel.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get passwordRepeatLabel;

  /// No description provided for @enterPasswordError.
  ///
  /// In en, this message translates to:
  /// **'Please enter a password'**
  String get enterPasswordError;

  /// No description provided for @invalidEmailError.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid email'**
  String get invalidEmailError;

  /// No description provided for @passwordMismatchError.
  ///
  /// In en, this message translates to:
  /// **'Passwords must match'**
  String get passwordMismatchError;

  /// No description provided for @logInButton.
  ///
  /// In en, this message translates to:
  /// **'Log in'**
  String get logInButton;

  /// No description provided for @registerButton.
  ///
  /// In en, this message translates to:
  /// **'Register'**
  String get registerButton;

  /// No description provided for @dontHaveAccountPrompt.
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an account? Register'**
  String get dontHaveAccountPrompt;

  /// No description provided for @alreadyHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account? Log in'**
  String get alreadyHaveAccount;

  /// No description provided for @offlineNotice.
  ///
  /// In en, this message translates to:
  /// **'Supabase not configured'**
  String get offlineNotice;

  /// No description provided for @offlineDescription.
  ///
  /// In en, this message translates to:
  /// **'Define SUPABASE_URL and SUPABASE_ANON_KEY via --dart-define to enable authentication.'**
  String get offlineDescription;

  /// No description provided for @service_unavailable.
  ///
  /// In en, this message translates to:
  /// **'The service is not available right now. Please try again later.'**
  String get service_unavailable;

  /// No description provided for @authGenericError.
  ///
  /// In en, this message translates to:
  /// **'Authentication failed'**
  String get authGenericError;

  /// No description provided for @auth_error_invalid_credentials.
  ///
  /// In en, this message translates to:
  /// **'Wrong email address or password.'**
  String get auth_error_invalid_credentials;

  /// No description provided for @auth_error_email_not_confirmed.
  ///
  /// In en, this message translates to:
  /// **'Confirm your email address first, using the message we sent you.'**
  String get auth_error_email_not_confirmed;

  /// No description provided for @auth_error_try_later.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Try again later.'**
  String get auth_error_try_later;

  /// No description provided for @auth_error_connection.
  ///
  /// In en, this message translates to:
  /// **'Could not connect. Check your internet connection and try again.'**
  String get auth_error_connection;

  /// No description provided for @auth_password_show.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get auth_password_show;

  /// No description provided for @auth_password_hide.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get auth_password_hide;

  /// No description provided for @auth_forgot_password_link.
  ///
  /// In en, this message translates to:
  /// **'Forgot password'**
  String get auth_forgot_password_link;

  /// No description provided for @auth_forgot_password_title.
  ///
  /// In en, this message translates to:
  /// **'Request a new password'**
  String get auth_forgot_password_title;

  /// No description provided for @auth_forgot_password_body.
  ///
  /// In en, this message translates to:
  /// **'Enter your email address and we will send you a link to set a new password.'**
  String get auth_forgot_password_body;

  /// No description provided for @auth_forgot_password_send.
  ///
  /// In en, this message translates to:
  /// **'Send link'**
  String get auth_forgot_password_send;

  /// No description provided for @auth_forgot_password_send_again.
  ///
  /// In en, this message translates to:
  /// **'Send again in {seconds} s'**
  String auth_forgot_password_send_again(int seconds);

  /// No description provided for @auth_forgot_password_sent.
  ///
  /// In en, this message translates to:
  /// **'If there is an account with this address, we have sent the link.'**
  String get auth_forgot_password_sent;

  /// No description provided for @auth_forgot_password_sent_app.
  ///
  /// In en, this message translates to:
  /// **'If there is an account with this address, we have sent the link. Open it here, on this device, it does not work elsewhere.'**
  String get auth_forgot_password_sent_app;

  /// No description provided for @auth_reset_password_title.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get auth_reset_password_title;

  /// No description provided for @auth_reset_password_body.
  ///
  /// In en, this message translates to:
  /// **'Choose a new password for your account.'**
  String get auth_reset_password_body;

  /// No description provided for @auth_reset_password_new_label.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get auth_reset_password_new_label;

  /// No description provided for @auth_reset_password_save.
  ///
  /// In en, this message translates to:
  /// **'Save password'**
  String get auth_reset_password_save;

  /// No description provided for @auth_reset_password_saved.
  ///
  /// In en, this message translates to:
  /// **'Your new password is set and you are signed in.'**
  String get auth_reset_password_saved;

  /// No description provided for @auth_reset_password_same.
  ///
  /// In en, this message translates to:
  /// **'The new password must differ from the old one.'**
  String get auth_reset_password_same;

  /// No description provided for @auth_reset_password_weak.
  ///
  /// In en, this message translates to:
  /// **'This password is too weak. Choose another one.'**
  String get auth_reset_password_weak;

  /// No description provided for @auth_reset_password_link_expired.
  ///
  /// In en, this message translates to:
  /// **'The link has expired or was already used. It may also have been requested in the app on another device.'**
  String get auth_reset_password_link_expired;

  /// No description provided for @auth_reset_password_request_new.
  ///
  /// In en, this message translates to:
  /// **'Request a new link'**
  String get auth_reset_password_request_new;

  /// No description provided for @common_retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get common_retry;

  /// No description provided for @common_cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get common_cancel;

  /// No description provided for @registerSuccess.
  ///
  /// In en, this message translates to:
  /// **'Account created! Check your inbox for confirmation.'**
  String get registerSuccess;

  /// No description provided for @homeTab.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get homeTab;

  /// No description provided for @settingsTab.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTab;

  /// No description provided for @settings_language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settings_language;

  /// No description provided for @settings_language_system.
  ///
  /// In en, this message translates to:
  /// **'Device language'**
  String get settings_language_system;

  /// No description provided for @settings_theme.
  ///
  /// In en, this message translates to:
  /// **'Light or dark mode'**
  String get settings_theme;

  /// No description provided for @settings_theme_system.
  ///
  /// In en, this message translates to:
  /// **'Device setting'**
  String get settings_theme_system;

  /// No description provided for @settings_theme_light.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settings_theme_light;

  /// No description provided for @settings_theme_dark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get settings_theme_dark;

  /// No description provided for @settings_private_profile.
  ///
  /// In en, this message translates to:
  /// **'Private profile'**
  String get settings_private_profile;

  /// No description provided for @settings_private_profile_info.
  ///
  /// In en, this message translates to:
  /// **'Only your friends see your statistics.'**
  String get settings_private_profile_info;

  /// No description provided for @settings_save_error.
  ///
  /// In en, this message translates to:
  /// **'Saving failed. Please try again.'**
  String get settings_save_error;

  /// No description provided for @settings_terms.
  ///
  /// In en, this message translates to:
  /// **'Terms of service'**
  String get settings_terms;

  /// No description provided for @settings_privacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get settings_privacy;

  /// No description provided for @settings_contact.
  ///
  /// In en, this message translates to:
  /// **'Contact'**
  String get settings_contact;

  /// No description provided for @logoutLabel.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get logoutLabel;

  /// No description provided for @delete_account_title.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get delete_account_title;

  /// No description provided for @delete_account_intro.
  ///
  /// In en, this message translates to:
  /// **'Deletion is final and cannot be undone. This will happen:'**
  String get delete_account_intro;

  /// No description provided for @delete_account_effect_data.
  ///
  /// In en, this message translates to:
  /// **'Your profile, balance, friends and messages are deleted.'**
  String get delete_account_effect_data;

  /// No description provided for @delete_account_effect_tickets.
  ///
  /// In en, this message translates to:
  /// **'Your open tickets are cancelled and the stakes are not refunded.'**
  String get delete_account_effect_tickets;

  /// No description provided for @delete_account_effect_nickname.
  ///
  /// In en, this message translates to:
  /// **'Your nickname becomes free, someone else can register with it.'**
  String get delete_account_effect_nickname;

  /// No description provided for @delete_account_password.
  ///
  /// In en, this message translates to:
  /// **'Enter your password to delete the account'**
  String get delete_account_password;

  /// No description provided for @delete_account_confirm_title.
  ///
  /// In en, this message translates to:
  /// **'Delete your account?'**
  String get delete_account_confirm_title;

  /// No description provided for @delete_account_confirm_body.
  ///
  /// In en, this message translates to:
  /// **'We cannot restore it afterwards.'**
  String get delete_account_confirm_body;

  /// No description provided for @delete_account_confirm.
  ///
  /// In en, this message translates to:
  /// **'Delete for good'**
  String get delete_account_confirm;

  /// No description provided for @delete_account_wrong_password.
  ///
  /// In en, this message translates to:
  /// **'Wrong password, the account was not deleted.'**
  String get delete_account_wrong_password;

  /// No description provided for @delete_account_failed.
  ///
  /// In en, this message translates to:
  /// **'Deletion failed. Check your connection and try again.'**
  String get delete_account_failed;

  /// No description provided for @delete_account_done.
  ///
  /// In en, this message translates to:
  /// **'Your account has been deleted.'**
  String get delete_account_done;

  /// No description provided for @common_next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get common_next;

  /// No description provided for @common_back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get common_back;

  /// No description provided for @common_coming_next.
  ///
  /// In en, this message translates to:
  /// **'Coming next'**
  String get common_coming_next;

  /// No description provided for @auth_signup_step_account.
  ///
  /// In en, this message translates to:
  /// **'Step 1 – Account'**
  String get auth_signup_step_account;

  /// No description provided for @auth_signup_step_profile.
  ///
  /// In en, this message translates to:
  /// **'Step 2 – Profile'**
  String get auth_signup_step_profile;

  /// No description provided for @auth_signup_step_consent.
  ///
  /// In en, this message translates to:
  /// **'Step 3 – Consent'**
  String get auth_signup_step_consent;

  /// No description provided for @auth_password_rule_min_length.
  ///
  /// In en, this message translates to:
  /// **'At least 8 characters'**
  String get auth_password_rule_min_length;

  /// No description provided for @auth_password_rule_uppercase.
  ///
  /// In en, this message translates to:
  /// **'Contains an uppercase letter'**
  String get auth_password_rule_uppercase;

  /// No description provided for @auth_password_rule_lowercase.
  ///
  /// In en, this message translates to:
  /// **'Contains a lowercase letter'**
  String get auth_password_rule_lowercase;

  /// No description provided for @auth_password_rule_special.
  ///
  /// In en, this message translates to:
  /// **'Contains a special character'**
  String get auth_password_rule_special;

  /// No description provided for @common_done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get common_done;

  /// No description provided for @auth_nickname_label.
  ///
  /// In en, this message translates to:
  /// **'Nickname'**
  String get auth_nickname_label;

  /// No description provided for @auth_nickname_help.
  ///
  /// In en, this message translates to:
  /// **'3-20 characters, lowercase letters, numbers, dot, or underscore.'**
  String get auth_nickname_help;

  /// No description provided for @auth_nickname_too_short.
  ///
  /// In en, this message translates to:
  /// **'Enter at least 3 characters.'**
  String get auth_nickname_too_short;

  /// No description provided for @auth_nickname_checking.
  ///
  /// In en, this message translates to:
  /// **'Checking availability...'**
  String get auth_nickname_checking;

  /// No description provided for @auth_nickname_available.
  ///
  /// In en, this message translates to:
  /// **'Nickname available'**
  String get auth_nickname_available;

  /// No description provided for @auth_nickname_unavailable.
  ///
  /// In en, this message translates to:
  /// **'Nickname already taken'**
  String get auth_nickname_unavailable;

  /// No description provided for @auth_nickname_error.
  ///
  /// In en, this message translates to:
  /// **'Unable to verify nickname'**
  String get auth_nickname_error;

  /// No description provided for @auth_avatar_label.
  ///
  /// In en, this message translates to:
  /// **'Avatar'**
  String get auth_avatar_label;

  /// No description provided for @auth_consent_title.
  ///
  /// In en, this message translates to:
  /// **'Consent'**
  String get auth_consent_title;

  /// No description provided for @auth_consent_terms_label.
  ///
  /// In en, this message translates to:
  /// **'I agree to the Terms of Service'**
  String get auth_consent_terms_label;

  /// No description provided for @auth_consent_privacy_label.
  ///
  /// In en, this message translates to:
  /// **'I agree to the Data Processing Policy'**
  String get auth_consent_privacy_label;

  /// No description provided for @auth_consent_adult_label.
  ///
  /// In en, this message translates to:
  /// **'I am at least 18 years old'**
  String get auth_consent_adult_label;

  /// No description provided for @auth_consent_open.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get auth_consent_open;

  /// No description provided for @auth_signup_submit.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get auth_signup_submit;

  /// No description provided for @auth_signup_submit_loading.
  ///
  /// In en, this message translates to:
  /// **'Creating account...'**
  String get auth_signup_submit_loading;

  /// No description provided for @auth_signup_submit_error.
  ///
  /// In en, this message translates to:
  /// **'Unable to create account'**
  String get auth_signup_submit_error;

  /// No description provided for @auth_verify_pending_title.
  ///
  /// In en, this message translates to:
  /// **'Verify your email'**
  String get auth_verify_pending_title;

  /// No description provided for @auth_verify_pending_body.
  ///
  /// In en, this message translates to:
  /// **'We sent a verification link to {email}. Please confirm to continue.'**
  String auth_verify_pending_body(Object email);

  /// No description provided for @auth_verify_pending_back_to_login.
  ///
  /// In en, this message translates to:
  /// **'Back to login'**
  String get auth_verify_pending_back_to_login;

  /// No description provided for @auth_verify_pending_resend.
  ///
  /// In en, this message translates to:
  /// **'Resend verification'**
  String get auth_verify_pending_resend;

  /// No description provided for @auth_verify_pending_resend_sent.
  ///
  /// In en, this message translates to:
  /// **'If this address is still waiting for confirmation, the email is on its way.'**
  String get auth_verify_pending_resend_sent;

  /// No description provided for @auth_verify_pending_resend_cooldown.
  ///
  /// In en, this message translates to:
  /// **'Resend available in {seconds}s'**
  String auth_verify_pending_resend_cooldown(Object seconds);

  /// No description provided for @auth_verify_request_title.
  ///
  /// In en, this message translates to:
  /// **'New confirmation email'**
  String get auth_verify_request_title;

  /// No description provided for @auth_verify_request_body.
  ///
  /// In en, this message translates to:
  /// **'Enter the email address you signed up with, and we will send you a new link.'**
  String get auth_verify_request_body;

  /// No description provided for @auth_callback_title.
  ///
  /// In en, this message translates to:
  /// **'Confirm your email'**
  String get auth_callback_title;

  /// No description provided for @auth_callback_processing.
  ///
  /// In en, this message translates to:
  /// **'Confirming your email address…'**
  String get auth_callback_processing;

  /// No description provided for @auth_callback_success.
  ///
  /// In en, this message translates to:
  /// **'Your account is ready, and you are signed in on this device. If you signed up on another one, sign in there with your email address and password.'**
  String get auth_callback_success;

  /// No description provided for @auth_callback_sign_in_needed.
  ///
  /// In en, this message translates to:
  /// **'Your account is ready and your email address is confirmed. You can sign in now.'**
  String get auth_callback_sign_in_needed;

  /// No description provided for @auth_callback_continue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get auth_callback_continue;

  /// No description provided for @auth_callback_expired.
  ///
  /// In en, this message translates to:
  /// **'This link no longer works: it has expired or was opened before. If you have already confirmed your address, just sign in. If not, request a new email.'**
  String get auth_callback_expired;

  /// No description provided for @auth_callback_error_generic.
  ///
  /// In en, this message translates to:
  /// **'This link could not confirm your address. Try signing in, or request a new email.'**
  String get auth_callback_error_generic;

  /// No description provided for @auth_callback_resend.
  ///
  /// In en, this message translates to:
  /// **'Send a new email'**
  String get auth_callback_resend;

  /// No description provided for @auth_callback_back_to_login.
  ///
  /// In en, this message translates to:
  /// **'Back to login'**
  String get auth_callback_back_to_login;

  /// No description provided for @betsTab.
  ///
  /// In en, this message translates to:
  /// **'My tickets'**
  String get betsTab;

  /// No description provided for @matchesTab.
  ///
  /// In en, this message translates to:
  /// **'Matches'**
  String get matchesTab;

  /// No description provided for @matches_refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get matches_refresh;

  /// No description provided for @matches_load_error.
  ///
  /// In en, this message translates to:
  /// **'The matches could not be loaded.'**
  String get matches_load_error;

  /// No description provided for @matches_empty.
  ///
  /// In en, this message translates to:
  /// **'There are no matches in the next 7 days.'**
  String get matches_empty;

  /// No description provided for @matches_empty_filtered.
  ///
  /// In en, this message translates to:
  /// **'No match fits the filters.'**
  String get matches_empty_filtered;

  /// No description provided for @matches_filter_all_days.
  ///
  /// In en, this message translates to:
  /// **'All days'**
  String get matches_filter_all_days;

  /// No description provided for @matches_own_leagues.
  ///
  /// In en, this message translates to:
  /// **'My leagues'**
  String get matches_own_leagues;

  /// No description provided for @matches_other_leagues.
  ///
  /// In en, this message translates to:
  /// **'More leagues'**
  String get matches_other_leagues;

  /// No description provided for @matches_extra.
  ///
  /// In en, this message translates to:
  /// **'Extra matches'**
  String get matches_extra;

  /// No description provided for @matches_count.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 match} other{{count} matches}}'**
  String matches_count(int count);

  /// No description provided for @leagues_title.
  ///
  /// In en, this message translates to:
  /// **'Leagues'**
  String get leagues_title;

  /// No description provided for @leagues_search.
  ///
  /// In en, this message translates to:
  /// **'League or country'**
  String get leagues_search;

  /// No description provided for @leagues_search_empty.
  ///
  /// In en, this message translates to:
  /// **'No such league.'**
  String get leagues_search_empty;

  /// No description provided for @leagues_no_matches.
  ///
  /// In en, this message translates to:
  /// **'no match within 7 days'**
  String get leagues_no_matches;

  /// No description provided for @leagues_add.
  ///
  /// In en, this message translates to:
  /// **'Add to my leagues: {league}'**
  String leagues_add(String league);

  /// No description provided for @leagues_remove.
  ///
  /// In en, this message translates to:
  /// **'Remove from my leagues: {league}'**
  String leagues_remove(String league);

  /// No description provided for @league_country.
  ///
  /// In en, this message translates to:
  /// **'{code, select, HU{Hungary} EU{Europe} GB_ENG{England} GB_SCT{Scotland} ES{Spain} IT{Italy} DE{Germany} FR{France} NL{Netherlands} PT{Portugal} TR{Turkey} BE{Belgium} AU{Australia} NO{Norway} SE{Sweden} BR{Brazil} US{USA} AT{Austria} CH{Switzerland} DK{Denmark} GR{Greece} RO{Romania} HR{Croatia} SA{Saudi Arabia} MX{Mexico} AR{Argentina} other{}}'**
  String league_country(String code);

  /// No description provided for @admin_tab_leagues.
  ///
  /// In en, this message translates to:
  /// **'Leagues'**
  String get admin_tab_leagues;

  /// No description provided for @admin_league_on_info.
  ///
  /// In en, this message translates to:
  /// **'Its matches appear within half an hour. Without odds from the source nobody can bet on them, so check here later.'**
  String get admin_league_on_info;

  /// No description provided for @admin_league_off_info.
  ///
  /// In en, this message translates to:
  /// **'Its matches disappear from the list. The results of submitted tickets are still downloaded.'**
  String get admin_league_off_info;

  /// No description provided for @admin_league_reserve_info.
  ///
  /// In en, this message translates to:
  /// **'Its matches appear only when one of the next 3 days has few. The limit is fill_days_below on the Settings tab. A match that appeared stays until its kickoff.'**
  String get admin_league_reserve_info;

  /// No description provided for @admin_league_on.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get admin_league_on;

  /// No description provided for @admin_league_reserve.
  ///
  /// In en, this message translates to:
  /// **'Reserve'**
  String get admin_league_reserve;

  /// No description provided for @admin_league_off.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get admin_league_off;

  /// No description provided for @admin_league_odds.
  ///
  /// In en, this message translates to:
  /// **'{matches} matches in 7 days, {withOdds} with odds'**
  String admin_league_odds(int matches, int withOdds);

  /// No description provided for @matches_filter_clear.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get matches_filter_clear;

  /// No description provided for @matches_no_odds.
  ///
  /// In en, this message translates to:
  /// **'No odds'**
  String get matches_no_odds;

  /// No description provided for @matches_odds_stale.
  ///
  /// In en, this message translates to:
  /// **'Waiting for update'**
  String get matches_odds_stale;

  /// No description provided for @matches_odds_updated.
  ///
  /// In en, this message translates to:
  /// **'Odds updated: {time}'**
  String matches_odds_updated(String time);

  /// No description provided for @matches_betting_closed.
  ///
  /// In en, this message translates to:
  /// **'Betting closed'**
  String get matches_betting_closed;

  /// No description provided for @matches_market_note.
  ///
  /// In en, this message translates to:
  /// **'Results count for regular time only, without extra time and penalties.'**
  String get matches_market_note;

  /// No description provided for @bet_slip_summary.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 pick} other{{count} picks}} · total odds {odds}'**
  String bet_slip_summary(int count, String odds);

  /// No description provided for @bet_slip_clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get bet_slip_clear;

  /// No description provided for @bet_slip_open.
  ///
  /// In en, this message translates to:
  /// **'Bet slip'**
  String get bet_slip_open;

  /// No description provided for @bet_slip_title.
  ///
  /// In en, this message translates to:
  /// **'Bet slip'**
  String get bet_slip_title;

  /// No description provided for @bet_slip_empty.
  ///
  /// In en, this message translates to:
  /// **'Your bet slip is still empty. Pick a match and make your tip!'**
  String get bet_slip_empty;

  /// No description provided for @bet_slip_to_matches.
  ///
  /// In en, this message translates to:
  /// **'Open matches'**
  String get bet_slip_to_matches;

  /// No description provided for @bet_slip_remove.
  ///
  /// In en, this message translates to:
  /// **'Remove tip'**
  String get bet_slip_remove;

  /// No description provided for @bet_slip_full.
  ///
  /// In en, this message translates to:
  /// **'A ticket can hold at most {limit} tips.'**
  String bet_slip_full(int limit);

  /// No description provided for @bet_slip_locked.
  ///
  /// In en, this message translates to:
  /// **'The ticket you sent has to be checked first. Open the bet slip.'**
  String get bet_slip_locked;

  /// No description provided for @bet_slip_tip_closed.
  ///
  /// In en, this message translates to:
  /// **'Betting has closed for this match.'**
  String get bet_slip_tip_closed;

  /// No description provided for @bet_slip_tip_stale.
  ///
  /// In en, this message translates to:
  /// **'The odds are waiting for an update.'**
  String get bet_slip_tip_stale;

  /// No description provided for @bet_slip_tip_changed.
  ///
  /// In en, this message translates to:
  /// **'The odds have changed: {oldOdds} → {newOdds}'**
  String bet_slip_tip_changed(String oldOdds, String newOdds);

  /// No description provided for @bet_slip_closed_notice.
  ///
  /// In en, this message translates to:
  /// **'Remove the closed match to submit the ticket.'**
  String get bet_slip_closed_notice;

  /// No description provided for @bet_slip_stale_notice.
  ///
  /// In en, this message translates to:
  /// **'Some odds are waiting for an update. Try again later.'**
  String get bet_slip_stale_notice;

  /// No description provided for @bet_slip_stake.
  ///
  /// In en, this message translates to:
  /// **'Stake'**
  String get bet_slip_stake;

  /// No description provided for @bet_slip_stake_range.
  ///
  /// In en, this message translates to:
  /// **'The stake must be between {min} and {max} TippCoins.'**
  String bet_slip_stake_range(String min, String max);

  /// No description provided for @bet_slip_stake_no_profit.
  ///
  /// In en, this message translates to:
  /// **'At these odds, stake at least {stake} TippCoins to make a profit.'**
  String bet_slip_stake_no_profit(String stake);

  /// No description provided for @bet_slip_odds_too_low.
  ///
  /// In en, this message translates to:
  /// **'At these odds even the highest stake makes no profit. Add another match!'**
  String get bet_slip_odds_too_low;

  /// No description provided for @bet_slip_stake_max.
  ///
  /// In en, this message translates to:
  /// **'Max'**
  String get bet_slip_stake_max;

  /// No description provided for @bet_slip_low_balance.
  ///
  /// In en, this message translates to:
  /// **'You do not have enough TippCoins. Your balance: {balance}.'**
  String bet_slip_low_balance(String balance);

  /// No description provided for @bet_slip_total_odds.
  ///
  /// In en, this message translates to:
  /// **'Total odds'**
  String get bet_slip_total_odds;

  /// No description provided for @bet_slip_submit.
  ///
  /// In en, this message translates to:
  /// **'Submit ticket'**
  String get bet_slip_submit;

  /// No description provided for @bet_slip_challenge.
  ///
  /// In en, this message translates to:
  /// **'Challenge a friend with it'**
  String get bet_slip_challenge;

  /// No description provided for @bet_slip_machine.
  ///
  /// In en, this message translates to:
  /// **'Play the machine with it'**
  String get bet_slip_machine;

  /// No description provided for @bet_slip_login_notice.
  ///
  /// In en, this message translates to:
  /// **'Sign in to submit. Your tips are kept.'**
  String get bet_slip_login_notice;

  /// No description provided for @bet_slip_checking.
  ///
  /// In en, this message translates to:
  /// **'Checking your ticket…'**
  String get bet_slip_checking;

  /// No description provided for @bet_slip_unconfirmed.
  ///
  /// In en, this message translates to:
  /// **'The connection was lost, so we do not know if the ticket was created. Checking will not submit a second one.'**
  String get bet_slip_unconfirmed;

  /// No description provided for @bet_slip_check_again.
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get bet_slip_check_again;

  /// No description provided for @bet_slip_failed.
  ///
  /// In en, this message translates to:
  /// **'The ticket could not be submitted. Please try again.'**
  String get bet_slip_failed;

  /// No description provided for @odds_change_title.
  ///
  /// In en, this message translates to:
  /// **'The odds have changed'**
  String get odds_change_title;

  /// No description provided for @odds_change_accept.
  ///
  /// In en, this message translates to:
  /// **'Accept new odds'**
  String get odds_change_accept;

  /// No description provided for @odds_change_cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get odds_change_cancel;

  /// No description provided for @bet_pick_choice.
  ///
  /// In en, this message translates to:
  /// **'Tip: {outcome}'**
  String bet_pick_choice(String outcome);

  /// No description provided for @bet_outcome_home.
  ///
  /// In en, this message translates to:
  /// **'Home (1)'**
  String get bet_outcome_home;

  /// No description provided for @bet_outcome_draw.
  ///
  /// In en, this message translates to:
  /// **'Draw (X)'**
  String get bet_outcome_draw;

  /// No description provided for @bet_outcome_away.
  ///
  /// In en, this message translates to:
  /// **'Away (2)'**
  String get bet_outcome_away;

  /// No description provided for @tickets_tab_open.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get tickets_tab_open;

  /// No description provided for @tickets_tab_settled.
  ///
  /// In en, this message translates to:
  /// **'Settled'**
  String get tickets_tab_settled;

  /// No description provided for @tickets_empty_open.
  ///
  /// In en, this message translates to:
  /// **'You have no open tickets.'**
  String get tickets_empty_open;

  /// No description provided for @tickets_empty_settled.
  ///
  /// In en, this message translates to:
  /// **'You have no settled tickets yet.'**
  String get tickets_empty_settled;

  /// No description provided for @tickets_load_error.
  ///
  /// In en, this message translates to:
  /// **'Could not load your tickets.'**
  String get tickets_load_error;

  /// No description provided for @tickets_guest_notice.
  ///
  /// In en, this message translates to:
  /// **'Sign in to see your tickets.'**
  String get tickets_guest_notice;

  /// No description provided for @ticket_title.
  ///
  /// In en, this message translates to:
  /// **'Ticket details'**
  String get ticket_title;

  /// No description provided for @ticket_load_error.
  ///
  /// In en, this message translates to:
  /// **'Could not load the ticket.'**
  String get ticket_load_error;

  /// No description provided for @ticket_not_found.
  ///
  /// In en, this message translates to:
  /// **'The ticket was not found.'**
  String get ticket_not_found;

  /// No description provided for @ticket_tips_count.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 tip} other{{count} tips}}'**
  String ticket_tips_count(int count);

  /// No description provided for @ticket_expected_payout.
  ///
  /// In en, this message translates to:
  /// **'Expected winnings'**
  String get ticket_expected_payout;

  /// No description provided for @ticket_payout.
  ///
  /// In en, this message translates to:
  /// **'Winnings'**
  String get ticket_payout;

  /// No description provided for @ticket_created_at.
  ///
  /// In en, this message translates to:
  /// **'Submitted'**
  String get ticket_created_at;

  /// No description provided for @ticket_settled_at.
  ///
  /// In en, this message translates to:
  /// **'Settled: {time}'**
  String ticket_settled_at(String time);

  /// No description provided for @ticket_id.
  ///
  /// In en, this message translates to:
  /// **'ID: {id}'**
  String ticket_id(String id);

  /// No description provided for @ticket_tip_result.
  ///
  /// In en, this message translates to:
  /// **'Result: {home}–{away}'**
  String ticket_tip_result(int home, int away);

  /// No description provided for @ticket_waiting_for_result.
  ///
  /// In en, this message translates to:
  /// **'Waiting for result'**
  String get ticket_waiting_for_result;

  /// No description provided for @ticket_starts_in_days.
  ///
  /// In en, this message translates to:
  /// **'Starts in {days}d {hours}h'**
  String ticket_starts_in_days(int days, int hours);

  /// No description provided for @ticket_starts_in_hours.
  ///
  /// In en, this message translates to:
  /// **'Starts in {hours}h {minutes}m'**
  String ticket_starts_in_hours(int hours, int minutes);

  /// No description provided for @ticket_starts_in_minutes.
  ///
  /// In en, this message translates to:
  /// **'Starts in {minutes}m'**
  String ticket_starts_in_minutes(int minutes);

  /// No description provided for @ticket_status_open.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get ticket_status_open;

  /// No description provided for @ticket_status_won.
  ///
  /// In en, this message translates to:
  /// **'Won!'**
  String get ticket_status_won;

  /// No description provided for @ticket_status_lost.
  ///
  /// In en, this message translates to:
  /// **'Lost'**
  String get ticket_status_lost;

  /// No description provided for @ticket_status_refunded.
  ///
  /// In en, this message translates to:
  /// **'Refunded'**
  String get ticket_status_refunded;

  /// No description provided for @ticket_status_unknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get ticket_status_unknown;

  /// No description provided for @ticket_reuse_title.
  ///
  /// In en, this message translates to:
  /// **'Use these tips elsewhere'**
  String get ticket_reuse_title;

  /// No description provided for @ticket_reuse_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Use your still-open tips to challenge a friend, play the machine, or put them back on your slip.'**
  String get ticket_reuse_subtitle;

  /// No description provided for @ticket_reuse_to_slip.
  ///
  /// In en, this message translates to:
  /// **'Back to bet slip'**
  String get ticket_reuse_to_slip;

  /// No description provided for @ticket_reuse_no_open_matches.
  ///
  /// In en, this message translates to:
  /// **'None of the matches on this ticket are open for betting anymore.'**
  String get ticket_reuse_no_open_matches;

  /// No description provided for @ticket_reuse_load_error.
  ///
  /// In en, this message translates to:
  /// **'Could not load the matches. Please try again.'**
  String get ticket_reuse_load_error;

  /// No description provided for @tip_chooser_prefill_trimmed.
  ///
  /// In en, this message translates to:
  /// **'We brought over the first {max} open tips; you can adjust them here.'**
  String tip_chooser_prefill_trimmed(int max);

  /// No description provided for @tip_status_open.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get tip_status_open;

  /// No description provided for @tip_status_won.
  ///
  /// In en, this message translates to:
  /// **'Won'**
  String get tip_status_won;

  /// No description provided for @tip_status_lost.
  ///
  /// In en, this message translates to:
  /// **'Lost'**
  String get tip_status_lost;

  /// No description provided for @tip_status_void.
  ///
  /// In en, this message translates to:
  /// **'Void'**
  String get tip_status_void;

  /// No description provided for @forumTab.
  ///
  /// In en, this message translates to:
  /// **'Forum'**
  String get forumTab;

  /// No description provided for @profileTab.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileTab;

  /// No description provided for @profile_stats.
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get profile_stats;

  /// No description provided for @profile_stats_empty.
  ///
  /// In en, this message translates to:
  /// **'It appears after your first settled ticket.'**
  String get profile_stats_empty;

  /// No description provided for @profile_stats_empty_other.
  ///
  /// In en, this message translates to:
  /// **'No settled tickets yet.'**
  String get profile_stats_empty_other;

  /// No description provided for @profile_stats_private.
  ///
  /// In en, this message translates to:
  /// **'This profile is private, only friends see the statistics.'**
  String get profile_stats_private;

  /// No description provided for @profile_stat_settled.
  ///
  /// In en, this message translates to:
  /// **'Settled tickets'**
  String get profile_stat_settled;

  /// No description provided for @profile_stat_won.
  ///
  /// In en, this message translates to:
  /// **'Won'**
  String get profile_stat_won;

  /// No description provided for @profile_stat_lost.
  ///
  /// In en, this message translates to:
  /// **'Lost'**
  String get profile_stat_lost;

  /// No description provided for @profile_stat_hit_rate.
  ///
  /// In en, this message translates to:
  /// **'Hit rate'**
  String get profile_stat_hit_rate;

  /// No description provided for @profile_stat_net.
  ///
  /// In en, this message translates to:
  /// **'Net result, TippCoins'**
  String get profile_stat_net;

  /// No description provided for @profile_stat_biggest_win.
  ///
  /// In en, this message translates to:
  /// **'Biggest payout, TippCoins'**
  String get profile_stat_biggest_win;

  /// No description provided for @profile_stat_streak.
  ///
  /// In en, this message translates to:
  /// **'Current winning streak'**
  String get profile_stat_streak;

  /// No description provided for @profile_unavailable.
  ///
  /// In en, this message translates to:
  /// **'This profile is not available'**
  String get profile_unavailable;

  /// No description provided for @profile_load_error.
  ///
  /// In en, this message translates to:
  /// **'The profile could not be loaded.'**
  String get profile_load_error;

  /// No description provided for @guestInfoTitle.
  ///
  /// In en, this message translates to:
  /// **'Guest access info'**
  String get guestInfoTitle;

  /// No description provided for @guestInfoBody.
  ///
  /// In en, this message translates to:
  /// **'Enjoy a peek at Tipsterino while you decide to log in or register.'**
  String get guestInfoBody;

  /// No description provided for @guestInfoLoginCta.
  ///
  /// In en, this message translates to:
  /// **'Log in'**
  String get guestInfoLoginCta;

  /// No description provided for @guestInfoRegisterCta.
  ///
  /// In en, this message translates to:
  /// **'Register'**
  String get guestInfoRegisterCta;

  /// No description provided for @homeGuestLoginCta.
  ///
  /// In en, this message translates to:
  /// **'Log in'**
  String get homeGuestLoginCta;

  /// No description provided for @homeGuestRegisterCta.
  ///
  /// In en, this message translates to:
  /// **'Register'**
  String get homeGuestRegisterCta;

  /// No description provided for @home_guest_intro.
  ///
  /// In en, this message translates to:
  /// **'Bet on real matches with TippCoins, no real money involved. Sign up and start with a bonus.'**
  String get home_guest_intro;

  /// No description provided for @home_imprint.
  ///
  /// In en, this message translates to:
  /// **'Imprint'**
  String get home_imprint;

  /// No description provided for @home_open_tickets.
  ///
  /// In en, this message translates to:
  /// **'Open tickets'**
  String get home_open_tickets;

  /// No description provided for @home_last_result.
  ///
  /// In en, this message translates to:
  /// **'Latest result'**
  String get home_last_result;

  /// No description provided for @home_today_matches.
  ///
  /// In en, this message translates to:
  /// **'Today\'s matches'**
  String get home_today_matches;

  /// No description provided for @home_no_matches_today.
  ///
  /// In en, this message translates to:
  /// **'No more matches today.'**
  String get home_no_matches_today;

  /// No description provided for @home_all_matches.
  ///
  /// In en, this message translates to:
  /// **'All matches'**
  String get home_all_matches;

  /// No description provided for @home_block_error.
  ///
  /// In en, this message translates to:
  /// **'This could not be loaded.'**
  String get home_block_error;

  /// No description provided for @highlight_waiting.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{challenge waiting} other{challenges waiting}}'**
  String highlight_waiting(int count);

  /// No description provided for @highlight_team_score.
  ///
  /// In en, this message translates to:
  /// **'team match'**
  String get highlight_team_score;

  /// No description provided for @highlight_running.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{challenge running} other{challenges running}}'**
  String highlight_running(int count);

  /// No description provided for @highlight_open_tips.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{open tip} other{open tips}}'**
  String highlight_open_tips(int count);

  /// No description provided for @highlight_challenge_won.
  ///
  /// In en, this message translates to:
  /// **'Challenge won'**
  String get highlight_challenge_won;

  /// No description provided for @highlight_team_won.
  ///
  /// In en, this message translates to:
  /// **'Your team won'**
  String get highlight_team_won;

  /// No description provided for @highlight_machine_won.
  ///
  /// In en, this message translates to:
  /// **'You beat the machine'**
  String get highlight_machine_won;

  /// No description provided for @highlight_badge_earned.
  ///
  /// In en, this message translates to:
  /// **'New badge'**
  String get highlight_badge_earned;

  /// No description provided for @highlight_ticket_won.
  ///
  /// In en, this message translates to:
  /// **'TippCoins won'**
  String get highlight_ticket_won;

  /// No description provided for @highlight_hit_streak.
  ///
  /// In en, this message translates to:
  /// **'hits in a row'**
  String get highlight_hit_streak;

  /// No description provided for @highlight_question_streak.
  ///
  /// In en, this message translates to:
  /// **'right daily answers in a row'**
  String get highlight_question_streak;

  /// No description provided for @highlight_badge_near.
  ///
  /// In en, this message translates to:
  /// **'to your next badge'**
  String get highlight_badge_near;

  /// No description provided for @highlight_best_odds.
  ///
  /// In en, this message translates to:
  /// **'highest odds hit'**
  String get highlight_best_odds;

  /// No description provided for @highlight_hits.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{hit in total} other{hits in total}}'**
  String highlight_hits(int count);

  /// No description provided for @highlight_challenge_wins.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{challenge won} other{challenges won}}'**
  String highlight_challenge_wins(int count);

  /// No description provided for @highlight_machine_wins.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{win against the machine} other{wins against the machine}}'**
  String highlight_machine_wins(int count);

  /// No description provided for @highlight_badges.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{badge earned} other{badges earned}}'**
  String highlight_badges(int count);

  /// No description provided for @highlight_do_machine.
  ///
  /// In en, this message translates to:
  /// **'Take on the machine!'**
  String get highlight_do_machine;

  /// No description provided for @highlight_do_friend.
  ///
  /// In en, this message translates to:
  /// **'Invite a friend!'**
  String get highlight_do_friend;

  /// No description provided for @highlight_do_challenge.
  ///
  /// In en, this message translates to:
  /// **'Challenge a friend!'**
  String get highlight_do_challenge;

  /// No description provided for @highlight_do_tip.
  ///
  /// In en, this message translates to:
  /// **'Tip on a match!'**
  String get highlight_do_tip;

  /// No description provided for @highlight_do_task.
  ///
  /// In en, this message translates to:
  /// **'See your tasks!'**
  String get highlight_do_task;

  /// No description provided for @highlight_level_near.
  ///
  /// In en, this message translates to:
  /// **'to level {level}'**
  String highlight_level_near(int level);

  /// No description provided for @highlight_score.
  ///
  /// In en, this message translates to:
  /// **'{mine} – {theirs}'**
  String highlight_score(String mine, String theirs);

  /// No description provided for @highlight_missing.
  ///
  /// In en, this message translates to:
  /// **'{count} more'**
  String highlight_missing(String count);

  /// No description provided for @highlight_xp.
  ///
  /// In en, this message translates to:
  /// **'{count} XP'**
  String highlight_xp(String count);

  /// No description provided for @highlight_won.
  ///
  /// In en, this message translates to:
  /// **'+{count}'**
  String highlight_won(String count);

  /// No description provided for @settings_install.
  ///
  /// In en, this message translates to:
  /// **'Add to home screen'**
  String get settings_install;

  /// No description provided for @settings_install_title.
  ///
  /// In en, this message translates to:
  /// **'How to add it'**
  String get settings_install_title;

  /// No description provided for @settings_install_done.
  ///
  /// In en, this message translates to:
  /// **'Done! The icon will be on your home screen in a few seconds.'**
  String get settings_install_done;

  /// No description provided for @settings_install_in_app.
  ///
  /// In en, this message translates to:
  /// **'This page is open inside another app, which cannot add it. Open it in your browser!'**
  String get settings_install_in_app;

  /// No description provided for @settings_install_in_app_menu.
  ///
  /// In en, this message translates to:
  /// **'Tap the menu at the edge of the screen.'**
  String get settings_install_in_app_menu;

  /// No description provided for @settings_install_in_app_open.
  ///
  /// In en, this message translates to:
  /// **'Choose to open it in the browser. If there is no such option, copy the link and paste it into your browser.'**
  String get settings_install_in_app_open;

  /// No description provided for @settings_install_android_menu.
  ///
  /// In en, this message translates to:
  /// **'Open the menu of the browser.'**
  String get settings_install_android_menu;

  /// No description provided for @settings_install_android_add.
  ///
  /// In en, this message translates to:
  /// **'Choose “Add to Home screen” or “Install”.'**
  String get settings_install_android_add;

  /// No description provided for @settings_install_page_menu.
  ///
  /// In en, this message translates to:
  /// **'Tap this at the left end of the address bar. If you cannot see it, tap the address first.'**
  String get settings_install_page_menu;

  /// No description provided for @settings_install_dots.
  ///
  /// In en, this message translates to:
  /// **'Tap this next to the address bar. If you see the Share button, start with that.'**
  String get settings_install_dots;

  /// No description provided for @settings_install_share.
  ///
  /// In en, this message translates to:
  /// **'Choose “Share”.'**
  String get settings_install_share;

  /// No description provided for @settings_install_share_bottom.
  ///
  /// In en, this message translates to:
  /// **'Tap the Share button at the bottom of the screen.'**
  String get settings_install_share_bottom;

  /// No description provided for @settings_install_share_top.
  ///
  /// In en, this message translates to:
  /// **'Tap the Share button at the address bar.'**
  String get settings_install_share_top;

  /// No description provided for @settings_install_share_other.
  ///
  /// In en, this message translates to:
  /// **'Find Share in the menu of the browser.'**
  String get settings_install_share_other;

  /// No description provided for @settings_install_ios_add.
  ///
  /// In en, this message translates to:
  /// **'Choose “Add to Home Screen”. It is further down or under the arrow pointing down.'**
  String get settings_install_ios_add;

  /// No description provided for @settings_install_ios_confirm.
  ///
  /// In en, this message translates to:
  /// **'Tap “Add”, and you are done!'**
  String get settings_install_ios_confirm;

  /// No description provided for @settings_install_ios_sign_in.
  ///
  /// In en, this message translates to:
  /// **'Opened from the icon, it asks you to sign in once more.'**
  String get settings_install_ios_sign_in;

  /// No description provided for @home_unread_events.
  ///
  /// In en, this message translates to:
  /// **'Notifications, {count} unread'**
  String home_unread_events(int count);

  /// No description provided for @eventsInboxTitle.
  ///
  /// In en, this message translates to:
  /// **'Events'**
  String get eventsInboxTitle;

  /// No description provided for @eventsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No events yet'**
  String get eventsEmptyTitle;

  /// No description provided for @eventsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'We will tell you here when somebody challenges you or your match is over.'**
  String get eventsEmptyBody;

  /// No description provided for @eventsFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get eventsFilterAll;

  /// No description provided for @eventsFilterCredits.
  ///
  /// In en, this message translates to:
  /// **'Credits'**
  String get eventsFilterCredits;

  /// No description provided for @eventsFilterTickets.
  ///
  /// In en, this message translates to:
  /// **'Tickets'**
  String get eventsFilterTickets;

  /// No description provided for @eventsFilterSocial.
  ///
  /// In en, this message translates to:
  /// **'Social'**
  String get eventsFilterSocial;

  /// No description provided for @eventsFilterSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get eventsFilterSystem;

  /// No description provided for @eventsMarkAllReadTooltip.
  ///
  /// In en, this message translates to:
  /// **'Mark all as read'**
  String get eventsMarkAllReadTooltip;

  /// No description provided for @eventsMarkAllReadSuccess.
  ///
  /// In en, this message translates to:
  /// **'All marked as read'**
  String get eventsMarkAllReadSuccess;

  /// No description provided for @eventsMarkAllReadPartial.
  ///
  /// In en, this message translates to:
  /// **'Marked {succeeded}, failed {failed}'**
  String eventsMarkAllReadPartial(Object failed, Object succeeded);

  /// No description provided for @eventSignupBonusTitle.
  ///
  /// In en, this message translates to:
  /// **'Signup bonus'**
  String get eventSignupBonusTitle;

  /// No description provided for @eventSignupBonusBody.
  ///
  /// In en, this message translates to:
  /// **'You earned {amount} TippCoins as a signup bonus.'**
  String eventSignupBonusBody(Object amount);

  /// No description provided for @event_daily_bonus_title.
  ///
  /// In en, this message translates to:
  /// **'Daily bonus'**
  String get event_daily_bonus_title;

  /// No description provided for @event_daily_bonus_body.
  ///
  /// In en, this message translates to:
  /// **'Daily bonus credited: +{amount} TippCoins.'**
  String event_daily_bonus_body(Object amount);

  /// No description provided for @daily_bonus_title.
  ///
  /// In en, this message translates to:
  /// **'Daily bonus'**
  String get daily_bonus_title;

  /// No description provided for @daily_bonus_body_available.
  ///
  /// In en, this message translates to:
  /// **'Claim your daily TippCoins.'**
  String get daily_bonus_body_available;

  /// No description provided for @daily_bonus_body_claimed.
  ///
  /// In en, this message translates to:
  /// **'Already claimed today. Next bonus at {time}.'**
  String daily_bonus_body_claimed(Object time);

  /// No description provided for @daily_bonus_body_disabled.
  ///
  /// In en, this message translates to:
  /// **'Daily bonus is not active.'**
  String get daily_bonus_body_disabled;

  /// No description provided for @daily_bonus_body_not_verified.
  ///
  /// In en, this message translates to:
  /// **'Verify your email to claim the daily bonus.'**
  String get daily_bonus_body_not_verified;

  /// No description provided for @daily_bonus_body_profile_incomplete.
  ///
  /// In en, this message translates to:
  /// **'Complete your profile to claim the daily bonus.'**
  String get daily_bonus_body_profile_incomplete;

  /// No description provided for @daily_bonus_cta_claim.
  ///
  /// In en, this message translates to:
  /// **'Claim'**
  String get daily_bonus_cta_claim;

  /// No description provided for @daily_bonus_cta_claimed.
  ///
  /// In en, this message translates to:
  /// **'Claimed'**
  String get daily_bonus_cta_claimed;

  /// No description provided for @daily_bonus_snackbar_granted.
  ///
  /// In en, this message translates to:
  /// **'Daily bonus claimed: +{amount} TippCoins!'**
  String daily_bonus_snackbar_granted(Object amount);

  /// No description provided for @daily_bonus_body_not_configured.
  ///
  /// In en, this message translates to:
  /// **'Daily bonus is unavailable (not configured).'**
  String get daily_bonus_body_not_configured;

  /// No description provided for @daily_bonus_body_rate_limited.
  ///
  /// In en, this message translates to:
  /// **'Too many claim attempts. Please try again shortly.'**
  String get daily_bonus_body_rate_limited;

  /// No description provided for @daily_bonus_body_offline.
  ///
  /// In en, this message translates to:
  /// **'You appear to be offline. Try again.'**
  String get daily_bonus_body_offline;

  /// No description provided for @daily_bonus_cta_retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get daily_bonus_cta_retry;

  /// No description provided for @daily_bonus_body_available_amount.
  ///
  /// In en, this message translates to:
  /// **'Claim today\'s {amount} TippCoins.'**
  String daily_bonus_body_available_amount(Object amount);

  /// No description provided for @event_ticket_won_title.
  ///
  /// In en, this message translates to:
  /// **'Your ticket won'**
  String get event_ticket_won_title;

  /// No description provided for @event_ticket_won_body.
  ///
  /// In en, this message translates to:
  /// **'Winnings credited: +{amount} TippCoins.'**
  String event_ticket_won_body(String amount);

  /// No description provided for @event_ticket_lost_title.
  ///
  /// In en, this message translates to:
  /// **'Your ticket lost'**
  String get event_ticket_lost_title;

  /// No description provided for @event_ticket_lost_body.
  ///
  /// In en, this message translates to:
  /// **'Tap to see the results.'**
  String get event_ticket_lost_body;

  /// No description provided for @event_challenge_title.
  ///
  /// In en, this message translates to:
  /// **'Challenge'**
  String get event_challenge_title;

  /// No description provided for @event_challenge_body.
  ///
  /// In en, this message translates to:
  /// **'{code, select, invited{A friend challenged you.} accepted{Your challenge was accepted.} declined{Your challenge was declined.} expired{Your challenge was not answered in time.} won{You won! +{xp} XP} lost{Your opponent won.} draw{It ended in a draw.} phrase{Your opponent sent you an emoji.} other{Challenge}}'**
  String event_challenge_body(String code, String xp);

  /// No description provided for @event_task_completed_title.
  ///
  /// In en, this message translates to:
  /// **'Task completed'**
  String get event_task_completed_title;

  /// No description provided for @event_task_completed_body.
  ///
  /// In en, this message translates to:
  /// **'{title} (+{xp} XP)'**
  String event_task_completed_body(String title, String xp);

  /// No description provided for @event_ticket_refunded_title.
  ///
  /// In en, this message translates to:
  /// **'Your ticket was refunded'**
  String get event_ticket_refunded_title;

  /// No description provided for @event_ticket_refunded_body.
  ///
  /// In en, this message translates to:
  /// **'Every tip was void, so you got your stake back: +{amount} TippCoins.'**
  String event_ticket_refunded_body(String amount);

  /// No description provided for @event_adjustment_title.
  ///
  /// In en, this message translates to:
  /// **'Balance correction'**
  String get event_adjustment_title;

  /// No description provided for @event_adjustment_body.
  ///
  /// In en, this message translates to:
  /// **'{amount} TippCoins. Reason: {reason}'**
  String event_adjustment_body(Object amount, Object reason);

  /// No description provided for @wallet_balance_label.
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get wallet_balance_label;

  /// No description provided for @wallet_amount.
  ///
  /// In en, this message translates to:
  /// **'{amount} TippCoins'**
  String wallet_amount(Object amount);

  /// No description provided for @wallet_balance_error.
  ///
  /// In en, this message translates to:
  /// **'Could not load your balance.'**
  String get wallet_balance_error;

  /// No description provided for @wallet_retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get wallet_retry;

  /// No description provided for @wallet_transactions_title.
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get wallet_transactions_title;

  /// No description provided for @wallet_transactions_empty.
  ///
  /// In en, this message translates to:
  /// **'No transactions yet.'**
  String get wallet_transactions_empty;

  /// No description provided for @wallet_transactions_error.
  ///
  /// In en, this message translates to:
  /// **'Could not load your transactions.'**
  String get wallet_transactions_error;

  /// No description provided for @wallet_balance_after.
  ///
  /// In en, this message translates to:
  /// **'Balance: {balance}'**
  String wallet_balance_after(Object balance);

  /// No description provided for @wallet_type_opening_balance.
  ///
  /// In en, this message translates to:
  /// **'Opening balance'**
  String get wallet_type_opening_balance;

  /// No description provided for @wallet_type_signup_bonus.
  ///
  /// In en, this message translates to:
  /// **'Signup bonus'**
  String get wallet_type_signup_bonus;

  /// No description provided for @wallet_type_daily_bonus.
  ///
  /// In en, this message translates to:
  /// **'Daily bonus'**
  String get wallet_type_daily_bonus;

  /// No description provided for @wallet_type_stake.
  ///
  /// In en, this message translates to:
  /// **'Stake'**
  String get wallet_type_stake;

  /// No description provided for @wallet_type_payout.
  ///
  /// In en, this message translates to:
  /// **'Winnings'**
  String get wallet_type_payout;

  /// No description provided for @wallet_type_refund.
  ///
  /// In en, this message translates to:
  /// **'Refund'**
  String get wallet_type_refund;

  /// No description provided for @wallet_type_adjustment.
  ///
  /// In en, this message translates to:
  /// **'Correction'**
  String get wallet_type_adjustment;

  /// No description provided for @wallet_type_unknown.
  ///
  /// In en, this message translates to:
  /// **'Other transaction'**
  String get wallet_type_unknown;

  /// No description provided for @chat_title.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get chat_title;

  /// No description provided for @chat_message_hint.
  ///
  /// In en, this message translates to:
  /// **'Type a message...'**
  String get chat_message_hint;

  /// No description provided for @chat_empty_state.
  ///
  /// In en, this message translates to:
  /// **'No messages yet'**
  String get chat_empty_state;

  /// No description provided for @chat_sent.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get chat_sent;

  /// No description provided for @chat_read.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get chat_read;

  /// No description provided for @teams_chat_read_by.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Read by 1 teammate} other{Read by {count} teammates}}'**
  String teams_chat_read_by(int count);

  /// No description provided for @chat_error_empty.
  ///
  /// In en, this message translates to:
  /// **'Cannot send an empty message.'**
  String get chat_error_empty;

  /// No description provided for @chat_error_too_long.
  ///
  /// In en, this message translates to:
  /// **'Message is too long (max 2000 characters).'**
  String get chat_error_too_long;

  /// No description provided for @chat_error_not_friends.
  ///
  /// In en, this message translates to:
  /// **'You are no longer friends.'**
  String get chat_error_not_friends;

  /// No description provided for @chat_error_generic.
  ///
  /// In en, this message translates to:
  /// **'Failed to send message. Please try again.'**
  String get chat_error_generic;

  /// No description provided for @friends_title.
  ///
  /// In en, this message translates to:
  /// **'Friends'**
  String get friends_title;

  /// No description provided for @friends_search_placeholder.
  ///
  /// In en, this message translates to:
  /// **'Search by username...'**
  String get friends_search_placeholder;

  /// No description provided for @friends_search_clear.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get friends_search_clear;

  /// No description provided for @friends_search_no_results.
  ///
  /// In en, this message translates to:
  /// **'No profiles found'**
  String get friends_search_no_results;

  /// No description provided for @friends_search_title.
  ///
  /// In en, this message translates to:
  /// **'Already playing?'**
  String get friends_search_title;

  /// No description provided for @friends_search_intro.
  ///
  /// In en, this message translates to:
  /// **'Search for their username and add them as a friend.'**
  String get friends_search_intro;

  /// No description provided for @friends_add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get friends_add;

  /// No description provided for @friends_section_friends.
  ///
  /// In en, this message translates to:
  /// **'Friends'**
  String get friends_section_friends;

  /// No description provided for @friends_empty_state.
  ///
  /// In en, this message translates to:
  /// **'Search above by username, or send an invite link.'**
  String get friends_empty_state;

  /// No description provided for @friends_requests_title.
  ///
  /// In en, this message translates to:
  /// **'Incoming Requests'**
  String get friends_requests_title;

  /// No description provided for @friends_request_subtitle.
  ///
  /// In en, this message translates to:
  /// **'wants to be friends'**
  String get friends_request_subtitle;

  /// No description provided for @friends_send_request.
  ///
  /// In en, this message translates to:
  /// **'Send friend request'**
  String get friends_send_request;

  /// No description provided for @friends_accept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get friends_accept;

  /// No description provided for @friends_decline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get friends_decline;

  /// No description provided for @friends_open_chat.
  ///
  /// In en, this message translates to:
  /// **'Open chat'**
  String get friends_open_chat;

  /// No description provided for @friends_open_profile.
  ///
  /// In en, this message translates to:
  /// **'Open profile'**
  String get friends_open_profile;

  /// No description provided for @friends_answer_request.
  ///
  /// In en, this message translates to:
  /// **'Tap to answer.'**
  String get friends_answer_request;

  /// No description provided for @friends_remove.
  ///
  /// In en, this message translates to:
  /// **'Remove friend'**
  String get friends_remove;

  /// No description provided for @friends_remove_confirm_title.
  ///
  /// In en, this message translates to:
  /// **'Remove friend?'**
  String get friends_remove_confirm_title;

  /// No description provided for @friends_remove_confirm_message.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to remove {nickname} from your friends?'**
  String friends_remove_confirm_message(Object nickname);

  /// No description provided for @friends_remove_confirm_yes.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get friends_remove_confirm_yes;

  /// No description provided for @friends_remove_confirm_no.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get friends_remove_confirm_no;

  /// No description provided for @friends_request_sent.
  ///
  /// In en, this message translates to:
  /// **'Friend request sent'**
  String get friends_request_sent;

  /// No description provided for @friends_accept_success.
  ///
  /// In en, this message translates to:
  /// **'Friend request accepted'**
  String get friends_accept_success;

  /// No description provided for @friends_decline_success.
  ///
  /// In en, this message translates to:
  /// **'Friend request declined'**
  String get friends_decline_success;

  /// No description provided for @friends_remove_success.
  ///
  /// In en, this message translates to:
  /// **'Friend removed'**
  String get friends_remove_success;

  /// No description provided for @friends_remove_error.
  ///
  /// In en, this message translates to:
  /// **'Failed to remove friend'**
  String get friends_remove_error;

  /// No description provided for @friends_request_error.
  ///
  /// In en, this message translates to:
  /// **'Failed to process request'**
  String get friends_request_error;

  /// No description provided for @friends_status_friend.
  ///
  /// In en, this message translates to:
  /// **'Friend'**
  String get friends_status_friend;

  /// No description provided for @friends_status_request_sent.
  ///
  /// In en, this message translates to:
  /// **'Request sent'**
  String get friends_status_request_sent;

  /// No description provided for @friends_status_request_received.
  ///
  /// In en, this message translates to:
  /// **'Request received'**
  String get friends_status_request_received;

  /// No description provided for @friends_error_self.
  ///
  /// In en, this message translates to:
  /// **'You cannot add yourself as a friend.'**
  String get friends_error_self;

  /// No description provided for @friends_error_already_friends.
  ///
  /// In en, this message translates to:
  /// **'You are already friends.'**
  String get friends_error_already_friends;

  /// No description provided for @friends_error_request_exists.
  ///
  /// In en, this message translates to:
  /// **'You already sent a request to this user.'**
  String get friends_error_request_exists;

  /// No description provided for @friends_error_incoming_exists.
  ///
  /// In en, this message translates to:
  /// **'This user has already sent you a request.'**
  String get friends_error_incoming_exists;

  /// No description provided for @friends_error_request_missing.
  ///
  /// In en, this message translates to:
  /// **'Request not found.'**
  String get friends_error_request_missing;

  /// No description provided for @friends_error_not_pending.
  ///
  /// In en, this message translates to:
  /// **'This request is no longer pending.'**
  String get friends_error_not_pending;

  /// No description provided for @friends_error_not_found.
  ///
  /// In en, this message translates to:
  /// **'Friendship not found.'**
  String get friends_error_not_found;

  /// No description provided for @friends_error_search_limited.
  ///
  /// In en, this message translates to:
  /// **'Too many searches. Try again in an hour.'**
  String get friends_error_search_limited;

  /// No description provided for @friends_error_generic.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get friends_error_generic;

  /// No description provided for @friends_withdraw_request.
  ///
  /// In en, this message translates to:
  /// **'Withdraw request'**
  String get friends_withdraw_request;

  /// No description provided for @friends_withdraw_success.
  ///
  /// In en, this message translates to:
  /// **'Request withdrawn'**
  String get friends_withdraw_success;

  /// No description provided for @friends_unread.
  ///
  /// In en, this message translates to:
  /// **'{count} unread messages'**
  String friends_unread(int count);

  /// No description provided for @notice_message.
  ///
  /// In en, this message translates to:
  /// **'{nickname} sent you a message.'**
  String notice_message(String nickname);

  /// No description provided for @notice_friend_request.
  ///
  /// In en, this message translates to:
  /// **'{nickname} sent you a friend request.'**
  String notice_friend_request(String nickname);

  /// No description provided for @event_new_player_title.
  ///
  /// In en, this message translates to:
  /// **'New player'**
  String get event_new_player_title;

  /// No description provided for @event_new_player_body.
  ///
  /// In en, this message translates to:
  /// **'{nickname} signed up.'**
  String event_new_player_body(String nickname);

  /// No description provided for @notice_close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get notice_close;

  /// No description provided for @update_available.
  ///
  /// In en, this message translates to:
  /// **'Fresh pitch! Reload and play on.'**
  String get update_available;

  /// No description provided for @update_reload.
  ///
  /// In en, this message translates to:
  /// **'Reload'**
  String get update_reload;

  /// No description provided for @safety_menu.
  ///
  /// In en, this message translates to:
  /// **'More actions'**
  String get safety_menu;

  /// No description provided for @safety_block.
  ///
  /// In en, this message translates to:
  /// **'Block'**
  String get safety_block;

  /// No description provided for @safety_block_title.
  ///
  /// In en, this message translates to:
  /// **'Block {nickname}?'**
  String safety_block_title(String nickname);

  /// No description provided for @safety_block_body.
  ///
  /// In en, this message translates to:
  /// **'You will no longer be friends, cannot message each other and will not see each other\'s profile. They are not notified.'**
  String get safety_block_body;

  /// No description provided for @safety_block_done.
  ///
  /// In en, this message translates to:
  /// **'User blocked'**
  String get safety_block_done;

  /// No description provided for @safety_unblock.
  ///
  /// In en, this message translates to:
  /// **'Unblock'**
  String get safety_unblock;

  /// No description provided for @safety_unblock_done.
  ///
  /// In en, this message translates to:
  /// **'User unblocked'**
  String get safety_unblock_done;

  /// No description provided for @safety_blocked_users.
  ///
  /// In en, this message translates to:
  /// **'Blocked users'**
  String get safety_blocked_users;

  /// No description provided for @safety_blocked_empty.
  ///
  /// In en, this message translates to:
  /// **'You have not blocked anyone.'**
  String get safety_blocked_empty;

  /// No description provided for @safety_error.
  ///
  /// In en, this message translates to:
  /// **'That did not work. Please try again.'**
  String get safety_error;

  /// No description provided for @safety_report_profile.
  ///
  /// In en, this message translates to:
  /// **'Report profile'**
  String get safety_report_profile;

  /// No description provided for @safety_report_message.
  ///
  /// In en, this message translates to:
  /// **'Report message'**
  String get safety_report_message;

  /// No description provided for @safety_report_message_info.
  ///
  /// In en, this message translates to:
  /// **'The moderator only sees this message, not the conversation.'**
  String get safety_report_message_info;

  /// No description provided for @safety_report_reason_spam.
  ///
  /// In en, this message translates to:
  /// **'Spam'**
  String get safety_report_reason_spam;

  /// No description provided for @safety_report_reason_offensive.
  ///
  /// In en, this message translates to:
  /// **'Offensive content'**
  String get safety_report_reason_offensive;

  /// No description provided for @safety_report_reason_off_topic.
  ///
  /// In en, this message translates to:
  /// **'Off topic'**
  String get safety_report_reason_off_topic;

  /// No description provided for @safety_report_reason_other.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get safety_report_reason_other;

  /// No description provided for @safety_report_note.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get safety_report_note;

  /// No description provided for @safety_report_note_required.
  ///
  /// In en, this message translates to:
  /// **'Describe the problem.'**
  String get safety_report_note_required;

  /// No description provided for @safety_report_send.
  ///
  /// In en, this message translates to:
  /// **'Send report'**
  String get safety_report_send;

  /// No description provided for @safety_report_done.
  ///
  /// In en, this message translates to:
  /// **'Thank you, we received your report.'**
  String get safety_report_done;

  /// No description provided for @safety_report_duplicate.
  ///
  /// In en, this message translates to:
  /// **'You have already reported this.'**
  String get safety_report_duplicate;

  /// No description provided for @safety_report_rate_limited.
  ///
  /// In en, this message translates to:
  /// **'You have sent too many reports. Try again in an hour.'**
  String get safety_report_rate_limited;

  /// No description provided for @unknown_error_try_again.
  ///
  /// In en, this message translates to:
  /// **'An error occurred. Please try again.'**
  String get unknown_error_try_again;

  /// No description provided for @events_screen_refresh.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get events_screen_refresh;

  /// No description provided for @settings_look.
  ///
  /// In en, this message translates to:
  /// **'Look'**
  String get settings_look;

  /// No description provided for @look_stickers.
  ///
  /// In en, this message translates to:
  /// **'Stickers'**
  String get look_stickers;

  /// No description provided for @look_stands.
  ///
  /// In en, this message translates to:
  /// **'Stands'**
  String get look_stands;

  /// No description provided for @avatar_monogram.
  ///
  /// In en, this message translates to:
  /// **'Initials'**
  String get avatar_monogram;

  /// No description provided for @avatar_fox.
  ///
  /// In en, this message translates to:
  /// **'Fox'**
  String get avatar_fox;

  /// No description provided for @avatar_bear.
  ///
  /// In en, this message translates to:
  /// **'Bear'**
  String get avatar_bear;

  /// No description provided for @avatar_owl.
  ///
  /// In en, this message translates to:
  /// **'Owl'**
  String get avatar_owl;

  /// No description provided for @avatar_frog.
  ///
  /// In en, this message translates to:
  /// **'Frog'**
  String get avatar_frog;

  /// No description provided for @avatar_bunny.
  ///
  /// In en, this message translates to:
  /// **'Bunny'**
  String get avatar_bunny;

  /// No description provided for @avatar_cat.
  ///
  /// In en, this message translates to:
  /// **'Cat'**
  String get avatar_cat;

  /// No description provided for @avatar_fan_orange.
  ///
  /// In en, this message translates to:
  /// **'Fan in an orange hat'**
  String get avatar_fan_orange;

  /// No description provided for @avatar_fan_blue.
  ///
  /// In en, this message translates to:
  /// **'Fan in a blue cap'**
  String get avatar_fan_blue;

  /// No description provided for @avatar_fan_yellow.
  ///
  /// In en, this message translates to:
  /// **'Fan in a yellow hat'**
  String get avatar_fan_yellow;

  /// No description provided for @avatar_fan_green.
  ///
  /// In en, this message translates to:
  /// **'Fan in a green shirt'**
  String get avatar_fan_green;

  /// No description provided for @avatar_fan_pink.
  ///
  /// In en, this message translates to:
  /// **'Fan in a pink hat'**
  String get avatar_fan_pink;

  /// No description provided for @avatar_fan_purple.
  ///
  /// In en, this message translates to:
  /// **'Fan in a purple cap'**
  String get avatar_fan_purple;

  /// No description provided for @leaderboardTab.
  ///
  /// In en, this message translates to:
  /// **'Leaderboard'**
  String get leaderboardTab;

  /// No description provided for @playTab.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get playTab;

  /// No description provided for @play_guest_notice.
  ///
  /// In en, this message translates to:
  /// **'Sign in to play with your friends or against the machine!'**
  String get play_guest_notice;

  /// No description provided for @play_challenges_hint.
  ///
  /// In en, this message translates to:
  /// **'Challenge a friend!'**
  String get play_challenges_hint;

  /// No description provided for @play_machine_hint.
  ///
  /// In en, this message translates to:
  /// **'A new round every week, without TippCoins.'**
  String get play_machine_hint;

  /// No description provided for @play_team_hint.
  ///
  /// In en, this message translates to:
  /// **'Tip together against other teams!'**
  String get play_team_hint;

  /// No description provided for @play_leaderboard_hint.
  ///
  /// In en, this message translates to:
  /// **'Weekly, monthly and all-time places'**
  String get play_leaderboard_hint;

  /// No description provided for @play_challenges_open.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} open challenge} other{{count} open challenges}}'**
  String play_challenges_open(int count);

  /// No description provided for @play_tip.
  ///
  /// In en, this message translates to:
  /// **'Tip'**
  String get play_tip;

  /// No description provided for @play_look.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get play_look;

  /// No description provided for @play_waiting.
  ///
  /// In en, this message translates to:
  /// **'Your turn'**
  String get play_waiting;

  /// No description provided for @play_running.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get play_running;

  /// No description provided for @play_results.
  ///
  /// In en, this message translates to:
  /// **'Latest results'**
  String get play_results;

  /// No description provided for @play_new.
  ///
  /// In en, this message translates to:
  /// **'New game'**
  String get play_new;

  /// No description provided for @play_new_friend.
  ///
  /// In en, this message translates to:
  /// **'Against a friend'**
  String get play_new_friend;

  /// No description provided for @play_new_friend_hint.
  ///
  /// In en, this message translates to:
  /// **'Pick a few matches!'**
  String get play_new_friend_hint;

  /// No description provided for @play_new_friend_used.
  ///
  /// In en, this message translates to:
  /// **'You have used your challenges for today. Start new ones tomorrow!'**
  String get play_new_friend_used;

  /// No description provided for @play_new_machine.
  ///
  /// In en, this message translates to:
  /// **'Against the machine'**
  String get play_new_machine;

  /// No description provided for @play_new_machine_hint.
  ///
  /// In en, this message translates to:
  /// **'On your matches, no stakes'**
  String get play_new_machine_hint;

  /// No description provided for @play_team_and_results.
  ///
  /// In en, this message translates to:
  /// **'Team and results'**
  String get play_team_and_results;

  /// No description provided for @play_results_title.
  ///
  /// In en, this message translates to:
  /// **'Results'**
  String get play_results_title;

  /// No description provided for @play_closed.
  ///
  /// In en, this message translates to:
  /// **'Finished games'**
  String get play_closed;

  /// No description provided for @play_closed_hint.
  ///
  /// In en, this message translates to:
  /// **'All your finished games in one place'**
  String get play_closed_hint;

  /// No description provided for @play_closed_empty.
  ///
  /// In en, this message translates to:
  /// **'You have no finished games yet.'**
  String get play_closed_empty;

  /// No description provided for @play_chat.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get play_chat;

  /// No description provided for @play_machine_week.
  ///
  /// In en, this message translates to:
  /// **'Weekly machine battle'**
  String get play_machine_week;

  /// No description provided for @play_challenged.
  ///
  /// In en, this message translates to:
  /// **'{name} challenged you!'**
  String play_challenged(String name);

  /// No description provided for @play_robot_1.
  ///
  /// In en, this message translates to:
  /// **'I\'ll win anyway!'**
  String get play_robot_1;

  /// No description provided for @play_robot_2.
  ///
  /// In en, this message translates to:
  /// **'Do you dare?'**
  String get play_robot_2;

  /// No description provided for @play_robot_3.
  ///
  /// In en, this message translates to:
  /// **'This is my day!'**
  String get play_robot_3;

  /// No description provided for @play_robot_tomorrow.
  ///
  /// In en, this message translates to:
  /// **'See you tomorrow!'**
  String get play_robot_tomorrow;

  /// No description provided for @machine_says_lost.
  ///
  /// In en, this message translates to:
  /// **'I want a rematch!'**
  String get machine_says_lost;

  /// No description provided for @machine_says_won.
  ///
  /// In en, this message translates to:
  /// **'I told you so!'**
  String get machine_says_won;

  /// No description provided for @machine_says_draw.
  ///
  /// In en, this message translates to:
  /// **'We will settle it next time!'**
  String get machine_says_draw;

  /// No description provided for @tasks_kind_shared.
  ///
  /// In en, this message translates to:
  /// **'Weekly task with others'**
  String get tasks_kind_shared;

  /// No description provided for @play_place.
  ///
  /// In en, this message translates to:
  /// **'You are number {place} this week'**
  String play_place(String place);

  /// No description provided for @leaderboard_week.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get leaderboard_week;

  /// No description provided for @leaderboard_month.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get leaderboard_month;

  /// No description provided for @leaderboard_all.
  ///
  /// In en, this message translates to:
  /// **'All time'**
  String get leaderboard_all;

  /// No description provided for @leaderboard_everyone.
  ///
  /// In en, this message translates to:
  /// **'Everyone'**
  String get leaderboard_everyone;

  /// No description provided for @leaderboard_friends.
  ///
  /// In en, this message translates to:
  /// **'Friends'**
  String get leaderboard_friends;

  /// No description provided for @leaderboard_rules.
  ///
  /// In en, this message translates to:
  /// **'The net result of won and lost tickets counts, in TippCoins. A place needs at least {count} of them.'**
  String leaderboard_rules(int count);

  /// No description provided for @leaderboard_ends.
  ///
  /// In en, this message translates to:
  /// **'Ends: {time}.'**
  String leaderboard_ends(String time);

  /// No description provided for @leaderboard_tickets.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 ticket} other{{count} tickets}}'**
  String leaderboard_tickets(int count);

  /// No description provided for @leaderboard_hit_rate.
  ///
  /// In en, this message translates to:
  /// **'{rate} hits'**
  String leaderboard_hit_rate(String rate);

  /// No description provided for @leaderboard_me.
  ///
  /// In en, this message translates to:
  /// **'{nickname} (you)'**
  String leaderboard_me(String nickname);

  /// No description provided for @leaderboard_missing.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 more settled ticket} other{{count} more settled tickets}} needed for a place.'**
  String leaderboard_missing(int count);

  /// No description provided for @leaderboard_empty.
  ///
  /// In en, this message translates to:
  /// **'Nobody has a place in this period yet. You could be the first!'**
  String get leaderboard_empty;

  /// No description provided for @leaderboard_no_friends.
  ///
  /// In en, this message translates to:
  /// **'Add friends to see here who predicts better.'**
  String get leaderboard_no_friends;

  /// No description provided for @leaderboard_load_error.
  ///
  /// In en, this message translates to:
  /// **'The leaderboard could not be loaded.'**
  String get leaderboard_load_error;

  /// No description provided for @home_leaderboard.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get home_leaderboard;

  /// No description provided for @home_leaderboard_all.
  ///
  /// In en, this message translates to:
  /// **'Full list'**
  String get home_leaderboard_all;

  /// No description provided for @first_steps_title.
  ///
  /// In en, this message translates to:
  /// **'First steps'**
  String get first_steps_title;

  /// No description provided for @first_steps_hide.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get first_steps_hide;

  /// No description provided for @tasks_title.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get tasks_title;

  /// No description provided for @tasks_all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get tasks_all;

  /// No description provided for @tasks_day.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get tasks_day;

  /// No description provided for @tasks_week.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get tasks_week;

  /// No description provided for @tasks_kind_day.
  ///
  /// In en, this message translates to:
  /// **'Today\'s task'**
  String get tasks_kind_day;

  /// No description provided for @tasks_kind_week.
  ///
  /// In en, this message translates to:
  /// **'Weekly task'**
  String get tasks_kind_week;

  /// No description provided for @tasks_progress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {target} done'**
  String tasks_progress(int done, int target);

  /// No description provided for @tasks_completed.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get tasks_completed;

  /// No description provided for @tasks_level.
  ///
  /// In en, this message translates to:
  /// **'Level {level}'**
  String tasks_level(int level);

  /// No description provided for @level_title_substitute.
  ///
  /// In en, this message translates to:
  /// **'Substitute'**
  String get level_title_substitute;

  /// No description provided for @level_title_starter.
  ///
  /// In en, this message translates to:
  /// **'Starter'**
  String get level_title_starter;

  /// No description provided for @level_title_captain.
  ///
  /// In en, this message translates to:
  /// **'Captain'**
  String get level_title_captain;

  /// No description provided for @level_title_playmaker.
  ///
  /// In en, this message translates to:
  /// **'Playmaker'**
  String get level_title_playmaker;

  /// No description provided for @level_title_international.
  ///
  /// In en, this message translates to:
  /// **'International'**
  String get level_title_international;

  /// No description provided for @level_title_club_legend.
  ///
  /// In en, this message translates to:
  /// **'Club legend'**
  String get level_title_club_legend;

  /// No description provided for @level_title_hall_of_fame.
  ///
  /// In en, this message translates to:
  /// **'Hall of Famer'**
  String get level_title_hall_of_fame;

  /// No description provided for @level_title_stage.
  ///
  /// In en, this message translates to:
  /// **'{title} {stage}'**
  String level_title_stage(String title, int stage);

  /// No description provided for @level_reward_frame.
  ///
  /// In en, this message translates to:
  /// **'Frame and title: {title}'**
  String level_reward_frame(String title);

  /// No description provided for @level_reward_color.
  ///
  /// In en, this message translates to:
  /// **'Frame color: {color}'**
  String level_reward_color(String color);

  /// No description provided for @level_reward_reaction.
  ///
  /// In en, this message translates to:
  /// **'New reaction: {name}'**
  String level_reward_reaction(String name);

  /// No description provided for @level_reward_pin.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{You can pin a badge} other{You can pin {count} badges}}'**
  String level_reward_pin(int count);

  /// No description provided for @level_color.
  ///
  /// In en, this message translates to:
  /// **'{color, select, blue{blue} orange{orange} purple{purple} red{red} teal{teal} pink{pink} silver{silver} lime{lime} gold{gold} rainbow{rainbow} other{other}}'**
  String level_color(String color);

  /// No description provided for @level_rewards_endless.
  ///
  /// In en, this message translates to:
  /// **'The levels never end. Your level goes on the last frame, and your title gets a new number every ten levels.'**
  String get level_rewards_endless;

  /// No description provided for @look_avatar.
  ///
  /// In en, this message translates to:
  /// **'Avatar'**
  String get look_avatar;

  /// No description provided for @look_frame.
  ///
  /// In en, this message translates to:
  /// **'Frame'**
  String get look_frame;

  /// No description provided for @look_title.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get look_title;

  /// No description provided for @look_color.
  ///
  /// In en, this message translates to:
  /// **'Frame color'**
  String get look_color;

  /// No description provided for @look_none.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get look_none;

  /// No description provided for @look_color_page.
  ///
  /// In en, this message translates to:
  /// **'color of the page'**
  String get look_color_page;

  /// No description provided for @event_level_up_title.
  ///
  /// In en, this message translates to:
  /// **'Level up'**
  String get event_level_up_title;

  /// No description provided for @event_level_up_body.
  ///
  /// In en, this message translates to:
  /// **'You reached level {level}. Your reward is on your profile.'**
  String event_level_up_body(int level);

  /// No description provided for @feed_reaction_target.
  ///
  /// In en, this message translates to:
  /// **'Bullseye'**
  String get feed_reaction_target;

  /// No description provided for @feed_reaction_goal.
  ///
  /// In en, this message translates to:
  /// **'Goal'**
  String get feed_reaction_goal;

  /// No description provided for @feed_reaction_gloves.
  ///
  /// In en, this message translates to:
  /// **'Great save'**
  String get feed_reaction_gloves;

  /// No description provided for @feed_reaction_party.
  ///
  /// In en, this message translates to:
  /// **'Celebration'**
  String get feed_reaction_party;

  /// No description provided for @feed_reaction_crown.
  ///
  /// In en, this message translates to:
  /// **'King'**
  String get feed_reaction_crown;

  /// No description provided for @feed_reaction_rocket.
  ///
  /// In en, this message translates to:
  /// **'Flying high'**
  String get feed_reaction_rocket;

  /// No description provided for @feed_reaction_hundred.
  ///
  /// In en, this message translates to:
  /// **'Hundred'**
  String get feed_reaction_hundred;

  /// No description provided for @feed_reaction_goat.
  ///
  /// In en, this message translates to:
  /// **'Greatest of all time'**
  String get feed_reaction_goat;

  /// No description provided for @feed_reaction_trophy.
  ///
  /// In en, this message translates to:
  /// **'Deserves a trophy'**
  String get feed_reaction_trophy;

  /// No description provided for @feed_reaction_unicorn.
  ///
  /// In en, this message translates to:
  /// **'Rare as a unicorn'**
  String get feed_reaction_unicorn;

  /// No description provided for @profile_xp_to_level.
  ///
  /// In en, this message translates to:
  /// **'{article, select, other{{xp} XP to level {level}}}'**
  String profile_xp_to_level(String xp, int level, String article);

  /// No description provided for @profile_level_reached.
  ///
  /// In en, this message translates to:
  /// **'{article, select, other{You reached level {level}!}}'**
  String profile_level_reached(int level, String article);

  /// No description provided for @profile_goal.
  ///
  /// In en, this message translates to:
  /// **'Goal! Level {level}'**
  String profile_goal(int level);

  /// No description provided for @level_rewards_title.
  ///
  /// In en, this message translates to:
  /// **'Level rewards'**
  String get level_rewards_title;

  /// No description provided for @level_rewards_info.
  ///
  /// In en, this message translates to:
  /// **'You can wear on your profile what you have reached. Others see it too, for example on the leaderboard.'**
  String get level_rewards_info;

  /// No description provided for @level_rewards_reached.
  ///
  /// In en, this message translates to:
  /// **'Reached'**
  String get level_rewards_reached;

  /// No description provided for @level_rewards_next.
  ///
  /// In en, this message translates to:
  /// **'Next reward (level {level}): {title}'**
  String level_rewards_next(int level, String title);

  /// No description provided for @tasks_xp.
  ///
  /// In en, this message translates to:
  /// **'{xp} XP'**
  String tasks_xp(String xp);

  /// No description provided for @tasks_next_level.
  ///
  /// In en, this message translates to:
  /// **'{xp} XP to the next level'**
  String tasks_next_level(String xp);

  /// No description provided for @tasks_xp_note.
  ///
  /// In en, this message translates to:
  /// **'XP comes from tasks. It cannot be spent and does not count on the leaderboard.'**
  String get tasks_xp_note;

  /// No description provided for @tasks_none.
  ///
  /// In en, this message translates to:
  /// **'No tasks right now. New ones start tomorrow.'**
  String get tasks_none;

  /// No description provided for @tasks_all_done.
  ///
  /// In en, this message translates to:
  /// **'All your tasks are done. New ones start tomorrow.'**
  String get tasks_all_done;

  /// No description provided for @tasks_none_left_today.
  ///
  /// In en, this message translates to:
  /// **'Nothing left to do today. New tasks start tomorrow.'**
  String get tasks_none_left_today;

  /// No description provided for @tasks_closed_today.
  ///
  /// In en, this message translates to:
  /// **'Closed for today'**
  String get tasks_closed_today;

  /// No description provided for @tasks_load_error.
  ///
  /// In en, this message translates to:
  /// **'The tasks could not be loaded.'**
  String get tasks_load_error;

  /// No description provided for @tasks_days_left.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day left} other{{count} days left}}'**
  String tasks_days_left(int count);

  /// No description provided for @tasks_hours_left.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 hour left} other{{count} hours left}}'**
  String tasks_hours_left(int count);

  /// No description provided for @tasks_minutes_left.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 minute left} other{{count} minutes left}}'**
  String tasks_minutes_left(int count);

  /// No description provided for @challenges_title.
  ///
  /// In en, this message translates to:
  /// **'Challenges'**
  String get challenges_title;

  /// No description provided for @challenges_one.
  ///
  /// In en, this message translates to:
  /// **'Challenge'**
  String get challenges_one;

  /// No description provided for @challenges_new.
  ///
  /// In en, this message translates to:
  /// **'New challenge'**
  String get challenges_new;

  /// No description provided for @challenges_start.
  ///
  /// In en, this message translates to:
  /// **'Challenge'**
  String get challenges_start;

  /// No description provided for @challenges_rematch.
  ///
  /// In en, this message translates to:
  /// **'Rematch'**
  String get challenges_rematch;

  /// No description provided for @challenges_open.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get challenges_open;

  /// No description provided for @challenges_closed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get challenges_closed;

  /// No description provided for @challenges_empty_open.
  ///
  /// In en, this message translates to:
  /// **'You have no open challenges'**
  String get challenges_empty_open;

  /// No description provided for @challenges_empty_closed.
  ///
  /// In en, this message translates to:
  /// **'You have no closed challenges yet.'**
  String get challenges_empty_closed;

  /// No description provided for @challenges_load_error.
  ///
  /// In en, this message translates to:
  /// **'The challenges could not be loaded.'**
  String get challenges_load_error;

  /// No description provided for @challenges_not_found.
  ///
  /// In en, this message translates to:
  /// **'This challenge is no longer available.'**
  String get challenges_not_found;

  /// No description provided for @challenges_pick_friend.
  ///
  /// In en, this message translates to:
  /// **'Who do you challenge?'**
  String get challenges_pick_friend;

  /// No description provided for @challenges_no_friends.
  ///
  /// In en, this message translates to:
  /// **'You need a friend to challenge first.'**
  String get challenges_no_friends;

  /// No description provided for @challenges_find_friends.
  ///
  /// In en, this message translates to:
  /// **'Find friends'**
  String get challenges_find_friends;

  /// No description provided for @challenges_versus.
  ///
  /// In en, this message translates to:
  /// **'You vs {name}'**
  String challenges_versus(String name);

  /// No description provided for @challenges_you.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get challenges_you;

  /// No description provided for @challenges_choose.
  ///
  /// In en, this message translates to:
  /// **'Pick {min}–{max} matches and tip on them. {name} will tip on the same ones.'**
  String challenges_choose(int min, int max, String name);

  /// No description provided for @challenges_choose_any.
  ///
  /// In en, this message translates to:
  /// **'Pick matches and tip on them. {name} will tip on the same ones.'**
  String challenges_choose_any(String name);

  /// No description provided for @challenges_chosen.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No match chosen yet} =1{1 match chosen} other{{count} matches chosen}}'**
  String challenges_chosen(int count);

  /// No description provided for @challenges_send.
  ///
  /// In en, this message translates to:
  /// **'Send challenge'**
  String get challenges_send;

  /// No description provided for @challenges_max.
  ///
  /// In en, this message translates to:
  /// **'A challenge can have at most {max} matches.'**
  String challenges_max(int max);

  /// No description provided for @challenges_accept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get challenges_accept;

  /// No description provided for @challenges_accept_hint.
  ///
  /// In en, this message translates to:
  /// **'Tip on every match to accept.'**
  String get challenges_accept_hint;

  /// No description provided for @challenges_decline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get challenges_decline;

  /// No description provided for @challenges_decline_question.
  ///
  /// In en, this message translates to:
  /// **'Decline the challenge of {name}? This cannot be undone.'**
  String challenges_decline_question(String name);

  /// No description provided for @challenges_save.
  ///
  /// In en, this message translates to:
  /// **'Save tips'**
  String get challenges_save;

  /// No description provided for @challenges_saved.
  ///
  /// In en, this message translates to:
  /// **'Your tips are saved.'**
  String get challenges_saved;

  /// No description provided for @challenges_deadline.
  ///
  /// In en, this message translates to:
  /// **'Until {time}'**
  String challenges_deadline(String time);

  /// No description provided for @challenges_status_invited_me.
  ///
  /// In en, this message translates to:
  /// **'{name} challenged you. Your turn to tip!'**
  String challenges_status_invited_me(String name);

  /// No description provided for @challenges_status_invited.
  ///
  /// In en, this message translates to:
  /// **'Waiting for {name}'**
  String challenges_status_invited(String name);

  /// No description provided for @challenges_status_ready.
  ///
  /// In en, this message translates to:
  /// **'You have both tipped'**
  String get challenges_status_ready;

  /// No description provided for @challenges_status_running.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get challenges_status_running;

  /// No description provided for @challenges_status_won.
  ///
  /// In en, this message translates to:
  /// **'You won!'**
  String get challenges_status_won;

  /// No description provided for @challenges_result_won.
  ///
  /// In en, this message translates to:
  /// **'You won against {name}!'**
  String challenges_result_won(String name);

  /// No description provided for @challenges_result_draw.
  ///
  /// In en, this message translates to:
  /// **'Draw against {name}'**
  String challenges_result_draw(String name);

  /// No description provided for @challenges_result_lost.
  ///
  /// In en, this message translates to:
  /// **'You lost against {name}'**
  String challenges_result_lost(String name);

  /// No description provided for @challenges_status_declined.
  ///
  /// In en, this message translates to:
  /// **'Declined'**
  String get challenges_status_declined;

  /// No description provided for @challenges_status_expired.
  ///
  /// In en, this message translates to:
  /// **'Not answered in time'**
  String get challenges_status_expired;

  /// No description provided for @challenges_score.
  ///
  /// In en, this message translates to:
  /// **'{mine} – {theirs}'**
  String challenges_score(String mine, String theirs);

  /// No description provided for @challenges_points.
  ///
  /// In en, this message translates to:
  /// **'{outcome}, {points} points'**
  String challenges_points(String outcome, String points);

  /// No description provided for @challenges_hidden.
  ///
  /// In en, this message translates to:
  /// **'Hidden until kickoff'**
  String get challenges_hidden;

  /// No description provided for @challenges_no_tip.
  ///
  /// In en, this message translates to:
  /// **'No tip'**
  String get challenges_no_tip;

  /// No description provided for @challenges_record.
  ///
  /// In en, this message translates to:
  /// **'Against each other: {won} won, {draw} drawn, {lost} lost'**
  String challenges_record(int won, int draw, int lost);

  /// No description provided for @challenges_rules.
  ///
  /// In en, this message translates to:
  /// **'Every hit is worth its odds in points. The one with more points wins. No TippCoins are at stake.'**
  String get challenges_rules;

  /// No description provided for @challenges_rules_xp.
  ///
  /// In en, this message translates to:
  /// **'The winner gets {xp} XP.'**
  String challenges_rules_xp(int xp);

  /// No description provided for @challenges_error_count.
  ///
  /// In en, this message translates to:
  /// **'Pick {min}–{max} matches.'**
  String challenges_error_count(int min, int max);

  /// No description provided for @challenges_error_not_friends.
  ///
  /// In en, this message translates to:
  /// **'You can only challenge your friends.'**
  String get challenges_error_not_friends;

  /// No description provided for @challenges_used.
  ///
  /// In en, this message translates to:
  /// **'You have no challenges left to start today. Challenge your friends again tomorrow! You can still accept the ones you get.'**
  String get challenges_used;

  /// No description provided for @challenges_left.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{You can start 1 more challenge today.} other{You can start {count} more challenges today.}}'**
  String challenges_left(int count);

  /// No description provided for @challenges_friend_declined.
  ///
  /// In en, this message translates to:
  /// **'Cannot be challenged again today, try tomorrow.'**
  String get challenges_friend_declined;

  /// No description provided for @challenges_error_declined_today.
  ///
  /// In en, this message translates to:
  /// **'They have declined your challenge more than once today. Challenge them again tomorrow!'**
  String get challenges_error_declined_today;

  /// No description provided for @challenges_error_limit.
  ///
  /// In en, this message translates to:
  /// **'You can start at most {limit} challenges a day.'**
  String challenges_error_limit(int limit);

  /// No description provided for @challenges_error_unavailable.
  ///
  /// In en, this message translates to:
  /// **'One of the matches is no longer open. Pick another one.'**
  String get challenges_error_unavailable;

  /// No description provided for @challenges_error_over.
  ///
  /// In en, this message translates to:
  /// **'This challenge is over, tips are closed.'**
  String get challenges_error_over;

  /// No description provided for @challenges_error_generic.
  ///
  /// In en, this message translates to:
  /// **'It did not work. Try again.'**
  String get challenges_error_generic;

  /// No description provided for @challenges_friend.
  ///
  /// In en, this message translates to:
  /// **'Your friend'**
  String get challenges_friend;

  /// No description provided for @leaderboard_guest_notice.
  ///
  /// In en, this message translates to:
  /// **'Sign in to see the leaderboard.'**
  String get leaderboard_guest_notice;

  /// No description provided for @invites_title.
  ///
  /// In en, this message translates to:
  /// **'Add friends'**
  String get invites_title;

  /// No description provided for @invites_send_link.
  ///
  /// In en, this message translates to:
  /// **'Send an invite link'**
  String get invites_send_link;

  /// No description provided for @invites_intro.
  ///
  /// In en, this message translates to:
  /// **'Send your link to your friends. Whoever signs up with it gets a friend request from you.'**
  String get invites_intro;

  /// No description provided for @invites_share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get invites_share;

  /// No description provided for @invites_copy.
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get invites_copy;

  /// No description provided for @invites_copied.
  ///
  /// In en, this message translates to:
  /// **'The link is copied.'**
  String get invites_copied;

  /// No description provided for @invites_message.
  ///
  /// In en, this message translates to:
  /// **'Tip with me on Tipsterino! It is free, with no real money. {link}'**
  String invites_message(String link);

  /// No description provided for @invites_replace.
  ///
  /// In en, this message translates to:
  /// **'Get a new link'**
  String get invites_replace;

  /// No description provided for @invites_replace_question.
  ///
  /// In en, this message translates to:
  /// **'The links you have sent so far will stop working. Get a new one?'**
  String get invites_replace_question;

  /// No description provided for @invites_replaced.
  ///
  /// In en, this message translates to:
  /// **'Your new link is ready.'**
  String get invites_replaced;

  /// No description provided for @invites_load_error.
  ///
  /// In en, this message translates to:
  /// **'The invite could not be loaded.'**
  String get invites_load_error;

  /// No description provided for @invites_landing_title.
  ///
  /// In en, this message translates to:
  /// **'Invite'**
  String get invites_landing_title;

  /// No description provided for @invites_landing_heading.
  ///
  /// In en, this message translates to:
  /// **'{name} invited you to Tipsterino'**
  String invites_landing_heading(String name);

  /// No description provided for @invites_landing_text.
  ///
  /// In en, this message translates to:
  /// **'Tip on real matches with virtual TippCoins, challenge your friends and climb the leaderboard. No real money is involved.'**
  String get invites_landing_text;

  /// No description provided for @invites_landing_request.
  ///
  /// In en, this message translates to:
  /// **'After you sign up, a friend request from {name} will be waiting.'**
  String invites_landing_request(String name);

  /// No description provided for @invites_landing_member.
  ///
  /// In en, this message translates to:
  /// **'Become friends and challenge each other.'**
  String get invites_landing_member;

  /// No description provided for @invites_redeem.
  ///
  /// In en, this message translates to:
  /// **'Let us be friends'**
  String get invites_redeem;

  /// No description provided for @invites_redeem_requested.
  ///
  /// In en, this message translates to:
  /// **'A friend request from {name} is waiting among your friends.'**
  String invites_redeem_requested(String name);

  /// No description provided for @invites_redeem_exists.
  ///
  /// In en, this message translates to:
  /// **'You are already connected, see your friends.'**
  String get invites_redeem_exists;

  /// No description provided for @invites_redeem_self.
  ///
  /// In en, this message translates to:
  /// **'This is your own invite. Send it to a friend.'**
  String get invites_redeem_self;

  /// No description provided for @invites_redeem_rate_limited.
  ///
  /// In en, this message translates to:
  /// **'Too many tries. Try again in an hour.'**
  String get invites_redeem_rate_limited;

  /// No description provided for @invites_invalid.
  ///
  /// In en, this message translates to:
  /// **'This invite is not valid. Ask for a new one from whoever sent it.'**
  String get invites_invalid;

  /// No description provided for @invites_to_friends.
  ///
  /// In en, this message translates to:
  /// **'My friends'**
  String get invites_to_friends;

  /// No description provided for @safety_report_team.
  ///
  /// In en, this message translates to:
  /// **'Report team name'**
  String get safety_report_team;

  /// No description provided for @event_team_body.
  ///
  /// In en, this message translates to:
  /// **'{code, select, round{The weekly team match is on. Send your tips!} won{Your team won this week! +{xp} XP} lost{Your opponent won this week.} draw{The weekly team match ended in a draw.} captain{You are now the captain.} removed{You are no longer in the team.} challenged{{opponent} challenged your team!} challenge_agreed{Your challenge was accepted! Next opponent: {opponent}} other{Team news}}'**
  String event_team_body(String code, String xp, String opponent);

  /// No description provided for @teams_title.
  ///
  /// In en, this message translates to:
  /// **'My team'**
  String get teams_title;

  /// No description provided for @teams_unavailable.
  ///
  /// In en, this message translates to:
  /// **'Teams are not available yet.'**
  String get teams_unavailable;

  /// No description provided for @teams_load_error.
  ///
  /// In en, this message translates to:
  /// **'The team could not be loaded.'**
  String get teams_load_error;

  /// No description provided for @teams_intro_title.
  ///
  /// In en, this message translates to:
  /// **'Play in a team with your friends!'**
  String get teams_intro_title;

  /// No description provided for @teams_intro.
  ///
  /// In en, this message translates to:
  /// **'One match a week against another team: everybody tips on the same games, and the average of the tippers counts. No stakes, no real money.'**
  String get teams_intro;

  /// No description provided for @teams_create.
  ///
  /// In en, this message translates to:
  /// **'Create a team'**
  String get teams_create;

  /// No description provided for @teams_join_hint.
  ///
  /// In en, this message translates to:
  /// **'When somebody invites you into their team, you can answer here and under the bell.'**
  String get teams_join_hint;

  /// No description provided for @teams_name.
  ///
  /// In en, this message translates to:
  /// **'Team name'**
  String get teams_name;

  /// No description provided for @teams_match.
  ///
  /// In en, this message translates to:
  /// **'Weekly team match'**
  String get teams_match;

  /// No description provided for @teams_versus.
  ///
  /// In en, this message translates to:
  /// **'Opponent: {name}'**
  String teams_versus(String name);

  /// No description provided for @teams_no_match.
  ///
  /// In en, this message translates to:
  /// **'The next team match starts on Tuesday, once the weekend games are known.'**
  String get teams_no_match;

  /// No description provided for @teams_average.
  ///
  /// In en, this message translates to:
  /// **'Average points of the tippers'**
  String get teams_average;

  /// No description provided for @teams_opponent_ended.
  ///
  /// In en, this message translates to:
  /// **'A team that ended'**
  String get teams_opponent_ended;

  /// No description provided for @teams_opponent_field.
  ///
  /// In en, this message translates to:
  /// **'Average of all other teams'**
  String get teams_opponent_field;

  /// No description provided for @teams_opponent_favourites.
  ///
  /// In en, this message translates to:
  /// **'The favourites'**
  String get teams_opponent_favourites;

  /// No description provided for @teams_status_open.
  ///
  /// In en, this message translates to:
  /// **'You have not tipped yet. Deadline: {time}'**
  String teams_status_open(String time);

  /// No description provided for @teams_status_tipped.
  ///
  /// In en, this message translates to:
  /// **'You have tipped. You can change it until {time}'**
  String teams_status_tipped(String time);

  /// No description provided for @teams_status_next_round.
  ///
  /// In en, this message translates to:
  /// **'You were in another team this week. You can tip from next week.'**
  String get teams_status_next_round;

  /// No description provided for @teams_status_running.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{The final result is coming soon} =1{1 game to go} other{{count} games to go}}'**
  String teams_status_running(int count);

  /// No description provided for @teams_status_won.
  ///
  /// In en, this message translates to:
  /// **'Your team won!'**
  String get teams_status_won;

  /// No description provided for @teams_status_won_xp.
  ///
  /// In en, this message translates to:
  /// **'Your team won! +{xp} XP'**
  String teams_status_won_xp(int xp);

  /// No description provided for @teams_status_lost.
  ///
  /// In en, this message translates to:
  /// **'Your opponent won.'**
  String get teams_status_lost;

  /// No description provided for @teams_status_draw.
  ///
  /// In en, this message translates to:
  /// **'It ended in a draw.'**
  String get teams_status_draw;

  /// No description provided for @teams_tip.
  ///
  /// In en, this message translates to:
  /// **'Send my tips'**
  String get teams_tip;

  /// No description provided for @teams_change_tips.
  ///
  /// In en, this message translates to:
  /// **'Change my tips'**
  String get teams_change_tips;

  /// No description provided for @teams_show_tips.
  ///
  /// In en, this message translates to:
  /// **'Games and tips'**
  String get teams_show_tips;

  /// No description provided for @teams_invite_title.
  ///
  /// In en, this message translates to:
  /// **'Team invite'**
  String get teams_invite_title;

  /// No description provided for @teams_players_open.
  ///
  /// In en, this message translates to:
  /// **'Who has tipped?'**
  String get teams_players_open;

  /// No description provided for @teams_players.
  ///
  /// In en, this message translates to:
  /// **'Who scored what?'**
  String get teams_players;

  /// No description provided for @teams_me.
  ///
  /// In en, this message translates to:
  /// **'{name} (you)'**
  String teams_me(String name);

  /// No description provided for @teams_hidden_member.
  ///
  /// In en, this message translates to:
  /// **'Hidden member'**
  String get teams_hidden_member;

  /// No description provided for @teams_player_tipped.
  ///
  /// In en, this message translates to:
  /// **'Has tipped'**
  String get teams_player_tipped;

  /// No description provided for @teams_player_waiting.
  ///
  /// In en, this message translates to:
  /// **'Has not tipped yet'**
  String get teams_player_waiting;

  /// No description provided for @teams_player_hits.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 hit} other{{count} hits}}'**
  String teams_player_hits(int count);

  /// No description provided for @teams_player_out.
  ///
  /// In en, this message translates to:
  /// **'Sat this one out'**
  String get teams_player_out;

  /// No description provided for @teams_out_note.
  ///
  /// In en, this message translates to:
  /// **'Who sat this one out does not lower the average.'**
  String get teams_out_note;

  /// No description provided for @teams_min_tippers.
  ///
  /// In en, this message translates to:
  /// **'The points are divided by at least {count}, so it is better if at least that many of you tip.'**
  String teams_min_tippers(int count);

  /// No description provided for @teams_record_title.
  ///
  /// In en, this message translates to:
  /// **'Record so far'**
  String get teams_record_title;

  /// No description provided for @teams_record.
  ///
  /// In en, this message translates to:
  /// **'{won} won, {draw} drawn, {lost} lost'**
  String teams_record(int won, int draw, int lost);

  /// No description provided for @teams_letter_won.
  ///
  /// In en, this message translates to:
  /// **'W'**
  String get teams_letter_won;

  /// No description provided for @teams_letter_draw.
  ///
  /// In en, this message translates to:
  /// **'D'**
  String get teams_letter_draw;

  /// No description provided for @teams_letter_lost.
  ///
  /// In en, this message translates to:
  /// **'L'**
  String get teams_letter_lost;

  /// No description provided for @teams_tips_title.
  ///
  /// In en, this message translates to:
  /// **'Weekly tips'**
  String get teams_tips_title;

  /// No description provided for @teams_rules.
  ///
  /// In en, this message translates to:
  /// **'Every hit is worth the odds of the tip. There is no stake. You see the tips of the others after the kickoff.'**
  String get teams_rules;

  /// No description provided for @teams_tippers.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nobody in the team has tipped yet.} =1{1 member of the team has tipped so far.} other{{count} members of the team have tipped so far.}}'**
  String teams_tippers(int count);

  /// No description provided for @teams_tip_all.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 more game to tip on} other{{count} more games to tip on}}'**
  String teams_tip_all(int count);

  /// No description provided for @teams_others.
  ///
  /// In en, this message translates to:
  /// **'Others'**
  String get teams_others;

  /// No description provided for @teams_members.
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get teams_members;

  /// No description provided for @teams_captain.
  ///
  /// In en, this message translates to:
  /// **'Captain'**
  String get teams_captain;

  /// No description provided for @teams_resting.
  ///
  /// In en, this message translates to:
  /// **'Resting'**
  String get teams_resting;

  /// No description provided for @teams_member_menu.
  ///
  /// In en, this message translates to:
  /// **'Manage {name}'**
  String teams_member_menu(String name);

  /// No description provided for @teams_rename.
  ///
  /// In en, this message translates to:
  /// **'Rename team'**
  String get teams_rename;

  /// No description provided for @teams_leave.
  ///
  /// In en, this message translates to:
  /// **'Leave the team'**
  String get teams_leave;

  /// No description provided for @teams_leave_question.
  ///
  /// In en, this message translates to:
  /// **'Leave the team? You can only come back with a new invite.'**
  String get teams_leave_question;

  /// No description provided for @teams_leave_last_question.
  ///
  /// In en, this message translates to:
  /// **'You are the last member. If you leave, the team ends.'**
  String get teams_leave_last_question;

  /// No description provided for @teams_hand_over.
  ///
  /// In en, this message translates to:
  /// **'Make captain'**
  String get teams_hand_over;

  /// No description provided for @teams_hand_over_question.
  ///
  /// In en, this message translates to:
  /// **'Make {name} the captain instead of you?'**
  String teams_hand_over_question(String name);

  /// No description provided for @teams_remove.
  ///
  /// In en, this message translates to:
  /// **'Remove from the team'**
  String get teams_remove;

  /// No description provided for @teams_remove_question.
  ///
  /// In en, this message translates to:
  /// **'Remove {name} from the team? They can only come back with your invite.'**
  String teams_remove_question(String name);

  /// No description provided for @teams_invite.
  ///
  /// In en, this message translates to:
  /// **'Invite a player'**
  String get teams_invite;

  /// No description provided for @teams_invite_intro.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{The team is full, nobody else can join now.} =1{1 place is left in the team.} other{{count} places are left in the team.}}'**
  String teams_invite_intro(int count);

  /// No description provided for @teams_invite_message.
  ///
  /// In en, this message translates to:
  /// **'Join my team on Tipsterino: {team}! It is free, with no real money. {link}'**
  String teams_invite_message(String team, String link);

  /// No description provided for @teams_invite_one.
  ///
  /// In en, this message translates to:
  /// **'Invite'**
  String get teams_invite_one;

  /// No description provided for @teams_invite_invited.
  ///
  /// In en, this message translates to:
  /// **'Invited'**
  String get teams_invite_invited;

  /// No description provided for @teams_invite_member.
  ///
  /// In en, this message translates to:
  /// **'Member'**
  String get teams_invite_member;

  /// No description provided for @teams_invite_unavailable.
  ///
  /// In en, this message translates to:
  /// **'Can\'t be invited'**
  String get teams_invite_unavailable;

  /// No description provided for @teams_invite_no_friends.
  ///
  /// In en, this message translates to:
  /// **'You have no friends yet. Search for somebody by username!'**
  String get teams_invite_no_friends;

  /// No description provided for @teams_invite_rate_limited.
  ///
  /// In en, this message translates to:
  /// **'You have no invitations left for today. You can invite players again tomorrow.'**
  String get teams_invite_rate_limited;

  /// No description provided for @teams_invite_link_title.
  ///
  /// In en, this message translates to:
  /// **'No account yet?'**
  String get teams_invite_link_title;

  /// No description provided for @teams_invite_link_intro.
  ///
  /// In en, this message translates to:
  /// **'Send them this link. They will be in your team after signing up.'**
  String get teams_invite_link_intro;

  /// No description provided for @teams_invitation.
  ///
  /// In en, this message translates to:
  /// **'{nickname} invited you to their team: {team}'**
  String teams_invitation(String nickname, String team);

  /// No description provided for @teams_invitation_gone.
  ///
  /// In en, this message translates to:
  /// **'This invitation is no longer valid.'**
  String get teams_invitation_gone;

  /// No description provided for @teams_reset_invites.
  ///
  /// In en, this message translates to:
  /// **'Cancel all links sent so far'**
  String get teams_reset_invites;

  /// No description provided for @teams_reset_invites_question.
  ///
  /// In en, this message translates to:
  /// **'Every link sent for the team so far stops working, also those of the other members. Continue?'**
  String get teams_reset_invites_question;

  /// No description provided for @teams_reset_invites_done.
  ///
  /// In en, this message translates to:
  /// **'The old links no longer work, here is a new one.'**
  String get teams_reset_invites_done;

  /// No description provided for @teams_landing_heading.
  ///
  /// In en, this message translates to:
  /// **'{name} invites you to the team {team}'**
  String teams_landing_heading(String name, String team);

  /// No description provided for @teams_landing_size.
  ///
  /// In en, this message translates to:
  /// **'{count} of {max} places are taken.'**
  String teams_landing_size(int count, int max);

  /// No description provided for @teams_landing_guest.
  ///
  /// In en, this message translates to:
  /// **'You will be in the team right after signing up.'**
  String get teams_landing_guest;

  /// No description provided for @teams_join.
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get teams_join;

  /// No description provided for @teams_not_now.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get teams_not_now;

  /// No description provided for @teams_error_name.
  ///
  /// In en, this message translates to:
  /// **'The name must be 3–30 characters long.'**
  String get teams_error_name;

  /// No description provided for @teams_error_in_team.
  ///
  /// In en, this message translates to:
  /// **'You are already in a team. You have to leave it first.'**
  String get teams_error_in_team;

  /// No description provided for @teams_error_full.
  ///
  /// In en, this message translates to:
  /// **'This team is full.'**
  String get teams_error_full;

  /// No description provided for @teams_error_closed.
  ///
  /// In en, this message translates to:
  /// **'The time for tips is over.'**
  String get teams_error_closed;

  /// No description provided for @teams_error_rate_limited.
  ///
  /// In en, this message translates to:
  /// **'Too many tries. Try again later!'**
  String get teams_error_rate_limited;

  /// No description provided for @notice_team_message.
  ///
  /// In en, this message translates to:
  /// **'New message in the team chat.'**
  String get notice_team_message;

  /// No description provided for @teams_rival_challenged.
  ///
  /// In en, this message translates to:
  /// **'{name} challenged your team'**
  String teams_rival_challenged(String name);

  /// No description provided for @teams_rival_size.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 member} other{{count} members}}'**
  String teams_rival_size(int count);

  /// No description provided for @teams_rival_new.
  ///
  /// In en, this message translates to:
  /// **'New team'**
  String get teams_rival_new;

  /// No description provided for @teams_rival_accept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get teams_rival_accept;

  /// No description provided for @teams_rival_gone.
  ///
  /// In en, this message translates to:
  /// **'This challenge is not valid any more.'**
  String get teams_rival_gone;

  /// No description provided for @teams_rival_next.
  ///
  /// In en, this message translates to:
  /// **'Next opponent'**
  String get teams_rival_next;

  /// No description provided for @teams_rival_next_at.
  ///
  /// In en, this message translates to:
  /// **'Tipping opens: {time}'**
  String teams_rival_next_at(String time);

  /// No description provided for @teams_rival_next_soon.
  ///
  /// In en, this message translates to:
  /// **'Tipping opens once the weekend games are known.'**
  String get teams_rival_next_soon;

  /// No description provided for @teams_rival_none.
  ///
  /// In en, this message translates to:
  /// **'None yet. Choose one, or we will find one for you.'**
  String get teams_rival_none;

  /// No description provided for @teams_rival_too_small.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{Your team needs at least {count} members to play another team.}}'**
  String teams_rival_too_small(int count);

  /// No description provided for @teams_rival_list.
  ///
  /// In en, this message translates to:
  /// **'Teams to challenge'**
  String get teams_rival_list;

  /// No description provided for @teams_rival_until.
  ///
  /// In en, this message translates to:
  /// **'You challenge them to the next weekly team match. They can answer until {time}'**
  String teams_rival_until(String time);

  /// No description provided for @teams_rival_until_start.
  ///
  /// In en, this message translates to:
  /// **'You challenge them to the next weekly team match. They can answer until it starts.'**
  String get teams_rival_until_start;

  /// No description provided for @teams_rival_limit.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{You can challenge 1 team at a time.} other{You can challenge {count} teams at a time. The first to accept is your opponent.}}'**
  String teams_rival_limit(int count);

  /// No description provided for @teams_rival_challenge.
  ///
  /// In en, this message translates to:
  /// **'Challenge'**
  String get teams_rival_challenge;

  /// No description provided for @teams_rival_sent.
  ///
  /// In en, this message translates to:
  /// **'Challenged'**
  String get teams_rival_sent;

  /// No description provided for @teams_rival_empty.
  ///
  /// In en, this message translates to:
  /// **'There is no team to challenge right now. If you have no opponent, we will find one for you.'**
  String get teams_rival_empty;

  /// No description provided for @teams_rival_load_error.
  ///
  /// In en, this message translates to:
  /// **'The teams could not be loaded.'**
  String get teams_rival_load_error;

  /// No description provided for @teams_rival_unavailable.
  ///
  /// In en, this message translates to:
  /// **'This team cannot be challenged now.'**
  String get teams_rival_unavailable;

  /// No description provided for @teams_rival_has_opponent.
  ///
  /// In en, this message translates to:
  /// **'Your team already has its next opponent.'**
  String get teams_rival_has_opponent;

  /// No description provided for @teams_rival_full.
  ///
  /// In en, this message translates to:
  /// **'You have reached the limit. Wait until one of the teams answers!'**
  String get teams_rival_full;

  /// No description provided for @teams_rival_listed.
  ///
  /// In en, this message translates to:
  /// **'Other teams can challenge us'**
  String get teams_rival_listed;

  /// No description provided for @teams_rival_listed_hint.
  ///
  /// In en, this message translates to:
  /// **'When off, your team is not on the list of others.'**
  String get teams_rival_listed_hint;

  /// No description provided for @teams_chat_challenge_sent.
  ///
  /// In en, this message translates to:
  /// **'{name} challenged {team}'**
  String teams_chat_challenge_sent(String name, String team);

  /// No description provided for @teams_chat_challenge_received.
  ///
  /// In en, this message translates to:
  /// **'{team} challenged us!'**
  String teams_chat_challenge_received(String team);

  /// No description provided for @teams_chat_challenge_accepted.
  ///
  /// In en, this message translates to:
  /// **'{name} accepted the challenge. Next opponent: {team}'**
  String teams_chat_challenge_accepted(String name, String team);

  /// No description provided for @teams_chat_challenge_declined.
  ///
  /// In en, this message translates to:
  /// **'{name} declined the challenge of {team}'**
  String teams_chat_challenge_declined(String name, String team);

  /// No description provided for @teams_chat_challenge_agreed.
  ///
  /// In en, this message translates to:
  /// **'Our challenge was accepted! Next opponent: {team}'**
  String teams_chat_challenge_agreed(String team);

  /// No description provided for @teams_chat.
  ///
  /// In en, this message translates to:
  /// **'Team chat'**
  String get teams_chat;

  /// No description provided for @teams_chat_load_error.
  ///
  /// In en, this message translates to:
  /// **'The chat could not be loaded.'**
  String get teams_chat_load_error;

  /// No description provided for @teams_chat_empty.
  ///
  /// In en, this message translates to:
  /// **'Talk about your tips here. News of the team match arrives here too. Write the first message!'**
  String get teams_chat_empty;

  /// No description provided for @teams_chat_deleted.
  ///
  /// In en, this message translates to:
  /// **'This message was deleted.'**
  String get teams_chat_deleted;

  /// No description provided for @teams_chat_delete.
  ///
  /// In en, this message translates to:
  /// **'Delete message'**
  String get teams_chat_delete;

  /// No description provided for @teams_chat_delete_question.
  ///
  /// In en, this message translates to:
  /// **'Delete this message? Nobody will see it any more.'**
  String get teams_chat_delete_question;

  /// No description provided for @teams_chat_joined.
  ///
  /// In en, this message translates to:
  /// **'{name} joined the team.'**
  String teams_chat_joined(String name);

  /// No description provided for @teams_chat_left.
  ///
  /// In en, this message translates to:
  /// **'{name} is no longer in the team.'**
  String teams_chat_left(String name);

  /// No description provided for @teams_chat_round.
  ///
  /// In en, this message translates to:
  /// **'New team match! Opponent: {name}'**
  String teams_chat_round(String name);

  /// No description provided for @teams_chat_result.
  ///
  /// In en, this message translates to:
  /// **'The team match is over: {score}. {status}'**
  String teams_chat_result(String score, String status);

  /// No description provided for @teams_chat_fixture.
  ///
  /// In en, this message translates to:
  /// **'Full time: {home} – {away} {score}'**
  String teams_chat_fixture(String home, String away, String score);

  /// No description provided for @teams_chat_fixture_void.
  ///
  /// In en, this message translates to:
  /// **'Not played: {home} – {away}. Nobody gets points for it.'**
  String teams_chat_fixture_void(String home, String away);

  /// No description provided for @teams_chat_hits.
  ///
  /// In en, this message translates to:
  /// **'Tipped it right: {names}'**
  String teams_chat_hits(String names);

  /// No description provided for @teams_chat_no_hits.
  ///
  /// In en, this message translates to:
  /// **'Nobody tipped it right.'**
  String get teams_chat_no_hits;

  /// No description provided for @feed_title.
  ///
  /// In en, this message translates to:
  /// **'Friends\' tips'**
  String get feed_title;

  /// No description provided for @feed_started.
  ///
  /// In en, this message translates to:
  /// **'Started'**
  String get feed_started;

  /// No description provided for @feed_finished.
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get feed_finished;

  /// No description provided for @feed_friends_tipped.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 friend has tipped.} other{{count} friends have tipped.}}'**
  String feed_friends_tipped(int count);

  /// No description provided for @feed_hidden_info.
  ///
  /// In en, this message translates to:
  /// **'The tips turn over at kickoff.'**
  String get feed_hidden_info;

  /// No description provided for @feed_my_tip.
  ///
  /// In en, this message translates to:
  /// **'Your tip: {tip}'**
  String feed_my_tip(String tip);

  /// No description provided for @feed_tip.
  ///
  /// In en, this message translates to:
  /// **'Tip now'**
  String get feed_tip;

  /// No description provided for @feed_result.
  ///
  /// In en, this message translates to:
  /// **'This was the result'**
  String get feed_result;

  /// No description provided for @feed_hit.
  ///
  /// In en, this message translates to:
  /// **'You got it right!'**
  String get feed_hit;

  /// No description provided for @feed_missed.
  ///
  /// In en, this message translates to:
  /// **'Not this time.'**
  String get feed_missed;

  /// No description provided for @feed_hit_share.
  ///
  /// In en, this message translates to:
  /// **'You got it right, like {percent}% of the players.'**
  String feed_hit_share(int percent);

  /// No description provided for @feed_missed_share.
  ///
  /// In en, this message translates to:
  /// **'Not this time. {percent}% of the players got it right.'**
  String feed_missed_share(int percent);

  /// No description provided for @feed_only_me.
  ///
  /// In en, this message translates to:
  /// **'Only you got it right!'**
  String get feed_only_me;

  /// No description provided for @feed_nobody.
  ///
  /// In en, this message translates to:
  /// **'Nobody got it right.'**
  String get feed_nobody;

  /// No description provided for @feed_everybody.
  ///
  /// In en, this message translates to:
  /// **'Everybody got it right!'**
  String get feed_everybody;

  /// No description provided for @feed_more_people.
  ///
  /// In en, this message translates to:
  /// **'{count} more'**
  String feed_more_people(int count);

  /// No description provided for @feed_empty.
  ///
  /// In en, this message translates to:
  /// **'Matches that you or your friends tipped on appear here.'**
  String get feed_empty;

  /// No description provided for @feed_load_error.
  ///
  /// In en, this message translates to:
  /// **'The tips could not be loaded.'**
  String get feed_load_error;

  /// No description provided for @feed_shared_info.
  ///
  /// In en, this message translates to:
  /// **'After kickoff your friends see your tips too. You can turn this off in the settings.'**
  String get feed_shared_info;

  /// No description provided for @feed_invite_title.
  ///
  /// In en, this message translates to:
  /// **'Curious who tipped what?'**
  String get feed_invite_title;

  /// No description provided for @feed_invite_text.
  ///
  /// In en, this message translates to:
  /// **'Find or invite your first friend, and you will see their tips here.'**
  String get feed_invite_text;

  /// No description provided for @feed_reaction_clap.
  ///
  /// In en, this message translates to:
  /// **'Applause'**
  String get feed_reaction_clap;

  /// No description provided for @feed_reaction_sweat.
  ///
  /// In en, this message translates to:
  /// **'That was close'**
  String get feed_reaction_sweat;

  /// No description provided for @feed_reaction_fire.
  ///
  /// In en, this message translates to:
  /// **'On fire'**
  String get feed_reaction_fire;

  /// No description provided for @feed_reaction_shock.
  ///
  /// In en, this message translates to:
  /// **'Unbelievable'**
  String get feed_reaction_shock;

  /// No description provided for @feed_reaction_gone.
  ///
  /// In en, this message translates to:
  /// **'This tip is no longer visible.'**
  String get feed_reaction_gone;

  /// No description provided for @feed_reaction_error.
  ///
  /// In en, this message translates to:
  /// **'The reaction could not be sent.'**
  String get feed_reaction_error;

  /// No description provided for @settings_push.
  ///
  /// In en, this message translates to:
  /// **'Notifications while the page is closed'**
  String get settings_push;

  /// No description provided for @settings_push_info.
  ///
  /// In en, this message translates to:
  /// **'About messages, friend requests, challenges and your team. Only on this device, switch it off at any time.'**
  String get settings_push_info;

  /// No description provided for @settings_push_install.
  ///
  /// In en, this message translates to:
  /// **'On an iPhone, first add the page to your home screen. Opened from there, you can switch it on.'**
  String get settings_push_install;

  /// No description provided for @settings_push_blocked.
  ///
  /// In en, this message translates to:
  /// **'You have blocked the notifications of this page in your browser. Allow them there, then reload the page.'**
  String get settings_push_blocked;

  /// No description provided for @settings_push_tickets.
  ///
  /// In en, this message translates to:
  /// **'When a ticket of mine is settled'**
  String get settings_push_tickets;

  /// No description provided for @settings_push_tickets_info.
  ///
  /// In en, this message translates to:
  /// **'Without any amount in it.'**
  String get settings_push_tickets_info;

  /// No description provided for @settings_push_reminders.
  ///
  /// In en, this message translates to:
  /// **'Reminder to tip'**
  String get settings_push_reminders;

  /// No description provided for @settings_push_reminders_info.
  ///
  /// In en, this message translates to:
  /// **'When a weekly round or the question of the day closes soon and you have not tipped. At most one a day.'**
  String get settings_push_reminders_info;

  /// No description provided for @admin_tab_visits.
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get admin_tab_visits;

  /// No description provided for @admin_visits_off.
  ///
  /// In en, this message translates to:
  /// **'Visits are not collected now, so returning players cannot be shown.'**
  String get admin_visits_off;

  /// No description provided for @admin_visits_active.
  ///
  /// In en, this message translates to:
  /// **'Players here in the last 7 days: {count}'**
  String admin_visits_active(int count);

  /// No description provided for @admin_visits_games.
  ///
  /// In en, this message translates to:
  /// **'Players of the last 7 days by game'**
  String get admin_visits_games;

  /// No description provided for @admin_visits_game.
  ///
  /// In en, this message translates to:
  /// **'{code, select, ticket{Ticket} challenge{Challenge} daily_question{Question of the day} machine{Beat the machine} team_match{Team match} other{Other}}'**
  String admin_visits_game(String code);

  /// No description provided for @admin_visits_returns.
  ///
  /// In en, this message translates to:
  /// **'Returning players'**
  String get admin_visits_returns;

  /// No description provided for @admin_visits_returns_info.
  ///
  /// In en, this message translates to:
  /// **'By the week of registration: on the next day, on days 7–13 and on days 28–34. A dash means that those days are not over yet.'**
  String get admin_visits_returns_info;

  /// No description provided for @admin_visits_week.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get admin_visits_week;

  /// No description provided for @admin_visits_registered.
  ///
  /// In en, this message translates to:
  /// **'Registered'**
  String get admin_visits_registered;

  /// No description provided for @admin_visits_next_day.
  ///
  /// In en, this message translates to:
  /// **'Next day'**
  String get admin_visits_next_day;

  /// No description provided for @admin_visits_week_after.
  ///
  /// In en, this message translates to:
  /// **'A week later'**
  String get admin_visits_week_after;

  /// No description provided for @admin_visits_month.
  ///
  /// In en, this message translates to:
  /// **'A month later'**
  String get admin_visits_month;

  /// No description provided for @settings_tips_shared.
  ///
  /// In en, this message translates to:
  /// **'Friends see my tips'**
  String get settings_tips_shared;

  /// No description provided for @settings_tips_shared_info.
  ///
  /// In en, this message translates to:
  /// **'Only after kickoff. They do not see your stake or winnings.'**
  String get settings_tips_shared_info;

  /// No description provided for @event_reactions_title.
  ///
  /// In en, this message translates to:
  /// **'Reactions to your tips'**
  String get event_reactions_title;

  /// No description provided for @event_reactions_body.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{You got 1 reaction from your friends.} other{You got {count} reactions from your friends.}}'**
  String event_reactions_body(int count);

  /// No description provided for @look_buttons.
  ///
  /// In en, this message translates to:
  /// **'Button football'**
  String get look_buttons;

  /// No description provided for @look_comic.
  ///
  /// In en, this message translates to:
  /// **'Comic book'**
  String get look_comic;

  /// No description provided for @look_arcade.
  ///
  /// In en, this message translates to:
  /// **'Arcade'**
  String get look_arcade;

  /// No description provided for @look_calm.
  ///
  /// In en, this message translates to:
  /// **'Calm'**
  String get look_calm;

  /// No description provided for @avatar_buttons_fox.
  ///
  /// In en, this message translates to:
  /// **'Star button'**
  String get avatar_buttons_fox;

  /// No description provided for @avatar_buttons_bear.
  ///
  /// In en, this message translates to:
  /// **'Striped button'**
  String get avatar_buttons_bear;

  /// No description provided for @avatar_buttons_owl.
  ///
  /// In en, this message translates to:
  /// **'Sun button'**
  String get avatar_buttons_owl;

  /// No description provided for @avatar_buttons_frog.
  ///
  /// In en, this message translates to:
  /// **'Clover button'**
  String get avatar_buttons_frog;

  /// No description provided for @avatar_buttons_bunny.
  ///
  /// In en, this message translates to:
  /// **'Heart button'**
  String get avatar_buttons_bunny;

  /// No description provided for @avatar_buttons_cat.
  ///
  /// In en, this message translates to:
  /// **'Lightning button'**
  String get avatar_buttons_cat;

  /// No description provided for @avatar_comic_fox.
  ///
  /// In en, this message translates to:
  /// **'Flame'**
  String get avatar_comic_fox;

  /// No description provided for @avatar_comic_bear.
  ///
  /// In en, this message translates to:
  /// **'Armour'**
  String get avatar_comic_bear;

  /// No description provided for @avatar_comic_owl.
  ///
  /// In en, this message translates to:
  /// **'Lightning'**
  String get avatar_comic_owl;

  /// No description provided for @avatar_comic_frog.
  ///
  /// In en, this message translates to:
  /// **'Venom'**
  String get avatar_comic_frog;

  /// No description provided for @avatar_comic_bunny.
  ///
  /// In en, this message translates to:
  /// **'Star'**
  String get avatar_comic_bunny;

  /// No description provided for @avatar_comic_cat.
  ///
  /// In en, this message translates to:
  /// **'Shadow'**
  String get avatar_comic_cat;

  /// No description provided for @avatar_arcade_fox.
  ///
  /// In en, this message translates to:
  /// **'Robot'**
  String get avatar_arcade_fox;

  /// No description provided for @avatar_arcade_bear.
  ///
  /// In en, this message translates to:
  /// **'Knight'**
  String get avatar_arcade_bear;

  /// No description provided for @avatar_arcade_owl.
  ///
  /// In en, this message translates to:
  /// **'Ghost'**
  String get avatar_arcade_owl;

  /// No description provided for @avatar_arcade_frog.
  ///
  /// In en, this message translates to:
  /// **'Alien'**
  String get avatar_arcade_frog;

  /// No description provided for @avatar_arcade_bunny.
  ///
  /// In en, this message translates to:
  /// **'Wizard'**
  String get avatar_arcade_bunny;

  /// No description provided for @avatar_arcade_cat.
  ///
  /// In en, this message translates to:
  /// **'Dragon'**
  String get avatar_arcade_cat;

  /// No description provided for @avatar_calm_fox.
  ///
  /// In en, this message translates to:
  /// **'Whistle'**
  String get avatar_calm_fox;

  /// No description provided for @avatar_calm_bear.
  ///
  /// In en, this message translates to:
  /// **'Trophy'**
  String get avatar_calm_bear;

  /// No description provided for @avatar_calm_owl.
  ///
  /// In en, this message translates to:
  /// **'Ball'**
  String get avatar_calm_owl;

  /// No description provided for @avatar_calm_frog.
  ///
  /// In en, this message translates to:
  /// **'Pitch'**
  String get avatar_calm_frog;

  /// No description provided for @avatar_calm_bunny.
  ///
  /// In en, this message translates to:
  /// **'Flag'**
  String get avatar_calm_bunny;

  /// No description provided for @avatar_calm_cat.
  ///
  /// In en, this message translates to:
  /// **'Card'**
  String get avatar_calm_cat;

  /// No description provided for @league_table.
  ///
  /// In en, this message translates to:
  /// **'Table'**
  String get league_table;

  /// No description provided for @league_scorers.
  ///
  /// In en, this message translates to:
  /// **'Top scorers'**
  String get league_scorers;

  /// No description provided for @league_load_error.
  ///
  /// In en, this message translates to:
  /// **'Could not load the table.'**
  String get league_load_error;

  /// No description provided for @league_empty.
  ///
  /// In en, this message translates to:
  /// **'This league has no table yet.'**
  String get league_empty;

  /// No description provided for @league_scorers_empty.
  ///
  /// In en, this message translates to:
  /// **'Nobody has scored this season yet.'**
  String get league_scorers_empty;

  /// No description provided for @league_club.
  ///
  /// In en, this message translates to:
  /// **'Club'**
  String get league_club;

  /// No description provided for @league_played.
  ///
  /// In en, this message translates to:
  /// **'P'**
  String get league_played;

  /// No description provided for @league_won.
  ///
  /// In en, this message translates to:
  /// **'W'**
  String get league_won;

  /// No description provided for @league_drawn.
  ///
  /// In en, this message translates to:
  /// **'D'**
  String get league_drawn;

  /// No description provided for @league_lost.
  ///
  /// In en, this message translates to:
  /// **'L'**
  String get league_lost;

  /// No description provided for @league_goals.
  ///
  /// In en, this message translates to:
  /// **'Goals'**
  String get league_goals;

  /// No description provided for @league_goal_difference.
  ///
  /// In en, this message translates to:
  /// **'GD'**
  String get league_goal_difference;

  /// No description provided for @league_points.
  ///
  /// In en, this message translates to:
  /// **'Pts'**
  String get league_points;

  /// No description provided for @league_legend.
  ///
  /// In en, this message translates to:
  /// **'P: played, GD: goal difference, Pts: points'**
  String get league_legend;

  /// No description provided for @league_legend_wide.
  ///
  /// In en, this message translates to:
  /// **'P: played, W: won, D: drawn, L: lost, GD: goal difference, Pts: points'**
  String get league_legend_wide;

  /// No description provided for @league_zone_promotion.
  ///
  /// In en, this message translates to:
  /// **'Promotion or international cup'**
  String get league_zone_promotion;

  /// No description provided for @league_zone_relegation.
  ///
  /// In en, this message translates to:
  /// **'Relegation'**
  String get league_zone_relegation;

  /// No description provided for @league_updated.
  ///
  /// In en, this message translates to:
  /// **'Updated: {time}'**
  String league_updated(String time);

  /// No description provided for @league_scorer_goals.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 goal} other{{count} goals}}'**
  String league_scorer_goals(int count);

  /// No description provided for @league_scorer_detail.
  ///
  /// In en, this message translates to:
  /// **'{club} · {assists, plural, =1{1 assist} other{{assists} assists}}'**
  String league_scorer_detail(String club, int assists);

  /// No description provided for @match_title.
  ///
  /// In en, this message translates to:
  /// **'Match'**
  String get match_title;

  /// No description provided for @match_open.
  ///
  /// In en, this message translates to:
  /// **'Match page'**
  String get match_open;

  /// No description provided for @match_load_error.
  ///
  /// In en, this message translates to:
  /// **'Could not load the match.'**
  String get match_load_error;

  /// No description provided for @match_not_found.
  ///
  /// In en, this message translates to:
  /// **'This match was not found.'**
  String get match_not_found;

  /// No description provided for @match_halftime.
  ///
  /// In en, this message translates to:
  /// **'Half-time: {score}'**
  String match_halftime(String score);

  /// No description provided for @match_regular_time.
  ///
  /// In en, this message translates to:
  /// **'The score is for regular time.'**
  String get match_regular_time;

  /// No description provided for @match_status_finished.
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get match_status_finished;

  /// No description provided for @match_status_postponed.
  ///
  /// In en, this message translates to:
  /// **'Postponed'**
  String get match_status_postponed;

  /// No description provided for @match_status_cancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled or abandoned'**
  String get match_status_cancelled;

  /// No description provided for @match_status_under_way.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the result'**
  String get match_status_under_way;

  /// No description provided for @match_events.
  ///
  /// In en, this message translates to:
  /// **'Events'**
  String get match_events;

  /// No description provided for @match_event_goal.
  ///
  /// In en, this message translates to:
  /// **'Goal'**
  String get match_event_goal;

  /// No description provided for @match_event_own_goal.
  ///
  /// In en, this message translates to:
  /// **'Own goal'**
  String get match_event_own_goal;

  /// No description provided for @match_event_penalty.
  ///
  /// In en, this message translates to:
  /// **'Penalty'**
  String get match_event_penalty;

  /// No description provided for @match_event_missed_penalty.
  ///
  /// In en, this message translates to:
  /// **'Missed penalty'**
  String get match_event_missed_penalty;

  /// No description provided for @match_event_yellow.
  ///
  /// In en, this message translates to:
  /// **'Yellow card'**
  String get match_event_yellow;

  /// No description provided for @match_event_red.
  ///
  /// In en, this message translates to:
  /// **'Red card'**
  String get match_event_red;

  /// No description provided for @match_event_substitution.
  ///
  /// In en, this message translates to:
  /// **'Substitution'**
  String get match_event_substitution;

  /// No description provided for @match_event_assist.
  ///
  /// In en, this message translates to:
  /// **'Assist: {player}'**
  String match_event_assist(String player);

  /// No description provided for @match_statistics.
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get match_statistics;

  /// No description provided for @match_stat_possession.
  ///
  /// In en, this message translates to:
  /// **'Possession'**
  String get match_stat_possession;

  /// No description provided for @match_stat_expected_goals.
  ///
  /// In en, this message translates to:
  /// **'Expected goals (xG)'**
  String get match_stat_expected_goals;

  /// No description provided for @match_stat_shots.
  ///
  /// In en, this message translates to:
  /// **'Shots'**
  String get match_stat_shots;

  /// No description provided for @match_stat_shots_on.
  ///
  /// In en, this message translates to:
  /// **'Shots on target'**
  String get match_stat_shots_on;

  /// No description provided for @match_stat_corners.
  ///
  /// In en, this message translates to:
  /// **'Corners'**
  String get match_stat_corners;

  /// No description provided for @match_stat_fouls.
  ///
  /// In en, this message translates to:
  /// **'Fouls'**
  String get match_stat_fouls;

  /// No description provided for @match_stat_offsides.
  ///
  /// In en, this message translates to:
  /// **'Offsides'**
  String get match_stat_offsides;

  /// No description provided for @match_stat_saves.
  ///
  /// In en, this message translates to:
  /// **'Saves'**
  String get match_stat_saves;

  /// No description provided for @match_places.
  ///
  /// In en, this message translates to:
  /// **'League position'**
  String get match_places;

  /// No description provided for @match_place.
  ///
  /// In en, this message translates to:
  /// **'No. {rank} · {points, plural, =1{1 point} other{{points} points}}'**
  String match_place(int rank, int points);

  /// No description provided for @match_absences.
  ///
  /// In en, this message translates to:
  /// **'Absences'**
  String get match_absences;

  /// No description provided for @match_absences_none.
  ///
  /// In en, this message translates to:
  /// **'No known absences'**
  String get match_absences_none;

  /// No description provided for @match_absence_out.
  ///
  /// In en, this message translates to:
  /// **'Out'**
  String get match_absence_out;

  /// No description provided for @match_absence_doubtful.
  ///
  /// In en, this message translates to:
  /// **'Doubtful'**
  String get match_absence_doubtful;

  /// No description provided for @match_absence_suspended.
  ///
  /// In en, this message translates to:
  /// **'Suspended'**
  String get match_absence_suspended;

  /// No description provided for @match_lineups.
  ///
  /// In en, this message translates to:
  /// **'Lineups'**
  String get match_lineups;

  /// No description provided for @match_lineups_later.
  ///
  /// In en, this message translates to:
  /// **'The lineups usually appear in the hour before kickoff.'**
  String get match_lineups_later;

  /// No description provided for @match_substitutes.
  ///
  /// In en, this message translates to:
  /// **'Substitutes'**
  String get match_substitutes;

  /// No description provided for @match_coach.
  ///
  /// In en, this message translates to:
  /// **'Coach: {name}'**
  String match_coach(String name);

  /// No description provided for @match_venue.
  ///
  /// In en, this message translates to:
  /// **'Stadium: {name}'**
  String match_venue(String name);

  /// No description provided for @match_referee.
  ///
  /// In en, this message translates to:
  /// **'Referee: {name}'**
  String match_referee(String name);

  /// No description provided for @question_title.
  ///
  /// In en, this message translates to:
  /// **'Question of the day'**
  String get question_title;

  /// No description provided for @question_moved.
  ///
  /// In en, this message translates to:
  /// **'Your answer is in. You can still change it further down until kick-off.'**
  String get question_moved;

  /// No description provided for @question_none.
  ///
  /// In en, this message translates to:
  /// **'No question yet today.'**
  String get question_none;

  /// No description provided for @question_first_half_goal.
  ///
  /// In en, this message translates to:
  /// **'Will there be a goal in the first half?'**
  String get question_first_half_goal;

  /// No description provided for @question_both_score.
  ///
  /// In en, this message translates to:
  /// **'Will both teams score?'**
  String get question_both_score;

  /// No description provided for @question_three_goals.
  ///
  /// In en, this message translates to:
  /// **'Will there be at least three goals?'**
  String get question_three_goals;

  /// No description provided for @question_more_shots_on.
  ///
  /// In en, this message translates to:
  /// **'Which team will have more shots on target?'**
  String get question_more_shots_on;

  /// No description provided for @question_more_corners.
  ///
  /// In en, this message translates to:
  /// **'Which team will have more corners?'**
  String get question_more_corners;

  /// No description provided for @question_ten_corners.
  ///
  /// In en, this message translates to:
  /// **'Will there be at least ten corners?'**
  String get question_ten_corners;

  /// No description provided for @question_yes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get question_yes;

  /// No description provided for @question_no.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get question_no;

  /// No description provided for @question_equal.
  ///
  /// In en, this message translates to:
  /// **'Equal'**
  String get question_equal;

  /// No description provided for @question_reward.
  ///
  /// In en, this message translates to:
  /// **'A right answer is worth {xp} XP.'**
  String question_reward(int xp);

  /// No description provided for @question_can_change.
  ///
  /// In en, this message translates to:
  /// **'You can change your answer until kickoff.'**
  String get question_can_change;

  /// No description provided for @question_waiting.
  ///
  /// In en, this message translates to:
  /// **'The answer comes after the match.'**
  String get question_waiting;

  /// No description provided for @question_right.
  ///
  /// In en, this message translates to:
  /// **'You got it right! +{xp} XP'**
  String question_right(int xp);

  /// No description provided for @question_wrong.
  ///
  /// In en, this message translates to:
  /// **'Not this time. The right answer: {answer}'**
  String question_wrong(String answer);

  /// No description provided for @question_correct_answer.
  ///
  /// In en, this message translates to:
  /// **'The right answer: {answer}'**
  String question_correct_answer(String answer);

  /// No description provided for @question_void.
  ///
  /// In en, this message translates to:
  /// **'This question does not count, because the match gave no result.'**
  String get question_void;

  /// No description provided for @question_previous.
  ///
  /// In en, this message translates to:
  /// **'Last time: {question} {result}'**
  String question_previous(String question, String result);

  /// No description provided for @question_streak.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 right answer} other{{count} right answers in a row}}'**
  String question_streak(int count);

  /// No description provided for @question_friends.
  ///
  /// In en, this message translates to:
  /// **'Streaks of your friends'**
  String get question_friends;

  /// No description provided for @question_friend_streak.
  ///
  /// In en, this message translates to:
  /// **'{name}: {count}'**
  String question_friend_streak(String name, int count);

  /// No description provided for @question_closed.
  ///
  /// In en, this message translates to:
  /// **'This question has closed in the meantime.'**
  String get question_closed;

  /// No description provided for @question_over_today.
  ///
  /// In en, this message translates to:
  /// **'Today\'s question is closed. A new one comes tomorrow.'**
  String get question_over_today;

  /// No description provided for @question_send_error.
  ///
  /// In en, this message translates to:
  /// **'Could not send your answer.'**
  String get question_send_error;

  /// No description provided for @badges_title.
  ///
  /// In en, this message translates to:
  /// **'Badges'**
  String get badges_title;

  /// No description provided for @badges_load_error.
  ///
  /// In en, this message translates to:
  /// **'Could not load the badges.'**
  String get badges_load_error;

  /// No description provided for @badges_progress.
  ///
  /// In en, this message translates to:
  /// **'{progress}/{threshold}'**
  String badges_progress(int progress, int threshold);

  /// No description provided for @badges_earned_at.
  ///
  /// In en, this message translates to:
  /// **'Earned: {time}'**
  String badges_earned_at(String time);

  /// No description provided for @badges_xp.
  ///
  /// In en, this message translates to:
  /// **'+{xp} XP'**
  String badges_xp(int xp);

  /// No description provided for @badge_first_hit.
  ///
  /// In en, this message translates to:
  /// **'First hit'**
  String get badge_first_hit;

  /// No description provided for @badge_hits_25.
  ///
  /// In en, this message translates to:
  /// **'Good eye'**
  String get badge_hits_25;

  /// No description provided for @badge_hits_100.
  ///
  /// In en, this message translates to:
  /// **'Sharpshooter'**
  String get badge_hits_100;

  /// No description provided for @badge_long_odds.
  ///
  /// In en, this message translates to:
  /// **'Bold pick'**
  String get badge_long_odds;

  /// No description provided for @badge_goal_feast.
  ///
  /// In en, this message translates to:
  /// **'Goal feast'**
  String get badge_goal_feast;

  /// No description provided for @badge_comeback.
  ///
  /// In en, this message translates to:
  /// **'Big comeback'**
  String get badge_comeback;

  /// No description provided for @badge_tasks_10.
  ///
  /// In en, this message translates to:
  /// **'Busy bee'**
  String get badge_tasks_10;

  /// No description provided for @badge_tasks_50.
  ///
  /// In en, this message translates to:
  /// **'Persistent'**
  String get badge_tasks_50;

  /// No description provided for @badge_streak_3.
  ///
  /// In en, this message translates to:
  /// **'Warming up'**
  String get badge_streak_3;

  /// No description provided for @badge_streak_7.
  ///
  /// In en, this message translates to:
  /// **'On a roll'**
  String get badge_streak_7;

  /// No description provided for @badge_streak_15.
  ///
  /// In en, this message translates to:
  /// **'Unstoppable'**
  String get badge_streak_15;

  /// No description provided for @badge_challenge_wins_5.
  ///
  /// In en, this message translates to:
  /// **'Duel hero'**
  String get badge_challenge_wins_5;

  /// No description provided for @badge_hits_description.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Get a match right.} other{Get {count} matches right.}}'**
  String badge_hits_description(int count);

  /// No description provided for @badge_long_odds_description.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Get a match right at odds of 3 or more.} other{Get {count} matches right at odds of 3 or more.}}'**
  String badge_long_odds_description(int count);

  /// No description provided for @badge_goal_feast_description.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Get a match with at least four goals right.} other{Get {count} matches with at least four goals right.}}'**
  String badge_goal_feast_description(int count);

  /// No description provided for @badge_comeback_description.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Get a match right that the half-time leader does not win.} other{Get {count} matches right that the half-time leader does not win.}}'**
  String badge_comeback_description(int count);

  /// No description provided for @badge_tasks_description.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Complete a task.} other{Complete {count} tasks.}}'**
  String badge_tasks_description(int count);

  /// No description provided for @badge_streak_description.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Get a daily question right.} other{Get {count} daily questions right in a row.}}'**
  String badge_streak_description(int count);

  /// No description provided for @badge_challenge_wins_description.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Win a challenge.} other{Win {count} challenges.}}'**
  String badge_challenge_wins_description(int count);

  /// No description provided for @event_badge_title.
  ///
  /// In en, this message translates to:
  /// **'New badge'**
  String get event_badge_title;

  /// No description provided for @event_badge_body.
  ///
  /// In en, this message translates to:
  /// **'{name} (+{xp} XP)'**
  String event_badge_body(String name, int xp);

  /// No description provided for @machine_title.
  ///
  /// In en, this message translates to:
  /// **'Beat the machine'**
  String get machine_title;

  /// No description provided for @machine_name.
  ///
  /// In en, this message translates to:
  /// **'The machine'**
  String get machine_name;

  /// No description provided for @machine_versus.
  ///
  /// In en, this message translates to:
  /// **'You vs Machine'**
  String get machine_versus;

  /// No description provided for @machine_none.
  ///
  /// In en, this message translates to:
  /// **'No round this week yet. Check back after Tuesday!'**
  String get machine_none;

  /// No description provided for @machine_load_error.
  ///
  /// In en, this message translates to:
  /// **'Could not load the round.'**
  String get machine_load_error;

  /// No description provided for @machine_error_closed.
  ///
  /// In en, this message translates to:
  /// **'This round has closed, tips are no longer accepted.'**
  String get machine_error_closed;

  /// No description provided for @machine_rules.
  ///
  /// In en, this message translates to:
  /// **'Every hit is worth the odds of the tip. The machine tips from a forecast, and you see its tip only after kickoff. No TippCoins needed.'**
  String get machine_rules;

  /// No description provided for @machine_status_won_xp.
  ///
  /// In en, this message translates to:
  /// **'You won against the machine! +{xp} XP'**
  String machine_status_won_xp(int xp);

  /// No description provided for @machine_status_won.
  ///
  /// In en, this message translates to:
  /// **'You won against the machine!'**
  String get machine_status_won;

  /// No description provided for @machine_status_draw.
  ///
  /// In en, this message translates to:
  /// **'Draw against the machine'**
  String get machine_status_draw;

  /// No description provided for @machine_status_lost.
  ///
  /// In en, this message translates to:
  /// **'You lost against the machine'**
  String get machine_status_lost;

  /// No description provided for @machine_status_missed.
  ///
  /// In en, this message translates to:
  /// **'You did not tip in this round.'**
  String get machine_status_missed;

  /// No description provided for @machine_record.
  ///
  /// In en, this message translates to:
  /// **'Against the machine: {won} won, {draw} drawn, {lost} lost'**
  String machine_record(int won, int draw, int lost);

  /// No description provided for @play_machine_any_time.
  ///
  /// In en, this message translates to:
  /// **'On matches you pick, without TippCoins.'**
  String get play_machine_any_time;

  /// No description provided for @machine_games_title.
  ///
  /// In en, this message translates to:
  /// **'Your own matches against the machine'**
  String get machine_games_title;

  /// No description provided for @machine_games_hint.
  ///
  /// In en, this message translates to:
  /// **'Pick the matches yourself and play the machine!'**
  String get machine_games_hint;

  /// No description provided for @machine_choose.
  ///
  /// In en, this message translates to:
  /// **'Pick {min}–{max} matches and tip on them. The machine tips on the same ones.'**
  String machine_choose(int min, int max);

  /// No description provided for @machine_choose_any.
  ///
  /// In en, this message translates to:
  /// **'Pick matches and tip on them. The machine tips on the same ones.'**
  String get machine_choose_any;

  /// No description provided for @machine_start.
  ///
  /// In en, this message translates to:
  /// **'Start the game'**
  String get machine_start;

  /// No description provided for @machine_games_used.
  ///
  /// In en, this message translates to:
  /// **'You have played the machine today. Take it on again tomorrow!'**
  String get machine_games_used;

  /// No description provided for @machine_games_limit.
  ///
  /// In en, this message translates to:
  /// **'{limit, plural, =1{You can start 1 game a day.} other{You can start {limit} games a day.}}'**
  String machine_games_limit(int limit);

  /// No description provided for @machine_game_rules_win.
  ///
  /// In en, this message translates to:
  /// **'The first win of the day is worth {xp} XP.'**
  String machine_game_rules_win(int xp);

  /// No description provided for @machine_game_not_found.
  ///
  /// In en, this message translates to:
  /// **'This game is no longer available.'**
  String get machine_game_not_found;

  /// No description provided for @machine_error_limit.
  ///
  /// In en, this message translates to:
  /// **'You can start at most {limit} games a day against the machine.'**
  String machine_error_limit(int limit);

  /// No description provided for @event_machine_body.
  ///
  /// In en, this message translates to:
  /// **'{code, select, won{You beat the machine! +{xp} XP} lost{The machine won this time.} draw{It was a draw.} other{The round is over.}}'**
  String event_machine_body(String code, String xp);

  /// No description provided for @match_questions_title.
  ///
  /// In en, this message translates to:
  /// **'Match questions'**
  String get match_questions_title;

  /// No description provided for @match_questions_hint.
  ///
  /// In en, this message translates to:
  /// **'Your answer is saved at once. It only counts if you tip on the matches too.'**
  String get match_questions_hint;

  /// No description provided for @match_questions_points.
  ///
  /// In en, this message translates to:
  /// **'A right answer is worth {points} points.'**
  String match_questions_points(String points);

  /// No description provided for @match_questions_right.
  ///
  /// In en, this message translates to:
  /// **'You got it right! +{points} points'**
  String match_questions_right(String points);

  /// No description provided for @auth_error_suspended.
  ///
  /// In en, this message translates to:
  /// **'Your account is suspended. We emailed you the reason, and you can reply to that email.'**
  String get auth_error_suspended;

  /// No description provided for @admin_title.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get admin_title;

  /// No description provided for @admin_tab_reports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get admin_tab_reports;

  /// No description provided for @admin_tab_users.
  ///
  /// In en, this message translates to:
  /// **'Users'**
  String get admin_tab_users;

  /// No description provided for @admin_tab_decisions.
  ///
  /// In en, this message translates to:
  /// **'Decisions'**
  String get admin_tab_decisions;

  /// No description provided for @admin_tab_settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get admin_tab_settings;

  /// No description provided for @admin_refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get admin_refresh;

  /// No description provided for @admin_reports_open.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get admin_reports_open;

  /// No description provided for @admin_reports_closed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get admin_reports_closed;

  /// No description provided for @admin_reports_none.
  ///
  /// In en, this message translates to:
  /// **'There are no open reports.'**
  String get admin_reports_none;

  /// No description provided for @admin_reports_none_closed.
  ///
  /// In en, this message translates to:
  /// **'There are no closed reports yet.'**
  String get admin_reports_none_closed;

  /// No description provided for @admin_target_message.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get admin_target_message;

  /// No description provided for @admin_target_profile.
  ///
  /// In en, this message translates to:
  /// **'Nickname'**
  String get admin_target_profile;

  /// No description provided for @admin_target_team_message.
  ///
  /// In en, this message translates to:
  /// **'Team chat'**
  String get admin_target_team_message;

  /// No description provided for @admin_target_team.
  ///
  /// In en, this message translates to:
  /// **'Team name'**
  String get admin_target_team;

  /// No description provided for @admin_earlier_decisions.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 earlier decision about this user} other{{count} earlier decisions about this user}}'**
  String admin_earlier_decisions(int count);

  /// No description provided for @admin_reported_user.
  ///
  /// In en, this message translates to:
  /// **'Reported: {nickname}'**
  String admin_reported_user(String nickname);

  /// No description provided for @admin_decide.
  ///
  /// In en, this message translates to:
  /// **'Take action'**
  String get admin_decide;

  /// No description provided for @admin_dismiss.
  ///
  /// In en, this message translates to:
  /// **'No action needed'**
  String get admin_dismiss;

  /// No description provided for @admin_report_dismissed.
  ///
  /// In en, this message translates to:
  /// **'Report closed'**
  String get admin_report_dismissed;

  /// No description provided for @admin_resolution_dismissed.
  ///
  /// In en, this message translates to:
  /// **'Closed without action'**
  String get admin_resolution_dismissed;

  /// No description provided for @admin_resolution_actioned.
  ///
  /// In en, this message translates to:
  /// **'Closed with action'**
  String get admin_resolution_actioned;

  /// No description provided for @admin_decision_title.
  ///
  /// In en, this message translates to:
  /// **'Take action: {nickname}'**
  String admin_decision_title(String nickname);

  /// No description provided for @admin_decision_submit.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get admin_decision_submit;

  /// No description provided for @admin_decision_done.
  ///
  /// In en, this message translates to:
  /// **'Done. The email to the user is waiting on the Decisions tab.'**
  String get admin_decision_done;

  /// No description provided for @admin_decision_none.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one measure.'**
  String get admin_decision_none;

  /// No description provided for @admin_decision_name_missing.
  ///
  /// In en, this message translates to:
  /// **'Enter the new name.'**
  String get admin_decision_name_missing;

  /// No description provided for @admin_action_remove_content.
  ///
  /// In en, this message translates to:
  /// **'Delete the message'**
  String get admin_action_remove_content;

  /// No description provided for @admin_action_rename_user.
  ///
  /// In en, this message translates to:
  /// **'Replace the nickname'**
  String get admin_action_rename_user;

  /// No description provided for @admin_action_rename_team.
  ///
  /// In en, this message translates to:
  /// **'Replace the team name'**
  String get admin_action_rename_team;

  /// No description provided for @admin_new_name.
  ///
  /// In en, this message translates to:
  /// **'New name'**
  String get admin_new_name;

  /// No description provided for @admin_new_name_rules.
  ///
  /// In en, this message translates to:
  /// **'3–20 characters: lowercase letters without accents, digits, dot and underscore.'**
  String get admin_new_name_rules;

  /// No description provided for @admin_sanction_none.
  ///
  /// In en, this message translates to:
  /// **'No warning or suspension'**
  String get admin_sanction_none;

  /// No description provided for @admin_sanction_warn.
  ///
  /// In en, this message translates to:
  /// **'Warning'**
  String get admin_sanction_warn;

  /// No description provided for @admin_sanction_suspend.
  ///
  /// In en, this message translates to:
  /// **'Suspension'**
  String get admin_sanction_suspend;

  /// No description provided for @admin_suspend_days.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{1 day} other{{days} days}}'**
  String admin_suspend_days(int days);

  /// No description provided for @admin_suspend_forever.
  ///
  /// In en, this message translates to:
  /// **'Without an end'**
  String get admin_suspend_forever;

  /// No description provided for @admin_reason.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get admin_reason;

  /// No description provided for @admin_reason_info.
  ///
  /// In en, this message translates to:
  /// **'The user gets this in the email.'**
  String get admin_reason_info;

  /// No description provided for @admin_reason_missing.
  ///
  /// In en, this message translates to:
  /// **'Enter the reason.'**
  String get admin_reason_missing;

  /// No description provided for @admin_refusal_protected.
  ///
  /// In en, this message translates to:
  /// **'You cannot take action against this user.'**
  String get admin_refusal_protected;

  /// No description provided for @admin_refusal_already_resolved.
  ///
  /// In en, this message translates to:
  /// **'This report has already been closed.'**
  String get admin_refusal_already_resolved;

  /// No description provided for @admin_refusal_content_gone.
  ///
  /// In en, this message translates to:
  /// **'The message is already gone.'**
  String get admin_refusal_content_gone;

  /// No description provided for @admin_refusal_invalid_name.
  ///
  /// In en, this message translates to:
  /// **'This name is not valid.'**
  String get admin_refusal_invalid_name;

  /// No description provided for @admin_refusal_name_taken.
  ///
  /// In en, this message translates to:
  /// **'This nickname is taken.'**
  String get admin_refusal_name_taken;

  /// No description provided for @admin_refusal_no_team.
  ///
  /// In en, this message translates to:
  /// **'This user is no longer the captain of a team.'**
  String get admin_refusal_no_team;

  /// No description provided for @admin_refusal_insufficient_balance.
  ///
  /// In en, this message translates to:
  /// **'The balance is lower than this.'**
  String get admin_refusal_insufficient_balance;

  /// No description provided for @admin_refusal_wrong_name.
  ///
  /// In en, this message translates to:
  /// **'This is not their nickname.'**
  String get admin_refusal_wrong_name;

  /// No description provided for @admin_refusal_out_of_range.
  ///
  /// In en, this message translates to:
  /// **'The value is out of range.'**
  String get admin_refusal_out_of_range;

  /// No description provided for @admin_refusal_conflict.
  ///
  /// In en, this message translates to:
  /// **'This conflicts with another setting. The smallest stake cannot exceed the largest, and that cannot exceed the largest payout.'**
  String get admin_refusal_conflict;

  /// No description provided for @admin_done_warn.
  ///
  /// In en, this message translates to:
  /// **'Warning'**
  String get admin_done_warn;

  /// No description provided for @admin_done_remove_content.
  ///
  /// In en, this message translates to:
  /// **'The reported message was deleted'**
  String get admin_done_remove_content;

  /// No description provided for @admin_done_rename_user.
  ///
  /// In en, this message translates to:
  /// **'New nickname: {name} instead of {old}'**
  String admin_done_rename_user(String old, String name);

  /// No description provided for @admin_done_rename_team.
  ///
  /// In en, this message translates to:
  /// **'New team name: {name} instead of {old}'**
  String admin_done_rename_team(String old, String name);

  /// No description provided for @admin_done_suspend_until.
  ///
  /// In en, this message translates to:
  /// **'The account is suspended until {time}'**
  String admin_done_suspend_until(String time);

  /// No description provided for @admin_done_suspend.
  ///
  /// In en, this message translates to:
  /// **'The account is suspended without an end'**
  String get admin_done_suspend;

  /// No description provided for @admin_done_lift_suspension.
  ///
  /// In en, this message translates to:
  /// **'The suspension was lifted'**
  String get admin_done_lift_suspension;

  /// No description provided for @admin_done_adjust_balance.
  ///
  /// In en, this message translates to:
  /// **'Balance correction: {amount}'**
  String admin_done_adjust_balance(String amount);

  /// No description provided for @admin_decision_reason.
  ///
  /// In en, this message translates to:
  /// **'Reason: {reason}'**
  String admin_decision_reason(String reason);

  /// No description provided for @admin_decisions_none.
  ///
  /// In en, this message translates to:
  /// **'There are no decisions yet.'**
  String get admin_decisions_none;

  /// No description provided for @admin_decisions_unsent.
  ///
  /// In en, this message translates to:
  /// **'Email not sent'**
  String get admin_decisions_unsent;

  /// No description provided for @admin_decisions_none_unsent.
  ///
  /// In en, this message translates to:
  /// **'Every email has been sent.'**
  String get admin_decisions_none_unsent;

  /// No description provided for @admin_email_to.
  ///
  /// In en, this message translates to:
  /// **'To: {email}'**
  String admin_email_to(String email);

  /// No description provided for @admin_email_write.
  ///
  /// In en, this message translates to:
  /// **'Write email'**
  String get admin_email_write;

  /// No description provided for @admin_email_mark_sent.
  ///
  /// In en, this message translates to:
  /// **'I sent it'**
  String get admin_email_mark_sent;

  /// No description provided for @admin_email_copy.
  ///
  /// In en, this message translates to:
  /// **'Copy text'**
  String get admin_email_copy;

  /// No description provided for @admin_email_copied.
  ///
  /// In en, this message translates to:
  /// **'The text of the email was copied.'**
  String get admin_email_copied;

  /// No description provided for @admin_email_no_app.
  ///
  /// In en, this message translates to:
  /// **'No email app opened. Copy the text and send it that way.'**
  String get admin_email_no_app;

  /// No description provided for @admin_email_waiting.
  ///
  /// In en, this message translates to:
  /// **'The email has not been sent yet.'**
  String get admin_email_waiting;

  /// No description provided for @admin_email_sent_at.
  ///
  /// In en, this message translates to:
  /// **'Email sent: {time}'**
  String admin_email_sent_at(String time);

  /// No description provided for @admin_email_subject.
  ///
  /// In en, this message translates to:
  /// **'Decision about your Tipsterino account'**
  String get admin_email_subject;

  /// No description provided for @admin_email_greeting.
  ///
  /// In en, this message translates to:
  /// **'Hi {nickname},'**
  String admin_email_greeting(String nickname);

  /// No description provided for @admin_email_decision.
  ///
  /// In en, this message translates to:
  /// **'We made this decision about your account:'**
  String get admin_email_decision;

  /// No description provided for @admin_email_reason.
  ///
  /// In en, this message translates to:
  /// **'The reason: {reason}'**
  String admin_email_reason(String reason);

  /// No description provided for @admin_email_content.
  ///
  /// In en, this message translates to:
  /// **'The content concerned: \"{content}\"'**
  String admin_email_content(String content);

  /// No description provided for @admin_email_appeal.
  ///
  /// In en, this message translates to:
  /// **'The rules are in sections 8 and 9 of the Terms and Conditions. If you disagree with the decision, reply to this email and we will review it. You can also go to court.'**
  String get admin_email_appeal;

  /// No description provided for @admin_users_search.
  ///
  /// In en, this message translates to:
  /// **'Nickname or email address'**
  String get admin_users_search;

  /// No description provided for @admin_nickname.
  ///
  /// In en, this message translates to:
  /// **'Nickname'**
  String get admin_nickname;

  /// No description provided for @admin_users_suspended.
  ///
  /// In en, this message translates to:
  /// **'Only suspended'**
  String get admin_users_suspended;

  /// No description provided for @admin_users_none.
  ///
  /// In en, this message translates to:
  /// **'No such user.'**
  String get admin_users_none;

  /// No description provided for @admin_users_cut.
  ///
  /// In en, this message translates to:
  /// **'Only the first 50 are shown. Narrow the search.'**
  String get admin_users_cut;

  /// No description provided for @admin_registered.
  ///
  /// In en, this message translates to:
  /// **'Registered: {time}'**
  String admin_registered(String time);

  /// No description provided for @admin_staff.
  ///
  /// In en, this message translates to:
  /// **'staff'**
  String get admin_staff;

  /// No description provided for @admin_suspended.
  ///
  /// In en, this message translates to:
  /// **'Suspended'**
  String get admin_suspended;

  /// No description provided for @admin_open_reports.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 open report} other{{count} open reports}}'**
  String admin_open_reports(int count);

  /// No description provided for @admin_until.
  ///
  /// In en, this message translates to:
  /// **'until {time}'**
  String admin_until(String time);

  /// No description provided for @admin_user_title.
  ///
  /// In en, this message translates to:
  /// **'User'**
  String get admin_user_title;

  /// No description provided for @admin_user_gone.
  ///
  /// In en, this message translates to:
  /// **'This user no longer exists.'**
  String get admin_user_gone;

  /// No description provided for @admin_user_role.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get admin_user_role;

  /// No description provided for @admin_role_moderator.
  ///
  /// In en, this message translates to:
  /// **'Moderator'**
  String get admin_role_moderator;

  /// No description provided for @admin_user_email.
  ///
  /// In en, this message translates to:
  /// **'Email address'**
  String get admin_user_email;

  /// No description provided for @admin_user_email_unconfirmed.
  ///
  /// In en, this message translates to:
  /// **'{email} (not confirmed)'**
  String admin_user_email_unconfirmed(String email);

  /// No description provided for @admin_user_registered.
  ///
  /// In en, this message translates to:
  /// **'Registered'**
  String get admin_user_registered;

  /// No description provided for @admin_user_last_sign_in.
  ///
  /// In en, this message translates to:
  /// **'Last sign-in'**
  String get admin_user_last_sign_in;

  /// No description provided for @admin_user_balance.
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get admin_user_balance;

  /// No description provided for @admin_user_team.
  ///
  /// In en, this message translates to:
  /// **'Team'**
  String get admin_user_team;

  /// No description provided for @admin_user_captain.
  ///
  /// In en, this message translates to:
  /// **'{team} (captain)'**
  String admin_user_captain(String team);

  /// No description provided for @admin_user_reports.
  ///
  /// In en, this message translates to:
  /// **'Reports about them'**
  String get admin_user_reports;

  /// No description provided for @admin_user_reports_count.
  ///
  /// In en, this message translates to:
  /// **'{all}, open: {open}'**
  String admin_user_reports_count(int all, int open);

  /// No description provided for @admin_lift_suspension.
  ///
  /// In en, this message translates to:
  /// **'Lift suspension'**
  String get admin_lift_suspension;

  /// No description provided for @admin_adjust_balance.
  ///
  /// In en, this message translates to:
  /// **'Correct TippCoins'**
  String get admin_adjust_balance;

  /// No description provided for @admin_adjust_credit.
  ///
  /// In en, this message translates to:
  /// **'Credit'**
  String get admin_adjust_credit;

  /// No description provided for @admin_adjust_debit.
  ///
  /// In en, this message translates to:
  /// **'Deduct'**
  String get admin_adjust_debit;

  /// No description provided for @admin_adjust_balance_amount.
  ///
  /// In en, this message translates to:
  /// **'TippCoin'**
  String get admin_adjust_balance_amount;

  /// No description provided for @admin_adjust_balance_reason_info.
  ///
  /// In en, this message translates to:
  /// **'The user also sees it among their TippCoin movements.'**
  String get admin_adjust_balance_reason_info;

  /// No description provided for @admin_adjust_balance_invalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number above zero, at most one million.'**
  String get admin_adjust_balance_invalid;

  /// No description provided for @admin_adjust_points.
  ///
  /// In en, this message translates to:
  /// **'Correct TippDucks'**
  String get admin_adjust_points;

  /// No description provided for @admin_adjust_points_amount.
  ///
  /// In en, this message translates to:
  /// **'TippDuck'**
  String get admin_adjust_points_amount;

  /// No description provided for @admin_adjust_points_reason_info.
  ///
  /// In en, this message translates to:
  /// **'The player is not told about it in the app.'**
  String get admin_adjust_points_reason_info;

  /// No description provided for @admin_adjust_points_invalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number above zero, at most {max}.'**
  String admin_adjust_points_invalid(int max);

  /// No description provided for @admin_make_moderator.
  ///
  /// In en, this message translates to:
  /// **'Make moderator'**
  String get admin_make_moderator;

  /// No description provided for @admin_remove_moderator.
  ///
  /// In en, this message translates to:
  /// **'Remove as moderator'**
  String get admin_remove_moderator;

  /// No description provided for @admin_moderator_info.
  ///
  /// In en, this message translates to:
  /// **'A moderator decides about reports and can suspend for up to 30 days. They do not see email addresses, balances or settings.'**
  String get admin_moderator_info;

  /// No description provided for @admin_delete_user.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get admin_delete_user;

  /// No description provided for @admin_delete_user_submit.
  ///
  /// In en, this message translates to:
  /// **'Delete for good'**
  String get admin_delete_user_submit;

  /// No description provided for @admin_delete_user_info.
  ///
  /// In en, this message translates to:
  /// **'The account of {nickname} is deleted for good with all its data, including the email address. If they have to be told, write to them first. To confirm, enter the nickname.'**
  String admin_delete_user_info(String nickname);

  /// No description provided for @admin_delete_user_done.
  ///
  /// In en, this message translates to:
  /// **'Account deleted'**
  String get admin_delete_user_done;

  /// No description provided for @admin_setting_info.
  ///
  /// In en, this message translates to:
  /// **'The change applies at once, to every player.'**
  String get admin_setting_info;

  /// No description provided for @admin_setting_feed_info.
  ///
  /// In en, this message translates to:
  /// **'Friends will only see tips made after this change. Earlier tips will not appear.'**
  String get admin_setting_feed_info;

  /// No description provided for @admin_setting_range.
  ///
  /// In en, this message translates to:
  /// **'Between {min} and {max}'**
  String admin_setting_range(String min, String max);

  /// No description provided for @admin_setting_save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get admin_setting_save;

  /// No description provided for @admin_setting_turn_on.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get admin_setting_turn_on;

  /// No description provided for @admin_setting_turn_off.
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get admin_setting_turn_off;

  /// No description provided for @admin_setting_saved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get admin_setting_saved;

  /// No description provided for @admin_setting_changes.
  ///
  /// In en, this message translates to:
  /// **'Latest changes'**
  String get admin_setting_changes;

  /// No description provided for @admin_setting_changes_none.
  ///
  /// In en, this message translates to:
  /// **'There are no changes yet.'**
  String get admin_setting_changes_none;

  /// No description provided for @admin_role_tester.
  ///
  /// In en, this message translates to:
  /// **'Tester'**
  String get admin_role_tester;

  /// No description provided for @admin_make_tester.
  ///
  /// In en, this message translates to:
  /// **'Make a tester'**
  String get admin_make_tester;

  /// No description provided for @admin_remove_tester.
  ///
  /// In en, this message translates to:
  /// **'No longer a tester'**
  String get admin_remove_tester;

  /// No description provided for @admin_tester_info.
  ///
  /// In en, this message translates to:
  /// **'A tester also sees the features set to “Testers only”. The staff always sees them.'**
  String get admin_tester_info;

  /// No description provided for @admin_setting_off.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get admin_setting_off;

  /// No description provided for @admin_setting_testers.
  ///
  /// In en, this message translates to:
  /// **'Testers only'**
  String get admin_setting_testers;

  /// No description provided for @admin_setting_on.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get admin_setting_on;

  /// No description provided for @result_week.
  ///
  /// In en, this message translates to:
  /// **'The week is over'**
  String get result_week;

  /// No description provided for @result_month.
  ///
  /// In en, this message translates to:
  /// **'The month is over'**
  String get result_month;

  /// No description provided for @result_close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get result_close;

  /// No description provided for @result_no_place.
  ///
  /// In en, this message translates to:
  /// **'No place for you this time'**
  String get result_no_place;

  /// No description provided for @result_place.
  ///
  /// In en, this message translates to:
  /// **'You finished no. {place} of {players} players'**
  String result_place(String place, int players);

  /// No description provided for @result_summary.
  ///
  /// In en, this message translates to:
  /// **'{net}, {won} of {tickets} tickets won'**
  String result_summary(String net, int won, int tickets);

  /// No description provided for @result_best_tip.
  ///
  /// In en, this message translates to:
  /// **'Your best hit: {match}, {outcome}, {odds}'**
  String result_best_tip(String match, String outcome, String odds);

  /// No description provided for @result_friends.
  ///
  /// In en, this message translates to:
  /// **'{name} finished first among your friends.'**
  String result_friends(String name);

  /// No description provided for @result_friends_me.
  ///
  /// In en, this message translates to:
  /// **'You finished first among your friends!'**
  String get result_friends_me;

  /// No description provided for @medals_title.
  ///
  /// In en, this message translates to:
  /// **'Medals'**
  String get medals_title;

  /// No description provided for @medals_week.
  ///
  /// In en, this message translates to:
  /// **'No. {place} on the weekly leaderboard'**
  String medals_week(int place);

  /// No description provided for @medals_month.
  ///
  /// In en, this message translates to:
  /// **'No. {place} on the monthly leaderboard'**
  String medals_month(int place);

  /// No description provided for @medals_count.
  ///
  /// In en, this message translates to:
  /// **'{count}×'**
  String medals_count(int count);

  /// No description provided for @event_medal_title.
  ///
  /// In en, this message translates to:
  /// **'You won a medal'**
  String get event_medal_title;

  /// No description provided for @shop_title.
  ///
  /// In en, this message translates to:
  /// **'Shop'**
  String get shop_title;

  /// The name of the points of the shop. To rename them, change it here and in the admin_adjust_points texts.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} TippDuck} other{{count} TippDucks}}'**
  String shop_points(int count);

  /// No description provided for @shop_how.
  ///
  /// In en, this message translates to:
  /// **'You get these for playing: challenges, team matches and games against the machine. A finished game: {game}. A won game: {win}.'**
  String shop_how(String game, String win);

  /// No description provided for @shop_week.
  ///
  /// In en, this message translates to:
  /// **'Counted this week: challenges {challenges}/{maxChallenges}, games against the machine {machine}/{maxMachine}'**
  String shop_week(int challenges, int maxChallenges, int machine, int maxMachine);

  /// No description provided for @shop_no_money.
  ///
  /// In en, this message translates to:
  /// **'Nothing here can be bought with money. What you have collected does not expire, and cannot be sent or cashed in.'**
  String get shop_no_money;

  /// No description provided for @shop_load_error.
  ///
  /// In en, this message translates to:
  /// **'The shop could not be loaded.'**
  String get shop_load_error;

  /// No description provided for @shop_owned.
  ///
  /// In en, this message translates to:
  /// **'Yours'**
  String get shop_owned;

  /// No description provided for @shop_used.
  ///
  /// In en, this message translates to:
  /// **'In use'**
  String get shop_used;

  /// No description provided for @shop_buy.
  ///
  /// In en, this message translates to:
  /// **'Buy ({points})'**
  String shop_buy(String points);

  /// No description provided for @shop_missing.
  ///
  /// In en, this message translates to:
  /// **'You still need {points}.'**
  String shop_missing(String points);

  /// No description provided for @shop_use.
  ///
  /// In en, this message translates to:
  /// **'Use this'**
  String get shop_use;

  /// No description provided for @shop_take_off.
  ///
  /// In en, this message translates to:
  /// **'Stop using this'**
  String get shop_take_off;

  /// No description provided for @shop_price_changed.
  ///
  /// In en, this message translates to:
  /// **'The price has changed. Have a look at the new one.'**
  String get shop_price_changed;

  /// No description provided for @shop_not_enough.
  ///
  /// In en, this message translates to:
  /// **'You have not collected enough yet.'**
  String get shop_not_enough;

  /// No description provided for @shop_not_available.
  ///
  /// In en, this message translates to:
  /// **'This is not available now.'**
  String get shop_not_available;

  /// No description provided for @shop_emoji.
  ///
  /// In en, this message translates to:
  /// **'Emoji'**
  String get shop_emoji;

  /// No description provided for @shop_emoji_hint.
  ///
  /// In en, this message translates to:
  /// **'Send them at the end of a challenge and in messages.'**
  String get shop_emoji_hint;

  /// No description provided for @shop_emoji_owned.
  ///
  /// In en, this message translates to:
  /// **'Choose from them at the end of a challenge and in your messages.'**
  String get shop_emoji_owned;

  /// No description provided for @shop_emoji_joy.
  ///
  /// In en, this message translates to:
  /// **'Good mood'**
  String get shop_emoji_joy;

  /// No description provided for @shop_emoji_mad.
  ///
  /// In en, this message translates to:
  /// **'Bad day'**
  String get shop_emoji_mad;

  /// No description provided for @shop_emoji_match.
  ///
  /// In en, this message translates to:
  /// **'Match day'**
  String get shop_emoji_match;

  /// No description provided for @emoji_choose.
  ///
  /// In en, this message translates to:
  /// **'Send your opponent an emoji!'**
  String get emoji_choose;

  /// No description provided for @emoji_send.
  ///
  /// In en, this message translates to:
  /// **'Send an emoji'**
  String get emoji_send;

  /// No description provided for @emoji_more.
  ///
  /// In en, this message translates to:
  /// **'More in the shop'**
  String get emoji_more;

  /// No description provided for @shop_card_crowd.
  ///
  /// In en, this message translates to:
  /// **'Home end'**
  String get shop_card_crowd;

  /// No description provided for @shop_celebration_smash.
  ///
  /// In en, this message translates to:
  /// **'Screamer'**
  String get shop_celebration_smash;

  /// No description provided for @shop_crest_lion.
  ///
  /// In en, this message translates to:
  /// **'Lion'**
  String get shop_crest_lion;

  /// No description provided for @shop_crest_wolf.
  ///
  /// In en, this message translates to:
  /// **'Wolf'**
  String get shop_crest_wolf;

  /// No description provided for @shop_crest_bear.
  ///
  /// In en, this message translates to:
  /// **'Bear'**
  String get shop_crest_bear;

  /// No description provided for @shop_crest_eagle.
  ///
  /// In en, this message translates to:
  /// **'Eagle'**
  String get shop_crest_eagle;

  /// No description provided for @shop_crest_shark.
  ///
  /// In en, this message translates to:
  /// **'Shark'**
  String get shop_crest_shark;

  /// No description provided for @shop_crest_fox.
  ///
  /// In en, this message translates to:
  /// **'Fox'**
  String get shop_crest_fox;

  /// No description provided for @shop_crest_tiger.
  ///
  /// In en, this message translates to:
  /// **'Tiger'**
  String get shop_crest_tiger;

  /// No description provided for @shop_crest_boar.
  ///
  /// In en, this message translates to:
  /// **'Boar'**
  String get shop_crest_boar;

  /// No description provided for @shop_crest_dragon.
  ///
  /// In en, this message translates to:
  /// **'Dragon'**
  String get shop_crest_dragon;

  /// No description provided for @shop_crest_octopus.
  ///
  /// In en, this message translates to:
  /// **'Octopus'**
  String get shop_crest_octopus;

  /// No description provided for @emoji_wink.
  ///
  /// In en, this message translates to:
  /// **'Winking ball'**
  String get emoji_wink;

  /// No description provided for @emoji_high_five.
  ///
  /// In en, this message translates to:
  /// **'Ball giving a high five'**
  String get emoji_high_five;

  /// No description provided for @emoji_laugh.
  ///
  /// In en, this message translates to:
  /// **'Ball crying with laughter'**
  String get emoji_laugh;

  /// No description provided for @emoji_cool.
  ///
  /// In en, this message translates to:
  /// **'Ball in sunglasses'**
  String get emoji_cool;

  /// No description provided for @emoji_love.
  ///
  /// In en, this message translates to:
  /// **'Ball in love'**
  String get emoji_love;

  /// No description provided for @emoji_king.
  ///
  /// In en, this message translates to:
  /// **'Ball with a crown'**
  String get emoji_king;

  /// No description provided for @emoji_party.
  ///
  /// In en, this message translates to:
  /// **'Ball at a party'**
  String get emoji_party;

  /// No description provided for @emoji_cheeky.
  ///
  /// In en, this message translates to:
  /// **'Ball sticking its tongue out'**
  String get emoji_cheeky;

  /// No description provided for @emoji_cry.
  ///
  /// In en, this message translates to:
  /// **'Crying ball'**
  String get emoji_cry;

  /// No description provided for @emoji_angry.
  ///
  /// In en, this message translates to:
  /// **'Angry ball'**
  String get emoji_angry;

  /// No description provided for @emoji_shock.
  ///
  /// In en, this message translates to:
  /// **'Shocked ball'**
  String get emoji_shock;

  /// No description provided for @emoji_dizzy.
  ///
  /// In en, this message translates to:
  /// **'Dizzy ball'**
  String get emoji_dizzy;

  /// No description provided for @emoji_nervous.
  ///
  /// In en, this message translates to:
  /// **'Nervous ball'**
  String get emoji_nervous;

  /// No description provided for @emoji_sleepy.
  ///
  /// In en, this message translates to:
  /// **'Sleeping ball'**
  String get emoji_sleepy;

  /// No description provided for @emoji_red_card.
  ///
  /// In en, this message translates to:
  /// **'Red card'**
  String get emoji_red_card;

  /// No description provided for @emoji_yellow_card.
  ///
  /// In en, this message translates to:
  /// **'Yellow card'**
  String get emoji_yellow_card;

  /// No description provided for @emoji_whistle.
  ///
  /// In en, this message translates to:
  /// **'Referee blowing the whistle'**
  String get emoji_whistle;

  /// No description provided for @emoji_gloves.
  ///
  /// In en, this message translates to:
  /// **'Ball in goalkeeper gloves'**
  String get emoji_gloves;

  /// No description provided for @emoji_fan.
  ///
  /// In en, this message translates to:
  /// **'Ball in a fan scarf'**
  String get emoji_fan;

  /// No description provided for @emoji_on_fire.
  ///
  /// In en, this message translates to:
  /// **'Ball on fire'**
  String get emoji_on_fire;

  /// No description provided for @shop_shirts.
  ///
  /// In en, this message translates to:
  /// **'Shirts'**
  String get shop_shirts;

  /// No description provided for @shop_shirts_hint.
  ///
  /// In en, this message translates to:
  /// **'Shown beside your avatar. If you have designed a shirt, it gets that number, and your own shirt is back when you take this one off.'**
  String get shop_shirts_hint;

  /// No description provided for @shop_shirt_tiger.
  ///
  /// In en, this message translates to:
  /// **'Tiger stripes'**
  String get shop_shirt_tiger;

  /// No description provided for @shop_shirt_galaxy.
  ///
  /// In en, this message translates to:
  /// **'Galaxy'**
  String get shop_shirt_galaxy;

  /// No description provided for @shop_shirt_flames.
  ///
  /// In en, this message translates to:
  /// **'Flames'**
  String get shop_shirt_flames;

  /// No description provided for @shop_shirt_retro.
  ///
  /// In en, this message translates to:
  /// **'Retro'**
  String get shop_shirt_retro;

  /// No description provided for @shop_shirt_ice.
  ///
  /// In en, this message translates to:
  /// **'Ice'**
  String get shop_shirt_ice;

  /// No description provided for @shop_shirt_nineties.
  ///
  /// In en, this message translates to:
  /// **'Nineties'**
  String get shop_shirt_nineties;

  /// No description provided for @shop_shelves.
  ///
  /// In en, this message translates to:
  /// **'Shelves'**
  String get shop_shelves;

  /// No description provided for @shop_shelf_now.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get shop_shelf_now;

  /// No description provided for @shop_shelf_challenge.
  ///
  /// In en, this message translates to:
  /// **'Challenge'**
  String get shop_shelf_challenge;

  /// No description provided for @shop_shelf_team.
  ///
  /// In en, this message translates to:
  /// **'Team'**
  String get shop_shelf_team;

  /// No description provided for @shop_new.
  ///
  /// In en, this message translates to:
  /// **'New in the shop'**
  String get shop_new;

  /// No description provided for @shop_hats.
  ///
  /// In en, this message translates to:
  /// **'Hats'**
  String get shop_hats;

  /// No description provided for @shop_hats_hint.
  ///
  /// In en, this message translates to:
  /// **'They fit every avatar, and are seen wherever your avatar is.'**
  String get shop_hats_hint;

  /// No description provided for @shop_season_snow.
  ///
  /// In en, this message translates to:
  /// **'Snow match'**
  String get shop_season_snow;

  /// No description provided for @shop_season_carnival.
  ///
  /// In en, this message translates to:
  /// **'Carnival'**
  String get shop_season_carnival;

  /// No description provided for @shop_season_finals.
  ///
  /// In en, this message translates to:
  /// **'Month of finals'**
  String get shop_season_finals;

  /// No description provided for @shop_season_halloween.
  ///
  /// In en, this message translates to:
  /// **'Halloween'**
  String get shop_season_halloween;

  /// No description provided for @shop_season_until.
  ///
  /// In en, this message translates to:
  /// **'Available until {day}'**
  String shop_season_until(String day, String isFirst);

  /// No description provided for @shop_season_again.
  ///
  /// In en, this message translates to:
  /// **'It is back next year. What you buy stays yours.'**
  String get shop_season_again;

  /// No description provided for @shop_season_next.
  ///
  /// In en, this message translates to:
  /// **'The next collection arrives on {day}.'**
  String shop_season_next(String day);

  /// No description provided for @shop_season_item.
  ///
  /// In en, this message translates to:
  /// **'{until}, and again next year. If you buy it, it stays yours.'**
  String shop_season_item(String until);

  /// No description provided for @shop_season_kept.
  ///
  /// In en, this message translates to:
  /// **'It is yours, and stays yours.'**
  String get shop_season_kept;

  /// No description provided for @shop_season_over.
  ///
  /// In en, this message translates to:
  /// **'It is not sold now, but it is yours, and you can use it.'**
  String get shop_season_over;

  /// No description provided for @shop_celebration_snowballs.
  ///
  /// In en, this message translates to:
  /// **'Snowball storm'**
  String get shop_celebration_snowballs;

  /// No description provided for @shop_celebration_pinata.
  ///
  /// In en, this message translates to:
  /// **'Piñata'**
  String get shop_celebration_pinata;

  /// No description provided for @shop_celebration_trophy.
  ///
  /// In en, this message translates to:
  /// **'Trophy lift'**
  String get shop_celebration_trophy;

  /// No description provided for @shop_celebration_pumpkin.
  ///
  /// In en, this message translates to:
  /// **'Pumpkin head'**
  String get shop_celebration_pumpkin;

  /// No description provided for @shop_celebration_ducks.
  ///
  /// In en, this message translates to:
  /// **'Raining ducks'**
  String get shop_celebration_ducks;

  /// No description provided for @shop_celebration_wave.
  ///
  /// In en, this message translates to:
  /// **'The wave'**
  String get shop_celebration_wave;

  /// No description provided for @shop_card_snow.
  ///
  /// In en, this message translates to:
  /// **'Snow match'**
  String get shop_card_snow;

  /// No description provided for @shop_card_carnival.
  ///
  /// In en, this message translates to:
  /// **'Carnival night'**
  String get shop_card_carnival;

  /// No description provided for @shop_card_podium.
  ///
  /// In en, this message translates to:
  /// **'Trophy ceremony'**
  String get shop_card_podium;

  /// No description provided for @shop_card_spooky.
  ///
  /// In en, this message translates to:
  /// **'Haunted pitch'**
  String get shop_card_spooky;

  /// No description provided for @shop_card_rain.
  ///
  /// In en, this message translates to:
  /// **'Rainy match'**
  String get shop_card_rain;

  /// No description provided for @shop_card_street.
  ///
  /// In en, this message translates to:
  /// **'Street football'**
  String get shop_card_street;

  /// No description provided for @shop_shirt_knit.
  ///
  /// In en, this message translates to:
  /// **'Knitted'**
  String get shop_shirt_knit;

  /// No description provided for @shop_shirt_harlequin.
  ///
  /// In en, this message translates to:
  /// **'Harlequin'**
  String get shop_shirt_harlequin;

  /// No description provided for @shop_shirt_gold.
  ///
  /// In en, this message translates to:
  /// **'Gold'**
  String get shop_shirt_gold;

  /// No description provided for @shop_shirt_bones.
  ///
  /// In en, this message translates to:
  /// **'Skeleton'**
  String get shop_shirt_bones;

  /// No description provided for @shop_shirt_ducky.
  ///
  /// In en, this message translates to:
  /// **'Rubber ducks'**
  String get shop_shirt_ducky;

  /// No description provided for @shop_shirt_melon.
  ///
  /// In en, this message translates to:
  /// **'Watermelon'**
  String get shop_shirt_melon;

  /// No description provided for @shop_shirt_neon.
  ///
  /// In en, this message translates to:
  /// **'Neon'**
  String get shop_shirt_neon;

  /// No description provided for @shop_hat_cap.
  ///
  /// In en, this message translates to:
  /// **'Baseball cap'**
  String get shop_hat_cap;

  /// No description provided for @shop_hat_viking.
  ///
  /// In en, this message translates to:
  /// **'Viking helmet'**
  String get shop_hat_viking;

  /// No description provided for @shop_hat_propeller.
  ///
  /// In en, this message translates to:
  /// **'Propeller hat'**
  String get shop_hat_propeller;

  /// No description provided for @shop_hat_crown.
  ///
  /// In en, this message translates to:
  /// **'Crown'**
  String get shop_hat_crown;

  /// No description provided for @shop_hat_cowboy.
  ///
  /// In en, this message translates to:
  /// **'Cowboy hat'**
  String get shop_hat_cowboy;

  /// No description provided for @shop_hat_chef.
  ///
  /// In en, this message translates to:
  /// **'Chef’s hat'**
  String get shop_hat_chef;

  /// No description provided for @shop_hat_bobble.
  ///
  /// In en, this message translates to:
  /// **'Bobble hat'**
  String get shop_hat_bobble;

  /// No description provided for @shop_hat_jester.
  ///
  /// In en, this message translates to:
  /// **'Jester hat'**
  String get shop_hat_jester;

  /// No description provided for @shop_hat_laurel.
  ///
  /// In en, this message translates to:
  /// **'Laurel wreath'**
  String get shop_hat_laurel;

  /// No description provided for @shop_hat_witch.
  ///
  /// In en, this message translates to:
  /// **'Witch’s hat'**
  String get shop_hat_witch;

  /// No description provided for @shop_emoji_duck.
  ///
  /// In en, this message translates to:
  /// **'TippDuck'**
  String get shop_emoji_duck;

  /// No description provided for @emoji_duck_laugh.
  ///
  /// In en, this message translates to:
  /// **'Laughing duck'**
  String get emoji_duck_laugh;

  /// No description provided for @emoji_duck_cool.
  ///
  /// In en, this message translates to:
  /// **'Cool duck in sunglasses'**
  String get emoji_duck_cool;

  /// No description provided for @emoji_duck_love.
  ///
  /// In en, this message translates to:
  /// **'Duck in love'**
  String get emoji_duck_love;

  /// No description provided for @emoji_duck_cry.
  ///
  /// In en, this message translates to:
  /// **'Crying duck'**
  String get emoji_duck_cry;

  /// No description provided for @emoji_duck_angry.
  ///
  /// In en, this message translates to:
  /// **'Angry duck'**
  String get emoji_duck_angry;

  /// No description provided for @emoji_duck_shock.
  ///
  /// In en, this message translates to:
  /// **'Surprised duck'**
  String get emoji_duck_shock;

  /// No description provided for @shop_cards.
  ///
  /// In en, this message translates to:
  /// **'Challenge cards'**
  String get shop_cards;

  /// No description provided for @shop_cards_hint.
  ///
  /// In en, this message translates to:
  /// **'The background of the challenges you start. Your friend sees it too.'**
  String get shop_cards_hint;

  /// No description provided for @shop_card_night.
  ///
  /// In en, this message translates to:
  /// **'Night match'**
  String get shop_card_night;

  /// No description provided for @shop_card_derby.
  ///
  /// In en, this message translates to:
  /// **'Derby'**
  String get shop_card_derby;

  /// No description provided for @shop_card_final.
  ///
  /// In en, this message translates to:
  /// **'Final'**
  String get shop_card_final;

  /// No description provided for @shop_celebrations.
  ///
  /// In en, this message translates to:
  /// **'Celebrations'**
  String get shop_celebrations;

  /// No description provided for @shop_celebrations_hint.
  ///
  /// In en, this message translates to:
  /// **'Shown when you win a challenge. Your opponent sees it too.'**
  String get shop_celebrations_hint;

  /// No description provided for @shop_celebration_confetti.
  ///
  /// In en, this message translates to:
  /// **'Confetti'**
  String get shop_celebration_confetti;

  /// No description provided for @shop_celebration_fireworks.
  ///
  /// In en, this message translates to:
  /// **'Fireworks'**
  String get shop_celebration_fireworks;

  /// No description provided for @shop_crests.
  ///
  /// In en, this message translates to:
  /// **'Team crests'**
  String get shop_crests;

  /// No description provided for @shop_crests_hint.
  ///
  /// In en, this message translates to:
  /// **'It belongs to the whole team, and your opponents see it too. The captain decides which one to show.'**
  String get shop_crests_hint;

  /// No description provided for @shop_crest_captain.
  ///
  /// In en, this message translates to:
  /// **'Your team already has it. The captain decides which crest to show.'**
  String get shop_crest_captain;

  /// No description provided for @shop_crest_fire.
  ///
  /// In en, this message translates to:
  /// **'Fire'**
  String get shop_crest_fire;

  /// No description provided for @shop_crest_bolt.
  ///
  /// In en, this message translates to:
  /// **'Lightning'**
  String get shop_crest_bolt;

  /// No description provided for @shop_crest_paw.
  ///
  /// In en, this message translates to:
  /// **'Paw'**
  String get shop_crest_paw;

  /// No description provided for @shop_crest_rocket.
  ///
  /// In en, this message translates to:
  /// **'Rocket'**
  String get shop_crest_rocket;

  /// No description provided for @shop_crest_anchor.
  ///
  /// In en, this message translates to:
  /// **'Anchor'**
  String get shop_crest_anchor;

  /// No description provided for @rescue_title.
  ///
  /// In en, this message translates to:
  /// **'VAR'**
  String get rescue_title;

  /// No description provided for @rescue_item.
  ///
  /// In en, this message translates to:
  /// **'Review of a lost ticket'**
  String get rescue_item;

  /// No description provided for @rescue_hint.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{If one single tip loses a ticket of at least {tips} tips, you can ask for a VAR review on its page. The wrong tip is taken out, and you get back up to {coins}. Once a month.} other{If one single tip loses a ticket of at least {tips} tips, you can ask for a VAR review on its page. The wrong tip is taken out, and you get back up to {coins}. {count} times a month.}}'**
  String rescue_hint(int tips, String coins, int count);

  /// No description provided for @rescue_waiting.
  ///
  /// In en, this message translates to:
  /// **'One of your tips was wrong. If the others are right, you can ask for a VAR review.'**
  String get rescue_waiting;

  /// No description provided for @rescue_available.
  ///
  /// In en, this message translates to:
  /// **'Only one tip was wrong. With a VAR review it is taken out, and you get back {coins}. On the leaderboard the ticket stays lost.'**
  String rescue_available(String coins);

  /// No description provided for @rescue_button.
  ///
  /// In en, this message translates to:
  /// **'Ask for a VAR review ({points})'**
  String rescue_button(String points);

  /// No description provided for @rescue_question.
  ///
  /// In en, this message translates to:
  /// **'Ask for a VAR review? It costs {points}, and you get back {coins}.'**
  String rescue_question(String points, String coins);

  /// No description provided for @rescue_confirm.
  ///
  /// In en, this message translates to:
  /// **'Ask for it'**
  String get rescue_confirm;

  /// No description provided for @rescue_until.
  ///
  /// In en, this message translates to:
  /// **'Available until {date}'**
  String rescue_until(String date);

  /// No description provided for @rescue_month_used.
  ///
  /// In en, this message translates to:
  /// **'You have no VAR review left this month.'**
  String get rescue_month_used;

  /// No description provided for @rescue_next.
  ///
  /// In en, this message translates to:
  /// **'The next one is available from {date}'**
  String rescue_next(String date);

  /// No description provided for @rescue_used.
  ///
  /// In en, this message translates to:
  /// **'You got back {coins} after the VAR review.'**
  String rescue_used(String coins);

  /// No description provided for @wallet_type_rescue.
  ///
  /// In en, this message translates to:
  /// **'VAR, TippCoin returned'**
  String get wallet_type_rescue;

  /// No description provided for @cups_title.
  ///
  /// In en, this message translates to:
  /// **'Friends\' cups'**
  String get cups_title;

  /// No description provided for @cups_one.
  ///
  /// In en, this message translates to:
  /// **'Cup'**
  String get cups_one;

  /// No description provided for @cups_new.
  ///
  /// In en, this message translates to:
  /// **'New cup'**
  String get cups_new;

  /// No description provided for @cups_new_hint.
  ///
  /// In en, this message translates to:
  /// **'The same games every week or every day, no stakes'**
  String get cups_new_hint;

  /// No description provided for @cups_load_error.
  ///
  /// In en, this message translates to:
  /// **'The cup could not be loaded.'**
  String get cups_load_error;

  /// No description provided for @cups_not_found.
  ///
  /// In en, this message translates to:
  /// **'This cup is not available any more.'**
  String get cups_not_found;

  /// No description provided for @cups_intro_title.
  ///
  /// In en, this message translates to:
  /// **'Your own cup for your friends'**
  String get cups_intro_title;

  /// No description provided for @cups_intro.
  ///
  /// In en, this message translates to:
  /// **'You all tip on the same games every week or every day, without stakes. The winner\'s name goes on the trophy.'**
  String get cups_intro;

  /// No description provided for @cups_name.
  ///
  /// In en, this message translates to:
  /// **'What should the cup be called?'**
  String get cups_name;

  /// No description provided for @cups_pick_trophy.
  ///
  /// In en, this message translates to:
  /// **'Pick a trophy!'**
  String get cups_pick_trophy;

  /// No description provided for @cups_trophy.
  ///
  /// In en, this message translates to:
  /// **'{shape, select, classic{Classic gold cup} ball{Cup with a football} stars{Cup with stars} mug{Mug} other{Cup}}'**
  String cups_trophy(String shape);

  /// No description provided for @cups_pick_rhythm.
  ///
  /// In en, this message translates to:
  /// **'How often do you tip?'**
  String get cups_pick_rhythm;

  /// No description provided for @cups_rhythm_week.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get cups_rhythm_week;

  /// No description provided for @cups_rhythm_day.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get cups_rhythm_day;

  /// No description provided for @cups_rhythm_week_hint.
  ///
  /// In en, this message translates to:
  /// **'{matches, plural, =1{One shared game each weekend.} other{{matches} shared games each weekend.}}'**
  String cups_rhythm_week_hint(int matches);

  /// No description provided for @cups_rhythm_day_hint.
  ///
  /// In en, this message translates to:
  /// **'{matches, plural, =1{One shared game a day. A day without enough games is skipped, and the cup lasts longer.} other{{matches} shared games a day. A day without enough games is skipped, and the cup lasts longer.}}'**
  String cups_rhythm_day_hint(int matches);

  /// No description provided for @cups_pick_length.
  ///
  /// In en, this message translates to:
  /// **'How long should it last?'**
  String get cups_pick_length;

  /// No description provided for @cups_length_weeks.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 week} other{{count} weeks}}'**
  String cups_length_weeks(int count);

  /// No description provided for @cups_length_days.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day} other{{count} days}}'**
  String cups_length_days(int count);

  /// No description provided for @cups_pick_friends.
  ///
  /// In en, this message translates to:
  /// **'Who do you invite?'**
  String get cups_pick_friends;

  /// No description provided for @cups_invite_later.
  ///
  /// In en, this message translates to:
  /// **'You can invite players later too, and those without an account by a link.'**
  String get cups_invite_later;

  /// No description provided for @cups_no_friends_yet.
  ///
  /// In en, this message translates to:
  /// **'You can start the cup without friends too. Then invite anybody by a link, even those without an account.'**
  String get cups_no_friends_yet;

  /// No description provided for @cups_beta_perk.
  ///
  /// In en, this message translates to:
  /// **'A perk for beta testers: you can start cups for free now. In the final version this will be part of the paid membership.'**
  String get cups_beta_perk;

  /// No description provided for @cups_create.
  ///
  /// In en, this message translates to:
  /// **'Start the cup'**
  String get cups_create;

  /// No description provided for @cups_round_week.
  ///
  /// In en, this message translates to:
  /// **'Week {number}'**
  String cups_round_week(int number);

  /// No description provided for @cups_round_day.
  ///
  /// In en, this message translates to:
  /// **'Day {number}'**
  String cups_round_day(int number);

  /// No description provided for @cups_plan_week.
  ///
  /// In en, this message translates to:
  /// **'{matches, plural, =1{For {length} weeks you all tip on the same game every week. No stakes, the most points win.} other{For {length} weeks you all tip on the same {matches} games every week. No stakes, the most points win.}}'**
  String cups_plan_week(int length, int matches);

  /// No description provided for @cups_plan_day.
  ///
  /// In en, this message translates to:
  /// **'{matches, plural, =1{For {length} days you all tip on the same game every day. No stakes, the most points win.} other{For {length} days you all tip on the same {matches} games every day. No stakes, the most points win.}}'**
  String cups_plan_day(int length, int matches);

  /// No description provided for @cups_status_missing.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 more player is needed to start.} other{{count} more players are needed to start.}}'**
  String cups_status_missing(int count);

  /// No description provided for @cups_status_ready_week.
  ///
  /// In en, this message translates to:
  /// **'You are enough! The first round opens on Tuesday or later, once the weekend\'s games are known.'**
  String get cups_status_ready_week;

  /// No description provided for @cups_status_ready_day.
  ///
  /// In en, this message translates to:
  /// **'You are enough! You can start tomorrow if there are enough games.'**
  String get cups_status_ready_day;

  /// No description provided for @cups_status_open.
  ///
  /// In en, this message translates to:
  /// **'{round}: you have not tipped yet. Deadline: {time}'**
  String cups_status_open(String round, String time);

  /// No description provided for @cups_status_running.
  ///
  /// In en, this message translates to:
  /// **'{round}: the games are on'**
  String cups_status_running(String round);

  /// No description provided for @cups_status_next.
  ///
  /// In en, this message translates to:
  /// **'The next round opens soon.'**
  String get cups_status_next;

  /// No description provided for @cups_status_won.
  ///
  /// In en, this message translates to:
  /// **'You won!'**
  String get cups_status_won;

  /// No description provided for @cups_status_winner.
  ///
  /// In en, this message translates to:
  /// **'Winner: {names}'**
  String cups_status_winner(String names);

  /// No description provided for @cups_status_no_winner.
  ///
  /// In en, this message translates to:
  /// **'Nobody won this cup.'**
  String get cups_status_no_winner;

  /// No description provided for @cups_points.
  ///
  /// In en, this message translates to:
  /// **'{points} points'**
  String cups_points(String points);

  /// No description provided for @cups_invitation.
  ///
  /// In en, this message translates to:
  /// **'{name} invited you to their cup'**
  String cups_invitation(String name);

  /// No description provided for @cups_join.
  ///
  /// In en, this message translates to:
  /// **'I\'m in'**
  String get cups_join;

  /// No description provided for @cups_joined.
  ///
  /// In en, this message translates to:
  /// **'You are in the cup!'**
  String get cups_joined;

  /// No description provided for @cups_free.
  ///
  /// In en, this message translates to:
  /// **'It is free for you, and needs no TippCoins.'**
  String get cups_free;

  /// No description provided for @cups_edition.
  ///
  /// In en, this message translates to:
  /// **'{name}, edition {edition}'**
  String cups_edition(String name, int edition);

  /// No description provided for @cups_edition_number.
  ///
  /// In en, this message translates to:
  /// **'Edition {edition}'**
  String cups_edition_number(int edition);

  /// No description provided for @cups_table.
  ///
  /// In en, this message translates to:
  /// **'Standings'**
  String get cups_table;

  /// No description provided for @cups_players.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 player} other{{count} players}}'**
  String cups_players(int count);

  /// No description provided for @cups_my_rounds.
  ///
  /// In en, this message translates to:
  /// **'Your rounds'**
  String get cups_my_rounds;

  /// No description provided for @cups_dropped.
  ///
  /// In en, this message translates to:
  /// **'Your weakest, so it does not count'**
  String get cups_dropped;

  /// No description provided for @cups_missed.
  ///
  /// In en, this message translates to:
  /// **'You did not tip'**
  String get cups_missed;

  /// No description provided for @cups_history.
  ///
  /// In en, this message translates to:
  /// **'Names on the trophy'**
  String get cups_history;

  /// No description provided for @cups_rules.
  ///
  /// In en, this message translates to:
  /// **'Every hit is worth the odds of the tip. With equal points more hits decide, and if those are equal too, you win together. The cup gives no XP and no TippCoins.'**
  String get cups_rules;

  /// No description provided for @cups_rules_week.
  ///
  /// In en, this message translates to:
  /// **'From the second week on your weakest week does not count.'**
  String get cups_rules_week;

  /// No description provided for @cups_rules_day.
  ///
  /// In en, this message translates to:
  /// **'Of every seven days your weakest one does not count, from the second day on.'**
  String get cups_rules_day;

  /// No description provided for @cups_tippers.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nobody has tipped yet.} =1{1 player has tipped so far.} other{{count} players have tipped so far.}}'**
  String cups_tippers(int count);

  /// No description provided for @cups_invite.
  ///
  /// In en, this message translates to:
  /// **'Invite a player'**
  String get cups_invite;

  /// No description provided for @cups_invite_player.
  ///
  /// In en, this message translates to:
  /// **'Player'**
  String get cups_invite_player;

  /// No description provided for @cups_places.
  ///
  /// In en, this message translates to:
  /// **'{count} of {max} places are taken.'**
  String cups_places(int count, int max);

  /// No description provided for @cups_no_friends.
  ///
  /// In en, this message translates to:
  /// **'You have no friends here yet. Send them the link!'**
  String get cups_no_friends;

  /// No description provided for @cups_link_intro.
  ///
  /// In en, this message translates to:
  /// **'Send them this link. After signing up they will be in your cup.'**
  String get cups_link_intro;

  /// No description provided for @cups_invite_message.
  ///
  /// In en, this message translates to:
  /// **'Join my cup in Tipsterino: {cup}! It is free, and we do not play for real money. {link}'**
  String cups_invite_message(String cup, String link);

  /// No description provided for @cups_share_button.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get cups_share_button;

  /// No description provided for @cups_share.
  ///
  /// In en, this message translates to:
  /// **'The cup is over! {cup}, winner: {names}, {points} points. #Tipsterino'**
  String cups_share(String cup, String names, String points);

  /// No description provided for @cups_repeat.
  ///
  /// In en, this message translates to:
  /// **'Start the next edition'**
  String get cups_repeat;

  /// No description provided for @cups_call_off.
  ///
  /// In en, this message translates to:
  /// **'Call off the cup'**
  String get cups_call_off;

  /// No description provided for @cups_call_off_question.
  ///
  /// In en, this message translates to:
  /// **'Call off the cup? The other players will be told.'**
  String get cups_call_off_question;

  /// No description provided for @cups_leave.
  ///
  /// In en, this message translates to:
  /// **'Leave the cup'**
  String get cups_leave;

  /// No description provided for @cups_leave_question.
  ///
  /// In en, this message translates to:
  /// **'Leave the cup? Your points will be lost, and you cannot come back.'**
  String get cups_leave_question;

  /// No description provided for @cups_wins.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 cup won} other{{count} cups won}}'**
  String cups_wins(int count);

  /// No description provided for @cups_error_too_many.
  ///
  /// In en, this message translates to:
  /// **'You cannot organise more cups at the same time. Finish one first!'**
  String get cups_error_too_many;

  /// No description provided for @cups_error_full.
  ///
  /// In en, this message translates to:
  /// **'This cup is full.'**
  String get cups_error_full;

  /// No description provided for @cups_error_closed.
  ///
  /// In en, this message translates to:
  /// **'This cup has already started, nobody can join any more.'**
  String get cups_error_closed;

  /// No description provided for @cups_error_unavailable.
  ///
  /// In en, this message translates to:
  /// **'This player cannot be invited now.'**
  String get cups_error_unavailable;

  /// No description provided for @cups_landing_heading.
  ///
  /// In en, this message translates to:
  /// **'{name} invites you to a cup: {cup}'**
  String cups_landing_heading(String name, String cup);

  /// No description provided for @cups_landing_guest.
  ///
  /// In en, this message translates to:
  /// **'You will be in the cup right after signing up.'**
  String get cups_landing_guest;

  /// No description provided for @event_cup_body.
  ///
  /// In en, this message translates to:
  /// **'{code, select, invited{You are invited to this cup. Are you in?} started{The cup has started. Send your tips!} won{You won the cup! Your name is on it.} over{The cup is over. Your place: {place}.} called_off{This cup was called off.} other{Cup news}}'**
  String event_cup_body(String code, String place);

  /// No description provided for @guide_title.
  ///
  /// In en, this message translates to:
  /// **'Guide'**
  String get guide_title;

  /// No description provided for @guide_hint.
  ///
  /// In en, this message translates to:
  /// **'Shows you around the app in a few short steps'**
  String get guide_hint;

  /// No description provided for @guide_welcome_name.
  ///
  /// In en, this message translates to:
  /// **'Hi, {name}!'**
  String guide_welcome_name(String name);

  /// No description provided for @guide_welcome.
  ///
  /// In en, this message translates to:
  /// **'Hi!'**
  String get guide_welcome;

  /// No description provided for @guide_welcome_text.
  ///
  /// In en, this message translates to:
  /// **'In Tipsterino you tip on matches against your friends and the machine, without real money. Shall we look around? It takes half a minute.'**
  String get guide_welcome_text;

  /// No description provided for @guide_begin.
  ///
  /// In en, this message translates to:
  /// **'Let\'s start!'**
  String get guide_begin;

  /// No description provided for @guide_skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get guide_skip;

  /// No description provided for @guide_next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get guide_next;

  /// No description provided for @guide_play.
  ///
  /// In en, this message translates to:
  /// **'Here you play with others'**
  String get guide_play;

  /// No description provided for @guide_play_text.
  ///
  /// In en, this message translates to:
  /// **'Challenge a friend, or play against the machine! Neither needs any TippCoin.'**
  String get guide_play_text;

  /// No description provided for @guide_friends.
  ///
  /// In en, this message translates to:
  /// **'Bring your friends too!'**
  String get guide_friends;

  /// No description provided for @guide_friends_text.
  ///
  /// In en, this message translates to:
  /// **'Here you can search for them by name, or send them an invite link.'**
  String get guide_friends_text;

  /// No description provided for @guide_team.
  ///
  /// In en, this message translates to:
  /// **'Easier in a team'**
  String get guide_team;

  /// No description provided for @guide_team_together.
  ///
  /// In en, this message translates to:
  /// **'If you have a bad week, the others can still turn the weekly team match around.'**
  String get guide_team_together;

  /// No description provided for @guide_team_week_off.
  ///
  /// In en, this message translates to:
  /// **'If you miss a week, the others still play for the team.'**
  String get guide_team_week_off;

  /// No description provided for @guide_team_chat.
  ///
  /// In en, this message translates to:
  /// **'You can talk about the tips in the team chat.'**
  String get guide_team_chat;

  /// No description provided for @guide_team_xp.
  ///
  /// In en, this message translates to:
  /// **'If you win, everybody who tipped gets XP.'**
  String get guide_team_xp;

  /// No description provided for @guide_shop.
  ///
  /// In en, this message translates to:
  /// **'Playing with others pays off'**
  String get guide_shop;

  /// No description provided for @guide_shop_points.
  ///
  /// In en, this message translates to:
  /// **'A challenge, a team match or a game against the machine brings {game}, and {win} if you win.'**
  String guide_shop_points(String game, String win);

  /// No description provided for @guide_shop_items.
  ///
  /// In en, this message translates to:
  /// **'In the shop you can spend them on shirts, emoji and goal celebrations, for example.'**
  String get guide_shop_items;

  /// No description provided for @guide_shop_place.
  ///
  /// In en, this message translates to:
  /// **'You can open the shop from your profile.'**
  String get guide_shop_place;

  /// No description provided for @guide_shop_no_money.
  ///
  /// In en, this message translates to:
  /// **'Nothing can be bought with money, and what you have collected does not expire.'**
  String get guide_shop_no_money;

  /// No description provided for @guide_ticket.
  ///
  /// In en, this message translates to:
  /// **'You can build tickets too'**
  String get guide_ticket;

  /// No description provided for @guide_ticket_text.
  ///
  /// In en, this message translates to:
  /// **'Tap an odds, and it is on your slip. Tickets need TippCoin, and you can pick up a little more every day.'**
  String get guide_ticket_text;

  /// No description provided for @guide_start.
  ///
  /// In en, this message translates to:
  /// **'Let the game begin!'**
  String get guide_start;

  /// No description provided for @guide_start_machine.
  ///
  /// In en, this message translates to:
  /// **'You can play against the machine right now.'**
  String get guide_start_machine;

  /// No description provided for @guide_start_steps.
  ///
  /// In en, this message translates to:
  /// **'“First steps” shows what else is worth trying.'**
  String get guide_start_steps;

  /// No description provided for @guide_start_again.
  ///
  /// In en, this message translates to:
  /// **'You can restart this guide from the settings at any time.'**
  String get guide_start_again;

  /// No description provided for @guide_play_machine.
  ///
  /// In en, this message translates to:
  /// **'Play the machine'**
  String get guide_play_machine;

  /// No description provided for @guide_look_around.
  ///
  /// In en, this message translates to:
  /// **'Look around'**
  String get guide_look_around;

  /// No description provided for @guide_progress.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {count}'**
  String guide_progress(int step, int count);

  /// No description provided for @shirt_title.
  ///
  /// In en, this message translates to:
  /// **'My shirt'**
  String get shirt_title;

  /// No description provided for @shirt_design.
  ///
  /// In en, this message translates to:
  /// **'Design a shirt'**
  String get shirt_design;

  /// No description provided for @shirt_change.
  ///
  /// In en, this message translates to:
  /// **'Change my shirt'**
  String get shirt_change;

  /// No description provided for @shirt_pattern.
  ///
  /// In en, this message translates to:
  /// **'Pattern'**
  String get shirt_pattern;

  /// No description provided for @shirt_colors.
  ///
  /// In en, this message translates to:
  /// **'Colours'**
  String get shirt_colors;

  /// No description provided for @shirt_save.
  ///
  /// In en, this message translates to:
  /// **'Save the shirt'**
  String get shirt_save;

  /// No description provided for @shirt_saved.
  ///
  /// In en, this message translates to:
  /// **'Done, this is your shirt now!'**
  String get shirt_saved;

  /// No description provided for @shirt_remove.
  ///
  /// In en, this message translates to:
  /// **'Take the shirt off'**
  String get shirt_remove;

  /// No description provided for @shirt_not_allowed.
  ///
  /// In en, this message translates to:
  /// **'You can’t design a new shirt right now. The one you have stays.'**
  String get shirt_not_allowed;

  /// No description provided for @shirt_load_error.
  ///
  /// In en, this message translates to:
  /// **'The shirt could not be loaded.'**
  String get shirt_load_error;

  /// No description provided for @shirt_where.
  ///
  /// In en, this message translates to:
  /// **'Your shirt shows on your profile, in challenges, in cups and in your team, with your nickname on the back. Whoever sees your avatar sees your shirt too.'**
  String get shirt_where;

  /// No description provided for @shirt_number.
  ///
  /// In en, this message translates to:
  /// **'Number {number}'**
  String shirt_number(int number);

  /// No description provided for @shirt_number_less.
  ///
  /// In en, this message translates to:
  /// **'Lower number'**
  String get shirt_number_less;

  /// No description provided for @shirt_number_more.
  ///
  /// In en, this message translates to:
  /// **'Higher number'**
  String get shirt_number_more;

  /// No description provided for @shirt_pattern_name.
  ///
  /// In en, this message translates to:
  /// **'{pattern, select, plain{Plain} stripes{Stripes} hoops{Hoops} halves{Halves} sash{Sash} checks{Checks} chevron{Chevron} band{Chest band} lightning{Lightning} rays{Sun rays} other{?}}'**
  String shirt_pattern_name(String pattern);

  /// No description provided for @shirt_color.
  ///
  /// In en, this message translates to:
  /// **'{color, select, red{Red} burgundy{Burgundy} orange{Orange} yellow{Yellow} green{Green} teal{Teal} sky{Sky blue} blue{Blue} purple{Purple} pink{Pink} white{White} black{Black} other{?}}'**
  String shirt_color(String color);

  /// No description provided for @shirt_part.
  ///
  /// In en, this message translates to:
  /// **'{part, select, main{Base} pattern{Pattern} sleeves{Sleeves and collar} other{?}}'**
  String shirt_part(String part);

  /// No description provided for @gifts_title.
  ///
  /// In en, this message translates to:
  /// **'My gifts'**
  String get gifts_title;

  /// No description provided for @gifts_intro.
  ///
  /// In en, this message translates to:
  /// **'A new gift comes on the first day of every month: an avatar or a goal celebration. What is yours stays yours.'**
  String get gifts_intro;

  /// No description provided for @gifts_of_month.
  ///
  /// In en, this message translates to:
  /// **'Monthly gift: {month}'**
  String gifts_of_month(String month);

  /// No description provided for @gifts_arrived.
  ///
  /// In en, this message translates to:
  /// **'Your {month} gift is here!'**
  String gifts_arrived(String month);

  /// No description provided for @gifts_avatar.
  ///
  /// In en, this message translates to:
  /// **'Avatar'**
  String get gifts_avatar;

  /// No description provided for @gifts_celebration.
  ///
  /// In en, this message translates to:
  /// **'Goal celebration: it plays at the end of the challenges you win, and your opponent sees it too.'**
  String get gifts_celebration;

  /// No description provided for @gifts_use_avatar.
  ///
  /// In en, this message translates to:
  /// **'Make it my avatar'**
  String get gifts_use_avatar;

  /// No description provided for @gifts_use_celebration.
  ///
  /// In en, this message translates to:
  /// **'Celebrate with this'**
  String get gifts_use_celebration;

  /// No description provided for @gifts_stop_celebration.
  ///
  /// In en, this message translates to:
  /// **'Stop celebrating with this'**
  String get gifts_stop_celebration;

  /// No description provided for @gifts_later.
  ///
  /// In en, this message translates to:
  /// **'Keep it for later'**
  String get gifts_later;

  /// No description provided for @gifts_avatar_used.
  ///
  /// In en, this message translates to:
  /// **'This is your avatar now. You can choose another one on your profile at any time.'**
  String get gifts_avatar_used;

  /// No description provided for @gifts_forever.
  ///
  /// In en, this message translates to:
  /// **'This one stays yours.'**
  String get gifts_forever;

  /// No description provided for @gifts_coming.
  ///
  /// In en, this message translates to:
  /// **'This gift comes on the first of {month}.'**
  String gifts_coming(String month);

  /// No description provided for @gifts_missed.
  ///
  /// In en, this message translates to:
  /// **'You missed this one.'**
  String get gifts_missed;

  /// No description provided for @gifts_used.
  ///
  /// In en, this message translates to:
  /// **'In use'**
  String get gifts_used;

  /// No description provided for @gifts_load_error.
  ///
  /// In en, this message translates to:
  /// **'Your gifts could not be loaded.'**
  String get gifts_load_error;

  /// No description provided for @gift_name.
  ///
  /// In en, this message translates to:
  /// **'{gift, select, polar{Polar bear keeper} slide{Knee slide} panda{Panda referee} ducks{Ducks on the pitch} lion{Lion champion} seal{Juggling seal} tiger{Tiger striker} other{?}}'**
  String gift_name(String gift);

  /// No description provided for @gifts_club_grade.
  ///
  /// In en, this message translates to:
  /// **'{grade, select, bronze{Bronze member} silver{Silver member} gold{Gold member} other{Member}}'**
  String gifts_club_grade(String grade);

  /// No description provided for @gifts_club_months.
  ///
  /// In en, this message translates to:
  /// **'{months, plural, one{for 1 month} other{for {months} months}}'**
  String gifts_club_months(int months);

  /// No description provided for @gifts_club_show.
  ///
  /// In en, this message translates to:
  /// **'Show my badge on my profile'**
  String get gifts_club_show;

  /// No description provided for @tip_helper_title.
  ///
  /// In en, this message translates to:
  /// **'Tip helper'**
  String get tip_helper_title;

  /// No description provided for @tip_helper_info.
  ///
  /// In en, this message translates to:
  /// **'Short facts under the matches while you tip'**
  String get tip_helper_info;

  /// No description provided for @tip_helper_place.
  ///
  /// In en, this message translates to:
  /// **'No. {rank} in the table, the opponent is No. {other}.'**
  String tip_helper_place(int rank, int other);

  /// No description provided for @tip_helper_run.
  ///
  /// In en, this message translates to:
  /// **'{run, select, allWon{won all of the last 5 matches.} fourWon{won 4 of the last 5 matches.} unbeaten{unbeaten in the last 5 matches.} allLost{lost all of the last 5 matches.} fourLost{lost 4 of the last 5 matches.} winless{no win in the last 5 matches.} other{}}'**
  String tip_helper_run(String run);

  /// No description provided for @tip_helper_absent.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{one player is surely out.} other{{count} players are surely out.}}'**
  String tip_helper_absent(int count);

  /// No description provided for @tip_helper_own_team.
  ///
  /// In en, this message translates to:
  /// **'{hits, plural, =0{none of your {tips} tips on their win was right.} =1{one of your {tips} tips on their win was right.} other{{hits} of your {tips} tips on their win were right.}}'**
  String tip_helper_own_team(int hits, int tips);

  /// No description provided for @tip_helper_own_league.
  ///
  /// In en, this message translates to:
  /// **'{hits, plural, =0{None of your {tips} tips in this league was right.} =1{One of your {tips} tips in this league was right.} other{{hits} of your {tips} tips in this league were right.}}'**
  String tip_helper_own_league(int hits, int tips);

  /// No description provided for @membership_title.
  ///
  /// In en, this message translates to:
  /// **'Club membership'**
  String get membership_title;

  /// No description provided for @membership_open.
  ///
  /// In en, this message translates to:
  /// **'More games with a membership'**
  String get membership_open;

  /// No description provided for @membership_for_members.
  ///
  /// In en, this message translates to:
  /// **'For members'**
  String get membership_for_members;

  /// No description provided for @membership_headline.
  ///
  /// In en, this message translates to:
  /// **'Play more with your friends!'**
  String get membership_headline;

  /// No description provided for @membership_intro.
  ///
  /// In en, this message translates to:
  /// **'As a member you play more games a day, and you can organise the cup.'**
  String get membership_intro;

  /// No description provided for @membership_gives.
  ///
  /// In en, this message translates to:
  /// **'What you get'**
  String get membership_gives;

  /// No description provided for @membership_yours.
  ///
  /// In en, this message translates to:
  /// **'All of this is yours'**
  String get membership_yours;

  /// No description provided for @membership_machine.
  ///
  /// In en, this message translates to:
  /// **'Games against the machine'**
  String get membership_machine;

  /// No description provided for @membership_challenges.
  ///
  /// In en, this message translates to:
  /// **'Challenges you start'**
  String get membership_challenges;

  /// No description provided for @membership_daily.
  ///
  /// In en, this message translates to:
  /// **'a day'**
  String get membership_daily;

  /// No description provided for @membership_free.
  ///
  /// In en, this message translates to:
  /// **'{count} for free'**
  String membership_free(int count);

  /// No description provided for @membership_cups.
  ///
  /// In en, this message translates to:
  /// **'Organise your own cups'**
  String get membership_cups;

  /// No description provided for @membership_cups_hint.
  ///
  /// In en, this message translates to:
  /// **'Your friends play in them for free.'**
  String get membership_cups_hint;

  /// No description provided for @membership_shirt.
  ///
  /// In en, this message translates to:
  /// **'Design your own shirt'**
  String get membership_shirt;

  /// No description provided for @membership_gifts.
  ///
  /// In en, this message translates to:
  /// **'A new gift every month'**
  String get membership_gifts;

  /// No description provided for @membership_badge.
  ///
  /// In en, this message translates to:
  /// **'And a member badge on your profile'**
  String get membership_badge;

  /// No description provided for @membership_past.
  ///
  /// In en, this message translates to:
  /// **'It also tells about your own earlier tips.'**
  String get membership_past;

  /// No description provided for @membership_fair_title.
  ///
  /// In en, this message translates to:
  /// **'Fair play'**
  String get membership_fair_title;

  /// No description provided for @membership_paid.
  ///
  /// In en, this message translates to:
  /// **'{interval, select, year{a year} other{a month}}'**
  String membership_paid(String interval);

  /// No description provided for @membership_fair.
  ///
  /// In en, this message translates to:
  /// **'It gives no TippCoin and no advantage in the rankings. Accepting challenges and joining cups stays free for everybody.'**
  String get membership_fair;

  /// No description provided for @membership_price.
  ///
  /// In en, this message translates to:
  /// **'Choose one'**
  String get membership_price;

  /// No description provided for @membership_market.
  ///
  /// In en, this message translates to:
  /// **'{market, select, hu{Hungary} other{Another country}}'**
  String membership_market(String market);

  /// No description provided for @membership_interval.
  ///
  /// In en, this message translates to:
  /// **'{interval, select, year{Yearly membership} other{Monthly membership}}'**
  String membership_interval(String interval);

  /// No description provided for @membership_per_month.
  ///
  /// In en, this message translates to:
  /// **'about {price} a month'**
  String membership_per_month(String price);

  /// No description provided for @membership_renews.
  ///
  /// In en, this message translates to:
  /// **'{interval, select, year{It renews every year until you cancel.} other{It renews every month until you cancel.}} You can cancel at any time and stay a member until the end of the paid period.'**
  String membership_renews(String interval);

  /// No description provided for @membership_only_hungary.
  ///
  /// In en, this message translates to:
  /// **'For now it can only be bought with a billing address in Hungary.'**
  String get membership_only_hungary;

  /// No description provided for @membership_consent.
  ///
  /// In en, this message translates to:
  /// **'I accept the terms and ask for the membership to start right away. I can withdraw within 14 days of the purchase without giving a reason and get the full price back.'**
  String get membership_consent;

  /// No description provided for @membership_pay.
  ///
  /// In en, this message translates to:
  /// **'Order with obligation to pay'**
  String get membership_pay;

  /// No description provided for @membership_stripe.
  ///
  /// In en, this message translates to:
  /// **'You pay on the page of Stripe. We do not see your card details.'**
  String get membership_stripe;

  /// No description provided for @membership_member.
  ///
  /// In en, this message translates to:
  /// **'You are a member'**
  String get membership_member;

  /// No description provided for @membership_welcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome to the club!'**
  String get membership_welcome;

  /// No description provided for @membership_renews_on.
  ///
  /// In en, this message translates to:
  /// **'Renews on {date}'**
  String membership_renews_on(String date);

  /// No description provided for @membership_ends.
  ///
  /// In en, this message translates to:
  /// **'Cancelled. You are a member until {date}'**
  String membership_ends(String date);

  /// No description provided for @membership_payment_failed.
  ///
  /// In en, this message translates to:
  /// **'Your card could not be charged for the renewal. Please check it to stay a member.'**
  String get membership_payment_failed;

  /// No description provided for @membership_manage_info.
  ///
  /// In en, this message translates to:
  /// **'You can change your card and cancel the membership on the page of Stripe.'**
  String get membership_manage_info;

  /// No description provided for @membership_manage.
  ///
  /// In en, this message translates to:
  /// **'Card and cancellation'**
  String get membership_manage;

  /// No description provided for @membership_withdraw_section.
  ///
  /// In en, this message translates to:
  /// **'Changed your mind?'**
  String get membership_withdraw_section;

  /// No description provided for @membership_withdraw_info.
  ///
  /// In en, this message translates to:
  /// **'You can withdraw from the purchase without giving a reason until the end of {date}. The membership ends right away and you get the full price back.'**
  String membership_withdraw_info(String date);

  /// No description provided for @membership_withdraw.
  ///
  /// In en, this message translates to:
  /// **'Withdraw from the purchase'**
  String get membership_withdraw;

  /// No description provided for @membership_withdraw_title.
  ///
  /// In en, this message translates to:
  /// **'Withdraw from the purchase?'**
  String get membership_withdraw_title;

  /// No description provided for @membership_withdraw_body.
  ///
  /// In en, this message translates to:
  /// **'Your membership ends now. The money goes back to the card you paid with, which can take a few days.'**
  String get membership_withdraw_body;

  /// No description provided for @membership_withdraw_keep.
  ///
  /// In en, this message translates to:
  /// **'Stay a member'**
  String get membership_withdraw_keep;

  /// No description provided for @membership_withdraw_confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm withdrawal'**
  String get membership_withdraw_confirm;

  /// No description provided for @membership_withdrawn.
  ///
  /// In en, this message translates to:
  /// **'Your membership ended and the money is on its way back.'**
  String get membership_withdrawn;

  /// No description provided for @membership_processing.
  ///
  /// In en, this message translates to:
  /// **'Your payment is still being processed. Please check again in a few minutes.'**
  String get membership_processing;

  /// No description provided for @membership_unavailable.
  ///
  /// In en, this message translates to:
  /// **'The membership is not available right now.'**
  String get membership_unavailable;

  /// No description provided for @membership_load_error.
  ///
  /// In en, this message translates to:
  /// **'The membership could not be loaded.'**
  String get membership_load_error;

  /// No description provided for @membership_error_member.
  ///
  /// In en, this message translates to:
  /// **'You are already a member.'**
  String get membership_error_member;

  /// No description provided for @membership_error_too_late.
  ///
  /// In en, this message translates to:
  /// **'The time for withdrawal is over. You can cancel the membership at any time.'**
  String get membership_error_too_late;

  /// No description provided for @cups_members_only.
  ///
  /// In en, this message translates to:
  /// **'Members can organise cups. If you are invited to one, you play for free.'**
  String get cups_members_only;

  /// No description provided for @delete_account_effect_membership.
  ///
  /// In en, this message translates to:
  /// **'Your membership ends right away, and the remaining time is not refunded.'**
  String get delete_account_effect_membership;

  /// No description provided for @load_error.
  ///
  /// In en, this message translates to:
  /// **'Could not load this'**
  String get load_error;

  /// No description provided for @load_error_hint.
  ///
  /// In en, this message translates to:
  /// **'Check your internet connection and try again.'**
  String get load_error_hint;

  /// No description provided for @robot_load_error.
  ///
  /// In en, this message translates to:
  /// **'Oops, the ball went out!'**
  String get robot_load_error;

  /// No description provided for @robot_quiet.
  ///
  /// In en, this message translates to:
  /// **'Even the bench is asleep…'**
  String get robot_quiet;

  /// No description provided for @tickets_empty_hint.
  ///
  /// In en, this message translates to:
  /// **'Pick a match and make your tip!'**
  String get tickets_empty_hint;

  /// No description provided for @ticket_tips_won.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 tip has already come in.} other{{count} tips have already come in.}}'**
  String ticket_tips_won(int count);

  /// No description provided for @ticket_tips_won_of.
  ///
  /// In en, this message translates to:
  /// **'{count} of {total} tips came in.'**
  String ticket_tips_won_of(int count, int total);

  /// No description provided for @friends_empty_title.
  ///
  /// In en, this message translates to:
  /// **'No friends yet'**
  String get friends_empty_title;

  /// No description provided for @challenges_empty_hint.
  ///
  /// In en, this message translates to:
  /// **'Challenge a friend!'**
  String get challenges_empty_hint;

  /// No description provided for @play_closed_empty_hint.
  ///
  /// In en, this message translates to:
  /// **'Your first finished game will show up here.'**
  String get play_closed_empty_hint;

  /// No description provided for @chat_empty_hint.
  ///
  /// In en, this message translates to:
  /// **'Send the first one!'**
  String get chat_empty_hint;

  /// docs/core_logic/surprises.md
  ///
  /// In en, this message translates to:
  /// **'Frannie|Neil|Lily'**
  String get surprise_names;

  /// Three real players or coaches a line, by name or nickname. Need not match the other languages.
  ///
  /// In en, this message translates to:
  /// **'Pelé|Maradona|Cruyff\nMessi|Ronaldo|Neymar\nBest|Charlton|Law\nMoore|Hurst|Banks\nZizou|CR7|Fenomeno\nKaiser|Bomber|The Flea\nFerguson|Mourinho|Klopp\nClough|Shankly|Busby\nBeckham|Scholes|Keane\nHenry|Bergkamp|Vieira\nGerrard|Lampard|Rooney\nYashin|Buffon|Neuer\nPuskás|Kocsis|Czibor\nShearer|Lineker|Kane'**
  String get surprise_players;

  /// Three pieces a line that read as one sentence. Need not match the other languages.
  ///
  /// In en, this message translates to:
  /// **'That was|not|offside!\nOne|more|game!\nRef!|Need|glasses?\nWho saw|the|ball?\nShh!|Keeper|asleep\nThe duck|was|here\nPost!|Post|again!\nNearly|a|goal!\nJust|five|minutes!\nNot|a bug,|a dummy!\nHi mum,|I’m on|telly!\nWe|nearly|won!\nBest|seat|here\nSnacks|before|tactics\n4-4-2|or|4-3-3?\nLook|behind|you!\nIs it|half-time|yet?\nFootball|is|fun!\nWarm up|your|thumbs\nStill|in|this!\nMore|tea,|anyone?\nCheer|with|me!'**
  String get surprise_sentences;

  /// month-day=three pieces. Matches and events known all over the world. Need not match the other languages.
  ///
  /// In en, this message translates to:
  /// **'01-01=Happy|New|Year!\n02-14=I love|this|game\n04-01=This is|not|a joke\n05-25=Istanbul|2005|3 : 3\n05-26=Barcelona|1999|90+3\n06-21=Mexico City|1970|4 : 1\n06-22=The Hand|of God|1986\n07-08=Brazil|1 : 7|2014\n07-10=Rose Bowl|90,185|1999\n07-13=The first|World Cup|1930\n07-16=Maracanã|1950|1 : 2\n07-30=Wembley|1966|4 : 2\n11-30=The first|match ever|1872\n12-18=Lusail|2022|3 : 3\n12-25=Happy|holidays|to you!\n12-31=Same|place|next year!'**
  String get surprise_days;

  /// No description provided for @surprise_cheer.
  ///
  /// In en, this message translates to:
  /// **'Go {first},\n{second} and {third}!'**
  String surprise_cheer(String first, String second, String third);

  /// No description provided for @surprise_records.
  ///
  /// In en, this message translates to:
  /// **'HIGH SCORES'**
  String get surprise_records;

  /// No description provided for @surprise_quack.
  ///
  /// In en, this message translates to:
  /// **'Quack!'**
  String get surprise_quack;

  /// No description provided for @surprise_robot_poked.
  ///
  /// In en, this message translates to:
  /// **'Hey!\nThat tickles!\nWill you stop it?\nOkay, I’ll tell you a secret…'**
  String get surprise_robot_poked;

  /// No description provided for @surprise_robot_secret.
  ///
  /// In en, this message translates to:
  /// **'{first}, {second} and {third} taught me football.'**
  String surprise_robot_secret(String first, String second, String third);

  /// No description provided for @surprise_robot_again.
  ///
  /// In en, this message translates to:
  /// **'What did you expect? There can’t always be a surprise!\nNo secrets today. Just a robot.\nI’m out of secrets. I’ll collect some more.\nYou again? Fine, I’m glad to see you.'**
  String get surprise_robot_again;

  /// No description provided for @surprise_robot_kind.
  ///
  /// In en, this message translates to:
  /// **'My developer is glad you’re here. So am I.\nA human dreamt me up, and thinks I turned out well.\nEvery button here was made with love.\nThank you for playing! All of this is made for you.\nLike something? Tell my developer, it will be a happy day!'**
  String get surprise_robot_kind;

  /// No description provided for @og_name.
  ///
  /// In en, this message translates to:
  /// **'OG Duck'**
  String get og_name;

  /// No description provided for @og_badge_hint.
  ///
  /// In en, this message translates to:
  /// **'Here from the start.'**
  String get og_badge_hint;

  /// No description provided for @og_not_sold.
  ///
  /// In en, this message translates to:
  /// **'Not for sale. First players only.'**
  String get og_not_sold;

  /// No description provided for @og_surprise.
  ///
  /// In en, this message translates to:
  /// **'Surprise'**
  String get og_surprise;

  /// No description provided for @og_someone.
  ///
  /// In en, this message translates to:
  /// **'Someone’s in there!'**
  String get og_someone;

  /// No description provided for @og_card_hint.
  ///
  /// In en, this message translates to:
  /// **'See who is in the ice!'**
  String get og_card_hint;

  /// No description provided for @og_ice_0.
  ///
  /// In en, this message translates to:
  /// **'Tap the ice to set them free!'**
  String get og_ice_0;

  /// No description provided for @og_ice_1.
  ///
  /// In en, this message translates to:
  /// **'It’s cracking! Two more!'**
  String get og_ice_1;

  /// No description provided for @og_ice_2.
  ///
  /// In en, this message translates to:
  /// **'Almost out!'**
  String get og_ice_2;

  /// No description provided for @og_won_title.
  ///
  /// In en, this message translates to:
  /// **'You’re an OG Duck!'**
  String get og_won_title;

  /// No description provided for @og_won_text.
  ///
  /// In en, this message translates to:
  /// **'You’ve been here from the start. This shirt and badge are yours forever, and no one can ever buy them.'**
  String get og_won_text;

  /// No description provided for @og_wear.
  ///
  /// In en, this message translates to:
  /// **'Put the shirt on'**
  String get og_wear;

  /// No description provided for @og_later.
  ///
  /// In en, this message translates to:
  /// **'Save it for later'**
  String get og_later;

  /// No description provided for @room_title.
  ///
  /// In en, this message translates to:
  /// **'Changing room'**
  String get room_title;

  /// No description provided for @room_open.
  ///
  /// In en, this message translates to:
  /// **'Change your avatar and shirt in the changing room'**
  String get room_open;

  /// No description provided for @room_load_error.
  ///
  /// In en, this message translates to:
  /// **'The changing room could not be loaded.'**
  String get room_load_error;

  /// No description provided for @room_shelves.
  ///
  /// In en, this message translates to:
  /// **'Shelves'**
  String get room_shelves;

  /// No description provided for @room_shirt.
  ///
  /// In en, this message translates to:
  /// **'Shirt'**
  String get room_shirt;

  /// No description provided for @room_hats.
  ///
  /// In en, this message translates to:
  /// **'Your hats'**
  String get room_hats;

  /// No description provided for @room_hat_none.
  ///
  /// In en, this message translates to:
  /// **'No hat'**
  String get room_hat_none;

  /// No description provided for @room_badge.
  ///
  /// In en, this message translates to:
  /// **'Badge'**
  String get room_badge;

  /// No description provided for @room_mix.
  ///
  /// In en, this message translates to:
  /// **'Mix it!'**
  String get room_mix;

  /// No description provided for @room_undo.
  ///
  /// In en, this message translates to:
  /// **'Bring back the previous one'**
  String get room_undo;

  /// No description provided for @room_shirt_own.
  ///
  /// In en, this message translates to:
  /// **'Your own shirt'**
  String get room_shirt_own;

  /// No description provided for @room_shirt_none.
  ///
  /// In en, this message translates to:
  /// **'No shirt'**
  String get room_shirt_none;

  /// No description provided for @room_title_none.
  ///
  /// In en, this message translates to:
  /// **'No title'**
  String get room_title_none;

  /// No description provided for @room_gift.
  ///
  /// In en, this message translates to:
  /// **'gift'**
  String get room_gift;

  /// No description provided for @room_locked.
  ///
  /// In en, this message translates to:
  /// **'You get this at level {level}.'**
  String room_locked(int level);

  /// No description provided for @room_badge_first.
  ///
  /// In en, this message translates to:
  /// **'This one goes on your avatar. Pick a badge!'**
  String get room_badge_first;

  /// No description provided for @room_badge_other.
  ///
  /// In en, this message translates to:
  /// **'This one goes under your name. Pick a badge!'**
  String get room_badge_other;

  /// No description provided for @room_badge_on_avatar.
  ///
  /// In en, this message translates to:
  /// **'on avatar'**
  String get room_badge_on_avatar;

  /// No description provided for @room_badge_under_name.
  ///
  /// In en, this message translates to:
  /// **'under name'**
  String get room_badge_under_name;

  /// No description provided for @room_badge_place.
  ///
  /// In en, this message translates to:
  /// **'Place of badge {number}'**
  String room_badge_place(int number);

  /// No description provided for @room_badges_empty.
  ///
  /// In en, this message translates to:
  /// **'You have no badge yet. Once you earn one, you can pin it here.'**
  String get room_badges_empty;

  /// No description provided for @shirt_delete.
  ///
  /// In en, this message translates to:
  /// **'Delete the shirt'**
  String get shirt_delete;

  /// No description provided for @shirt_deleted.
  ///
  /// In en, this message translates to:
  /// **'You deleted the shirt.'**
  String get shirt_deleted;

  /// No description provided for @play_tip_games.
  ///
  /// In en, this message translates to:
  /// **'Prediction games'**
  String get play_tip_games;

  /// No description provided for @play_tip_games_hint.
  ///
  /// In en, this message translates to:
  /// **'They last until the matches end.'**
  String get play_tip_games_hint;

  /// No description provided for @play_quick_games.
  ///
  /// In en, this message translates to:
  /// **'Quick games'**
  String get play_quick_games;

  /// No description provided for @play_quick_games_hint.
  ///
  /// In en, this message translates to:
  /// **'A few minutes, and you have the result.'**
  String get play_quick_games_hint;

  /// No description provided for @penalty_title.
  ///
  /// In en, this message translates to:
  /// **'Penalty duel'**
  String get penalty_title;

  /// No description provided for @penalty_hint.
  ///
  /// In en, this message translates to:
  /// **'Five shots, five dives. Can you fool the keeper?'**
  String get penalty_hint;

  /// No description provided for @penalty_tag_time.
  ///
  /// In en, this message translates to:
  /// **'1 minute'**
  String get penalty_tag_time;

  /// No description provided for @penalty_tag_players.
  ///
  /// In en, this message translates to:
  /// **'2 players'**
  String get penalty_tag_players;

  /// No description provided for @penalty_tag_bluff.
  ///
  /// In en, this message translates to:
  /// **'Bluff'**
  String get penalty_tag_bluff;

  /// No description provided for @penalty_opponents.
  ///
  /// In en, this message translates to:
  /// **'Who do you play against?'**
  String get penalty_opponents;

  /// No description provided for @penalty_machine.
  ///
  /// In en, this message translates to:
  /// **'Machine'**
  String get penalty_machine;

  /// No description provided for @penalty_machine_ready.
  ///
  /// In en, this message translates to:
  /// **'Always has time'**
  String get penalty_machine_ready;

  /// No description provided for @penalty_machine_used.
  ///
  /// In en, this message translates to:
  /// **'No more duels against the machine today'**
  String get penalty_machine_used;

  /// No description provided for @penalty_play.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get penalty_play;

  /// No description provided for @penalty_is_here.
  ///
  /// In en, this message translates to:
  /// **'Here now'**
  String get penalty_is_here;

  /// No description provided for @penalty_is_away.
  ///
  /// In en, this message translates to:
  /// **'Not here now'**
  String get penalty_is_away;

  /// No description provided for @penalty_live.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get penalty_live;

  /// No description provided for @penalty_send.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get penalty_send;

  /// No description provided for @penalty_away_hint.
  ///
  /// In en, this message translates to:
  /// **'If your friend is not here, you take your shots in advance and they answer later.'**
  String get penalty_away_hint;

  /// No description provided for @penalty_no_friends.
  ///
  /// In en, this message translates to:
  /// **'You can play against friends too. Add someone!'**
  String get penalty_no_friends;

  /// No description provided for @penalty_add_friend.
  ///
  /// In en, this message translates to:
  /// **'Find a friend'**
  String get penalty_add_friend;

  /// No description provided for @penalty_load_error.
  ///
  /// In en, this message translates to:
  /// **'The duel could not be loaded.'**
  String get penalty_load_error;

  /// No description provided for @penalty_not_found.
  ///
  /// In en, this message translates to:
  /// **'This duel is not available any more.'**
  String get penalty_not_found;

  /// No description provided for @penalty_error_limit.
  ///
  /// In en, this message translates to:
  /// **'You can play at most {limit} duels against the machine a day.'**
  String penalty_error_limit(int limit);

  /// No description provided for @penalty_error_open.
  ///
  /// In en, this message translates to:
  /// **'You two already have an open duel. Finish that one first!'**
  String get penalty_error_open;

  /// No description provided for @penalty_error_declined.
  ///
  /// In en, this message translates to:
  /// **'You cannot invite this friend again today. Try tomorrow!'**
  String get penalty_error_declined;

  /// No description provided for @penalty_error_away.
  ///
  /// In en, this message translates to:
  /// **'{name} is not available live now. Send them your shots!'**
  String penalty_error_away(String name);

  /// No description provided for @penalty_direction.
  ///
  /// In en, this message translates to:
  /// **'{direction, select, left{Left} right{Right} other{Middle}}'**
  String penalty_direction(String direction);

  /// No description provided for @penalty_shoot_to.
  ///
  /// In en, this message translates to:
  /// **'{direction, select, left{Shoot left} right{Shoot right} other{Shoot to the middle}}'**
  String penalty_shoot_to(String direction);

  /// No description provided for @penalty_dive_to.
  ///
  /// In en, this message translates to:
  /// **'{direction, select, left{Dive left} right{Dive right} other{Stay in the middle}}'**
  String penalty_dive_to(String direction);

  /// No description provided for @penalty_you_shoot.
  ///
  /// In en, this message translates to:
  /// **'You shoot!'**
  String get penalty_you_shoot;

  /// No description provided for @penalty_you_dive.
  ///
  /// In en, this message translates to:
  /// **'You are the keeper!'**
  String get penalty_you_dive;

  /// No description provided for @penalty_sudden.
  ///
  /// In en, this message translates to:
  /// **'Every kick counts now'**
  String get penalty_sudden;

  /// No description provided for @penalty_they_shoot.
  ///
  /// In en, this message translates to:
  /// **'{name} shoots'**
  String penalty_they_shoot(String name);

  /// No description provided for @penalty_hint_title.
  ///
  /// In en, this message translates to:
  /// **'Give the keeper a hint!'**
  String get penalty_hint_title;

  /// No description provided for @penalty_hint_text.
  ///
  /// In en, this message translates to:
  /// **'Will you tell the truth or trick them? You do not have to say anything.'**
  String get penalty_hint_text;

  /// No description provided for @penalty_hint_say.
  ///
  /// In en, this message translates to:
  /// **'“{direction, select, left{Left} right{Right} other{Middle}}!”'**
  String penalty_hint_say(String direction);

  /// No description provided for @penalty_shoot_title.
  ///
  /// In en, this message translates to:
  /// **'Where do you shoot?'**
  String get penalty_shoot_title;

  /// No description provided for @penalty_sent_text.
  ///
  /// In en, this message translates to:
  /// **'You both take all five shots, so it can end in a draw.'**
  String get penalty_sent_text;

  /// No description provided for @penalty_dive_title.
  ///
  /// In en, this message translates to:
  /// **'Which way do you dive?'**
  String get penalty_dive_title;

  /// No description provided for @penalty_hinted.
  ///
  /// In en, this message translates to:
  /// **'{name} says it goes {direction, select, left{left} right{right} other{to the middle}}. Do you believe it?'**
  String penalty_hinted(String direction, String name);

  /// No description provided for @penalty_hinted_machine.
  ///
  /// In en, this message translates to:
  /// **'The machine says it goes {direction, select, left{left} right{right} other{to the middle}}. Do you believe it?'**
  String penalty_hinted_machine(String direction);

  /// No description provided for @penalty_not_hinted.
  ///
  /// In en, this message translates to:
  /// **'{name} does not tell where it goes.'**
  String penalty_not_hinted(String name);

  /// No description provided for @penalty_not_hinted_machine.
  ///
  /// In en, this message translates to:
  /// **'The machine does not tell where it goes.'**
  String get penalty_not_hinted_machine;

  /// No description provided for @penalty_say_shoot.
  ///
  /// In en, this message translates to:
  /// **'I shoot {direction, select, left{left} right{right} other{to the middle}}!'**
  String penalty_say_shoot(String direction);

  /// No description provided for @penalty_say_nothing.
  ///
  /// In en, this message translates to:
  /// **'Hm, where should I shoot?'**
  String get penalty_say_nothing;

  /// No description provided for @penalty_say_choosing.
  ///
  /// In en, this message translates to:
  /// **'Still choosing…'**
  String get penalty_say_choosing;

  /// No description provided for @penalty_say_1.
  ///
  /// In en, this message translates to:
  /// **'Come on, then!'**
  String get penalty_say_1;

  /// No description provided for @penalty_say_2.
  ///
  /// In en, this message translates to:
  /// **'I know where you will shoot.'**
  String get penalty_say_2;

  /// No description provided for @penalty_say_3.
  ///
  /// In en, this message translates to:
  /// **'This one is mine!'**
  String get penalty_say_3;

  /// No description provided for @penalty_say_4.
  ///
  /// In en, this message translates to:
  /// **'I will save it, you will see.'**
  String get penalty_say_4;

  /// No description provided for @penalty_say_5.
  ///
  /// In en, this message translates to:
  /// **'Nervous?'**
  String get penalty_say_5;

  /// No description provided for @penalty_robot_1.
  ///
  /// In en, this message translates to:
  /// **'I can see it in your eyes!'**
  String get penalty_robot_1;

  /// No description provided for @penalty_robot_2.
  ///
  /// In en, this message translates to:
  /// **'You will never score here!'**
  String get penalty_robot_2;

  /// No description provided for @penalty_robot_3.
  ///
  /// In en, this message translates to:
  /// **'I have calculated everything.'**
  String get penalty_robot_3;

  /// No description provided for @penalty_robot_4.
  ///
  /// In en, this message translates to:
  /// **'Beep-boop, bring it on!'**
  String get penalty_robot_4;

  /// No description provided for @penalty_robot_5.
  ///
  /// In en, this message translates to:
  /// **'This is too hard for you.'**
  String get penalty_robot_5;

  /// No description provided for @penalty_goal.
  ///
  /// In en, this message translates to:
  /// **'Goal!'**
  String get penalty_goal;

  /// No description provided for @penalty_saved.
  ///
  /// In en, this message translates to:
  /// **'Saved!'**
  String get penalty_saved;

  /// No description provided for @penalty_you_saved.
  ///
  /// In en, this message translates to:
  /// **'You saved it!'**
  String get penalty_you_saved;

  /// No description provided for @penalty_conceded.
  ///
  /// In en, this message translates to:
  /// **'It went in!'**
  String get penalty_conceded;

  /// No description provided for @penalty_you.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get penalty_you;

  /// No description provided for @penalty_score.
  ///
  /// In en, this message translates to:
  /// **'{mine}–{theirs}'**
  String penalty_score(int mine, int theirs);

  /// No description provided for @penalty_score_label.
  ///
  /// In en, this message translates to:
  /// **'Score: {mine}–{theirs}'**
  String penalty_score_label(int mine, int theirs);

  /// No description provided for @penalty_waiting_title.
  ///
  /// In en, this message translates to:
  /// **'We told them'**
  String get penalty_waiting_title;

  /// No description provided for @penalty_waiting_text.
  ///
  /// In en, this message translates to:
  /// **'The duel starts as soon as {name} accepts. Stay here!'**
  String penalty_waiting_text(String name);

  /// No description provided for @penalty_cancel.
  ///
  /// In en, this message translates to:
  /// **'Stop waiting'**
  String get penalty_cancel;

  /// No description provided for @penalty_declined.
  ///
  /// In en, this message translates to:
  /// **'{name} cannot play now'**
  String penalty_declined(String name);

  /// No description provided for @penalty_no_answer.
  ///
  /// In en, this message translates to:
  /// **'{name} did not answer'**
  String penalty_no_answer(String name);

  /// No description provided for @penalty_send_instead.
  ///
  /// In en, this message translates to:
  /// **'Send them your shots in advance, and they answer when they have time.'**
  String get penalty_send_instead;

  /// No description provided for @penalty_send_action.
  ///
  /// In en, this message translates to:
  /// **'Take my shots'**
  String get penalty_send_action;

  /// No description provided for @penalty_interrupted.
  ///
  /// In en, this message translates to:
  /// **'The duel was interrupted'**
  String get penalty_interrupted;

  /// No description provided for @penalty_interrupted_text.
  ///
  /// In en, this message translates to:
  /// **'You both left, so there is no result.'**
  String get penalty_interrupted_text;

  /// No description provided for @penalty_invited.
  ///
  /// In en, this message translates to:
  /// **'{name} invited you to a duel!'**
  String penalty_invited(String name);

  /// No description provided for @penalty_invited_live.
  ///
  /// In en, this message translates to:
  /// **'{name} is here now, waiting for you.'**
  String penalty_invited_live(String name);

  /// No description provided for @penalty_accept.
  ///
  /// In en, this message translates to:
  /// **'Let’s go!'**
  String get penalty_accept;

  /// No description provided for @penalty_decline.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get penalty_decline;

  /// No description provided for @penalty_status_waiting.
  ///
  /// In en, this message translates to:
  /// **'Penalties, {time}'**
  String penalty_status_waiting(String time);

  /// No description provided for @penalty_status_sent.
  ///
  /// In en, this message translates to:
  /// **'Penalties. It is {name}’s turn'**
  String penalty_status_sent(String name);

  /// No description provided for @penalty_status_open.
  ///
  /// In en, this message translates to:
  /// **'Penalties. You can go on!'**
  String get penalty_status_open;

  /// No description provided for @penalty_shoot.
  ///
  /// In en, this message translates to:
  /// **'Shoot!'**
  String get penalty_shoot;

  /// No description provided for @penalty_pre_title.
  ///
  /// In en, this message translates to:
  /// **'Against {name}'**
  String penalty_pre_title(String name);

  /// No description provided for @penalty_pre_shots.
  ///
  /// In en, this message translates to:
  /// **'Take your 5 shots!'**
  String get penalty_pre_shots;

  /// No description provided for @penalty_pre_dives.
  ///
  /// In en, this message translates to:
  /// **'Now dive 5 times!'**
  String get penalty_pre_dives;

  /// No description provided for @penalty_pre_shots_count.
  ///
  /// In en, this message translates to:
  /// **'Shots: {count} / 5'**
  String penalty_pre_shots_count(int count);

  /// No description provided for @penalty_pre_dives_count.
  ///
  /// In en, this message translates to:
  /// **'Dives: {count} / 5'**
  String penalty_pre_dives_count(int count);

  /// No description provided for @penalty_pre_shots_hint.
  ///
  /// In en, this message translates to:
  /// **'{name} only sees where you shot after choosing too.'**
  String penalty_pre_shots_hint(String name);

  /// No description provided for @penalty_pre_dives_hint.
  ///
  /// In en, this message translates to:
  /// **'{name} only sees which way you dived after choosing too.'**
  String penalty_pre_dives_hint(String name);

  /// No description provided for @penalty_pre_next.
  ///
  /// In en, this message translates to:
  /// **'On to the dives'**
  String get penalty_pre_next;

  /// No description provided for @penalty_pre_redo.
  ///
  /// In en, this message translates to:
  /// **'These five again'**
  String get penalty_pre_redo;

  /// No description provided for @penalty_sent_title.
  ///
  /// In en, this message translates to:
  /// **'Sent!'**
  String get penalty_sent_title;

  /// No description provided for @penalty_sent_wait.
  ///
  /// In en, this message translates to:
  /// **'{name} has {hours} hours to answer. We will tell you the result, and you can watch it too.'**
  String penalty_sent_wait(String name, int hours);

  /// No description provided for @penalty_sent_open.
  ///
  /// In en, this message translates to:
  /// **'{name} has not answered yet. We will tell you the result.'**
  String penalty_sent_open(String name);

  /// No description provided for @penalty_meanwhile.
  ///
  /// In en, this message translates to:
  /// **'Play the machine until then'**
  String get penalty_meanwhile;

  /// No description provided for @penalty_back.
  ///
  /// In en, this message translates to:
  /// **'Back to the games'**
  String get penalty_back;

  /// No description provided for @penalty_replay.
  ///
  /// In en, this message translates to:
  /// **'Watch it'**
  String get penalty_replay;

  /// No description provided for @penalty_replay_text.
  ///
  /// In en, this message translates to:
  /// **'This is how your duel went. Just watch.'**
  String get penalty_replay_text;

  /// No description provided for @penalty_skip.
  ///
  /// In en, this message translates to:
  /// **'Show the result'**
  String get penalty_skip;

  /// No description provided for @penalty_robot_won.
  ///
  /// In en, this message translates to:
  /// **'“That must have been a bug.”'**
  String get penalty_robot_won;

  /// No description provided for @penalty_robot_lost.
  ///
  /// In en, this message translates to:
  /// **'“Beep-boop. Next time, mix up your shots!”'**
  String get penalty_robot_lost;

  /// No description provided for @penalty_xp_won.
  ///
  /// In en, this message translates to:
  /// **'First win of the day'**
  String get penalty_xp_won;

  /// No description provided for @penalty_xp_next.
  ///
  /// In en, this message translates to:
  /// **'For your first win today'**
  String get penalty_xp_next;

  /// No description provided for @penalty_rematch.
  ///
  /// In en, this message translates to:
  /// **'Rematch'**
  String get penalty_rematch;

  /// No description provided for @penalty_other_opponent.
  ///
  /// In en, this message translates to:
  /// **'Another opponent'**
  String get penalty_other_opponent;

  /// No description provided for @event_penalty_body.
  ///
  /// In en, this message translates to:
  /// **'{code, select, invited{A friend invited you to a penalty duel.} invited_live{A friend is waiting for you to start a penalty duel!} won{You won the duel!} lost{You lost the duel.} draw{The duel ended in a draw.} expired{Your duel was not answered in time.} other{Penalty duel}}'**
  String event_penalty_body(String code);

  /// No description provided for @shop_week_penalties.
  ///
  /// In en, this message translates to:
  /// **'Quick games: {count}/{max}'**
  String shop_week_penalties(int count, int max);

  /// No description provided for @more_less_title.
  ///
  /// In en, this message translates to:
  /// **'More or less?'**
  String get more_less_title;

  /// No description provided for @more_less_hint.
  ///
  /// In en, this message translates to:
  /// **'Who has more goals? Ten questions, two halves.'**
  String get more_less_hint;

  /// No description provided for @more_less_tag_time.
  ///
  /// In en, this message translates to:
  /// **'2 minutes'**
  String get more_less_tag_time;

  /// No description provided for @more_less_tag_players.
  ///
  /// In en, this message translates to:
  /// **'2–8 players'**
  String get more_less_tag_players;

  /// No description provided for @more_less_tag_skill.
  ///
  /// In en, this message translates to:
  /// **'Knowledge'**
  String get more_less_tag_skill;

  /// No description provided for @more_less_machine_ready.
  ///
  /// In en, this message translates to:
  /// **'Always has time'**
  String get more_less_machine_ready;

  /// No description provided for @more_less_machine_used.
  ///
  /// In en, this message translates to:
  /// **'No games left against the machine today'**
  String get more_less_machine_used;

  /// No description provided for @more_less_friends.
  ///
  /// In en, this message translates to:
  /// **'Against friends'**
  String get more_less_friends;

  /// No description provided for @more_less_friends_hint.
  ///
  /// In en, this message translates to:
  /// **'You can choose more, seven at most. Those who are not here have {hours} hours to play.'**
  String more_less_friends_hint(int hours);

  /// No description provided for @more_less_here.
  ///
  /// In en, this message translates to:
  /// **'Here now'**
  String get more_less_here;

  /// No description provided for @more_less_away.
  ///
  /// In en, this message translates to:
  /// **'Not here'**
  String get more_less_away;

  /// No description provided for @more_less_league.
  ///
  /// In en, this message translates to:
  /// **'About which league?'**
  String get more_less_league;

  /// No description provided for @more_less_any_league.
  ///
  /// In en, this message translates to:
  /// **'Any'**
  String get more_less_any_league;

  /// No description provided for @more_less_choose_friend.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one friend!'**
  String get more_less_choose_friend;

  /// No description provided for @more_less_play_friends.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Play with a friend} other{Play with {count} friends}}'**
  String more_less_play_friends(int count);

  /// No description provided for @more_less_no_data.
  ///
  /// In en, this message translates to:
  /// **'There are not enough numbers for questions yet. Come back later!'**
  String get more_less_no_data;

  /// No description provided for @more_less_load_error.
  ///
  /// In en, this message translates to:
  /// **'The game could not be loaded.'**
  String get more_less_load_error;

  /// No description provided for @more_less_not_found.
  ///
  /// In en, this message translates to:
  /// **'This game is not available any more.'**
  String get more_less_not_found;

  /// No description provided for @more_less_error_limit.
  ///
  /// In en, this message translates to:
  /// **'You can start at most {limit} games a day against the machine.'**
  String more_less_error_limit(int limit);

  /// No description provided for @more_less_error_open.
  ///
  /// In en, this message translates to:
  /// **'{name} has not answered your last invitation yet.'**
  String more_less_error_open(String name);

  /// No description provided for @more_less_error_declined.
  ///
  /// In en, this message translates to:
  /// **'{name} has no time today. Try again tomorrow!'**
  String more_less_error_declined(String name);

  /// No description provided for @more_less_half.
  ///
  /// In en, this message translates to:
  /// **'{half, plural, =1{1st half} =2{2nd half} other{Extra time}}'**
  String more_less_half(int half);

  /// No description provided for @more_less_topic.
  ///
  /// In en, this message translates to:
  /// **'{topic, select, goals_for{Goals scored} goals_against{Goals conceded} won{Wins} drawn{Draws} lost{Defeats} points{Points} home_goals{Goals at home} away_goals{Goals away} home_won{Home wins} away_won{Away wins} last5_goals{Goals in the last five matches} other{Top scorers}}'**
  String more_less_topic(String topic);

  /// No description provided for @more_less_season.
  ///
  /// In en, this message translates to:
  /// **'{isPrevious, select, true{Last season} other{This season}}'**
  String more_less_season(String isPrevious);

  /// No description provided for @more_less_ask.
  ///
  /// In en, this message translates to:
  /// **'{topic, select, goals_for{{season}, did {name} score more goals or fewer?} goals_against{{season}, did {name} concede more goals or fewer?} won{{season}, did {name} win more often or less often?} drawn{{season}, did {name} draw more often or less often?} lost{{season}, did {name} lose more often or less often?} points{{season}, did {name} get more points or fewer?} home_goals{{season}, did {name} score more goals at home or fewer?} away_goals{{season}, did {name} score more goals away or fewer?} home_won{{season}, did {name} win more often or less often at home?} away_won{{season}, did {name} win more often or less often away?} last5_goals{In their last five matches, did {name} score more goals or fewer?} other{{season}, did {name} score more goals or fewer?}}'**
  String more_less_ask(String topic, String season, String name);

  /// No description provided for @more_less_only_league.
  ///
  /// In en, this message translates to:
  /// **'{league}, league matches only'**
  String more_less_only_league(String league);

  /// No description provided for @more_less_more.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get more_less_more;

  /// No description provided for @more_less_less.
  ///
  /// In en, this message translates to:
  /// **'Fewer'**
  String get more_less_less;

  /// No description provided for @more_less_captain.
  ///
  /// In en, this message translates to:
  /// **'Captain\'s armband'**
  String get more_less_captain;

  /// No description provided for @more_less_captain_short.
  ///
  /// In en, this message translates to:
  /// **'Captain’s armband: double goal'**
  String get more_less_captain_short;

  /// No description provided for @more_less_captain_hint.
  ///
  /// In en, this message translates to:
  /// **'This answer is worth two goals.'**
  String get more_less_captain_hint;

  /// No description provided for @more_less_captain_used.
  ///
  /// In en, this message translates to:
  /// **'Used in this half.'**
  String get more_less_captain_used;

  /// No description provided for @more_less_keys.
  ///
  /// In en, this message translates to:
  /// **'On a keyboard you can answer with the up and down arrows too.'**
  String get more_less_keys;

  /// No description provided for @more_less_reveal.
  ///
  /// In en, this message translates to:
  /// **'Let\'s see!'**
  String get more_less_reveal;

  /// No description provided for @more_less_wait_others.
  ///
  /// In en, this message translates to:
  /// **'The others are still thinking…'**
  String get more_less_wait_others;

  /// No description provided for @more_less_values.
  ///
  /// In en, this message translates to:
  /// **'{second} {secondValue}, {first} {firstValue}'**
  String more_less_values(String second, int secondValue, String first, int firstValue);

  /// No description provided for @more_less_pile.
  ///
  /// In en, this message translates to:
  /// **'{name}: {value}'**
  String more_less_pile(String name, int value);

  /// No description provided for @more_less_pile_hidden.
  ///
  /// In en, this message translates to:
  /// **'{name}: ?'**
  String more_less_pile_hidden(String name);

  /// No description provided for @more_less_right.
  ///
  /// In en, this message translates to:
  /// **'You got it!'**
  String get more_less_right;

  /// No description provided for @more_less_right_captain.
  ///
  /// In en, this message translates to:
  /// **'Double goal!'**
  String get more_less_right_captain;

  /// No description provided for @more_less_wrong.
  ///
  /// In en, this message translates to:
  /// **'Not this time!'**
  String get more_less_wrong;

  /// No description provided for @more_less_too_late.
  ///
  /// In en, this message translates to:
  /// **'Time is up!'**
  String get more_less_too_late;

  /// No description provided for @more_less_robot_right_1.
  ///
  /// In en, this message translates to:
  /// **'I knew that too!'**
  String get more_less_robot_right_1;

  /// No description provided for @more_less_robot_right_2.
  ///
  /// In en, this message translates to:
  /// **'Beep-boop, got it.'**
  String get more_less_robot_right_2;

  /// No description provided for @more_less_robot_right_3.
  ///
  /// In en, this message translates to:
  /// **'I calculated everything.'**
  String get more_less_robot_right_3;

  /// No description provided for @more_less_robot_wrong_1.
  ///
  /// In en, this message translates to:
  /// **'Bad data. Surely.'**
  String get more_less_robot_wrong_1;

  /// No description provided for @more_less_robot_wrong_2.
  ///
  /// In en, this message translates to:
  /// **'Nobody taught me this.'**
  String get more_less_robot_wrong_2;

  /// No description provided for @more_less_robot_wrong_3.
  ///
  /// In en, this message translates to:
  /// **'Recalculating…'**
  String get more_less_robot_wrong_3;

  /// No description provided for @more_less_said.
  ///
  /// In en, this message translates to:
  /// **'{choice, select, more{{name} said more} less{{name} said fewer} other{{name} did not answer}}{isRight, select, true{, and got it.} other{.}}'**
  String more_less_said(String choice, String name, String isRight);

  /// No description provided for @more_less_later.
  ///
  /// In en, this message translates to:
  /// **'{name} will get the same question later.'**
  String more_less_later(String name);

  /// No description provided for @more_less_later_all.
  ///
  /// In en, this message translates to:
  /// **'The others will get the same question later.'**
  String get more_less_later_all;

  /// No description provided for @more_less_all_right.
  ///
  /// In en, this message translates to:
  /// **'Everybody else got it too.'**
  String get more_less_all_right;

  /// No description provided for @more_less_only_you.
  ///
  /// In en, this message translates to:
  /// **'Only you got it!'**
  String get more_less_only_you;

  /// No description provided for @more_less_nobody.
  ///
  /// In en, this message translates to:
  /// **'Nobody got it!'**
  String get more_less_nobody;

  /// No description provided for @more_less_some_right.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{One other player got it.} other{{count} other players got it.}}'**
  String more_less_some_right(int count);

  /// No description provided for @more_less_you.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get more_less_you;

  /// No description provided for @more_less_later_short.
  ///
  /// In en, this message translates to:
  /// **'plays later'**
  String get more_less_later_short;

  /// No description provided for @more_less_somebody.
  ///
  /// In en, this message translates to:
  /// **'A player'**
  String get more_less_somebody;

  /// No description provided for @more_less_score_label.
  ///
  /// In en, this message translates to:
  /// **'Score: {mine}–{theirs}'**
  String more_less_score_label(int mine, int theirs);

  /// No description provided for @more_less_goals.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 goal} other{{count} goals}}'**
  String more_less_goals(int count);

  /// No description provided for @more_less_leading.
  ///
  /// In en, this message translates to:
  /// **'You are in the lead!'**
  String get more_less_leading;

  /// No description provided for @more_less_level.
  ///
  /// In en, this message translates to:
  /// **'Neck and neck!'**
  String get more_less_level;

  /// No description provided for @more_less_behind.
  ///
  /// In en, this message translates to:
  /// **'You can still turn it around!'**
  String get more_less_behind;

  /// No description provided for @more_less_have_goals.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{You have 1 goal} other{You have {count} goals}}'**
  String more_less_have_goals(int count);

  /// No description provided for @more_less_next_half.
  ///
  /// In en, this message translates to:
  /// **'In the second half'**
  String get more_less_next_half;

  /// No description provided for @more_less_next_extra.
  ///
  /// In en, this message translates to:
  /// **'A draw! Extra time comes next'**
  String get more_less_next_extra;

  /// No description provided for @more_less_go_second.
  ///
  /// In en, this message translates to:
  /// **'Start the second half'**
  String get more_less_go_second;

  /// No description provided for @more_less_go_extra.
  ///
  /// In en, this message translates to:
  /// **'Start extra time'**
  String get more_less_go_extra;

  /// No description provided for @more_less_starts_soon.
  ///
  /// In en, this message translates to:
  /// **'It starts in a moment…'**
  String get more_less_starts_soon;

  /// No description provided for @more_less_ready.
  ///
  /// In en, this message translates to:
  /// **'Ready?'**
  String get more_less_ready;

  /// No description provided for @more_less_ready_text.
  ///
  /// In en, this message translates to:
  /// **'You have {seconds} seconds for each question. The clock starts when you tap the button.'**
  String more_less_ready_text(int seconds);

  /// No description provided for @more_less_start.
  ///
  /// In en, this message translates to:
  /// **'Let\'s start!'**
  String get more_less_start;

  /// No description provided for @more_less_continue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get more_less_continue;

  /// No description provided for @more_less_lobby_title.
  ///
  /// In en, this message translates to:
  /// **'We told your friends'**
  String get more_less_lobby_title;

  /// No description provided for @more_less_lobby_text.
  ///
  /// In en, this message translates to:
  /// **'Those who are here play together with you. The others play later.'**
  String get more_less_lobby_text;

  /// No description provided for @more_less_lobby_wait.
  ///
  /// In en, this message translates to:
  /// **'We wait until everybody answers or the organiser starts the game.'**
  String get more_less_lobby_wait;

  /// No description provided for @more_less_lobby_ready.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get more_less_lobby_ready;

  /// No description provided for @more_less_lobby_waiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting…'**
  String get more_less_lobby_waiting;

  /// No description provided for @more_less_lobby_later.
  ///
  /// In en, this message translates to:
  /// **'Plays later'**
  String get more_less_lobby_later;

  /// No description provided for @more_less_lobby_declined.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get more_less_lobby_declined;

  /// No description provided for @more_less_cancel.
  ///
  /// In en, this message translates to:
  /// **'Never mind'**
  String get more_less_cancel;

  /// No description provided for @more_less_invited.
  ///
  /// In en, this message translates to:
  /// **'{name} invites you to play!'**
  String more_less_invited(String name);

  /// No description provided for @more_less_invited_live.
  ///
  /// In en, this message translates to:
  /// **'{name} is here and waiting for you. Ten questions, two halves.'**
  String more_less_invited_live(String name);

  /// No description provided for @more_less_invited_text.
  ///
  /// In en, this message translates to:
  /// **'Ten questions, two halves. Everybody gets the same questions.'**
  String get more_less_invited_text;

  /// No description provided for @more_less_accept.
  ///
  /// In en, this message translates to:
  /// **'I\'m in!'**
  String get more_less_accept;

  /// No description provided for @more_less_decline.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get more_less_decline;

  /// No description provided for @more_less_cancelled.
  ///
  /// In en, this message translates to:
  /// **'This game was called off'**
  String get more_less_cancelled;

  /// No description provided for @more_less_cancelled_text.
  ///
  /// In en, this message translates to:
  /// **'Nobody could join, or the organiser called it off.'**
  String get more_less_cancelled_text;

  /// No description provided for @more_less_missed.
  ///
  /// In en, this message translates to:
  /// **'You missed this one'**
  String get more_less_missed;

  /// No description provided for @more_less_missed_text.
  ///
  /// In en, this message translates to:
  /// **'The time was up, or you said no. You can be there next time!'**
  String get more_less_missed_text;

  /// No description provided for @more_less_sent_title.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{You scored 1 goal!} other{You scored {count} goals!}}'**
  String more_less_sent_title(int count);

  /// No description provided for @more_less_sent_text.
  ///
  /// In en, this message translates to:
  /// **'The others still have to play. There will be a result in {time} at the latest, and we will tell you.'**
  String more_less_sent_text(String time);

  /// No description provided for @more_less_sent_soon.
  ///
  /// In en, this message translates to:
  /// **'The others still have to play. We will tell you the result.'**
  String get more_less_sent_soon;

  /// No description provided for @more_less_sent_hours.
  ///
  /// In en, this message translates to:
  /// **'{hours, plural, one{1 hour} other{{hours} hours}}'**
  String more_less_sent_hours(int hours);

  /// No description provided for @more_less_meanwhile.
  ///
  /// In en, this message translates to:
  /// **'Play the machine meanwhile'**
  String get more_less_meanwhile;

  /// No description provided for @more_less_back.
  ///
  /// In en, this message translates to:
  /// **'Back to the games'**
  String get more_less_back;

  /// No description provided for @more_less_won_group.
  ///
  /// In en, this message translates to:
  /// **'You won!'**
  String get more_less_won_group;

  /// No description provided for @more_less_won_shared.
  ///
  /// In en, this message translates to:
  /// **'You share the first place!'**
  String get more_less_won_shared;

  /// No description provided for @more_less_place.
  ///
  /// In en, this message translates to:
  /// **'You finished in place {place}, {name} won'**
  String more_less_place(int place, String name);

  /// No description provided for @more_less_robot_won.
  ///
  /// In en, this message translates to:
  /// **'“Beep-boop. The table must be broken.”'**
  String get more_less_robot_won;

  /// No description provided for @more_less_robot_lost.
  ///
  /// In en, this message translates to:
  /// **'“Maybe next time. Or not.”'**
  String get more_less_robot_lost;

  /// No description provided for @more_less_rematch.
  ///
  /// In en, this message translates to:
  /// **'Rematch'**
  String get more_less_rematch;

  /// No description provided for @more_less_again.
  ///
  /// In en, this message translates to:
  /// **'Again with the same players'**
  String get more_less_again;

  /// No description provided for @more_less_other_opponent.
  ///
  /// In en, this message translates to:
  /// **'Another opponent'**
  String get more_less_other_opponent;

  /// No description provided for @more_less_status_waiting.
  ///
  /// In en, this message translates to:
  /// **'More or less? {time}'**
  String more_less_status_waiting(String time);

  /// No description provided for @more_less_status_open.
  ///
  /// In en, this message translates to:
  /// **'More or less? You can continue!'**
  String get more_less_status_open;

  /// No description provided for @more_less_status_sent.
  ///
  /// In en, this message translates to:
  /// **'More or less? The others are next'**
  String get more_less_status_sent;

  /// No description provided for @more_less_status_lobby.
  ///
  /// In en, this message translates to:
  /// **'More or less? It starts soon'**
  String get more_less_status_lobby;

  /// No description provided for @more_less_versus_group.
  ///
  /// In en, this message translates to:
  /// **'You and {count} friends'**
  String more_less_versus_group(int count);

  /// No description provided for @more_less_play.
  ///
  /// In en, this message translates to:
  /// **'Play!'**
  String get more_less_play;

  /// No description provided for @event_more_less_body.
  ///
  /// In en, this message translates to:
  /// **'{code, select, invited{A friend invites you to play: More or less?} invited_live{A friend is waiting for you: More or less?} won{You won the game!} lost{Your game is over. You did not win this time.} draw{Your game ended in a draw.} expired{Nobody had time for your game.} other{More or less?}}'**
  String event_more_less_body(String code);

  /// No description provided for @card_battle_title.
  ///
  /// In en, this message translates to:
  /// **'Football cards'**
  String get card_battle_title;

  /// No description provided for @card_battle_hint.
  ///
  /// In en, this message translates to:
  /// **'Five cards, three topics. Who plays them better?'**
  String get card_battle_hint;

  /// No description provided for @card_battle_tag_time.
  ///
  /// In en, this message translates to:
  /// **'3 minutes'**
  String get card_battle_tag_time;

  /// No description provided for @card_battle_tag_players.
  ///
  /// In en, this message translates to:
  /// **'2 players'**
  String get card_battle_tag_players;

  /// No description provided for @card_battle_tag_skill.
  ///
  /// In en, this message translates to:
  /// **'Tactics'**
  String get card_battle_tag_skill;

  /// No description provided for @card_battle_league_title.
  ///
  /// In en, this message translates to:
  /// **'Cards of which league?'**
  String get card_battle_league_title;

  /// No description provided for @card_battle_send.
  ///
  /// In en, this message translates to:
  /// **'Challenge'**
  String get card_battle_send;

  /// No description provided for @card_battle_away_hint.
  ///
  /// In en, this message translates to:
  /// **'If your friend is not here, you take turns, with {hours} hours for each step.'**
  String card_battle_away_hint(int hours);

  /// No description provided for @card_battle_no_data.
  ///
  /// In en, this message translates to:
  /// **'There is not enough data for the cards now. Come back later!'**
  String get card_battle_no_data;

  /// No description provided for @card_battle_error_open.
  ///
  /// In en, this message translates to:
  /// **'You already have an open game. Finish that one first!'**
  String get card_battle_error_open;

  /// No description provided for @card_battle_round.
  ///
  /// In en, this message translates to:
  /// **'Round {round}'**
  String card_battle_round(int round);

  /// No description provided for @card_battle_topic.
  ///
  /// In en, this message translates to:
  /// **'{topic, select, goals{Goals scored} form{Form} won{Wins} other{Position}}'**
  String card_battle_topic(String topic);

  /// No description provided for @card_battle_topic_short.
  ///
  /// In en, this message translates to:
  /// **'{topic, select, goals{Goals} form{Form} won{Wins} other{Position}}'**
  String card_battle_topic_short(String topic);

  /// No description provided for @card_battle_place.
  ///
  /// In en, this message translates to:
  /// **'#{place}'**
  String card_battle_place(int place);

  /// No description provided for @card_battle_rule.
  ///
  /// In en, this message translates to:
  /// **'{topic, select, goals{Who has scored more goals this season?} form{Who got more points in the last 5 league matches?} other{Who is higher in the table?}}'**
  String card_battle_rule(String topic);

  /// No description provided for @card_battle_rule_previous.
  ///
  /// In en, this message translates to:
  /// **'{topic, select, goals{Who scored more goals last season?} won{Who won more matches last season?} other{Who finished higher last season?}}'**
  String card_battle_rule_previous(String topic);

  /// No description provided for @card_battle_league.
  ///
  /// In en, this message translates to:
  /// **'{league}, {isPrevious, select, true{last season} other{this season}}, league matches only'**
  String card_battle_league(String league, String isPrevious);

  /// No description provided for @card_battle_deal_title.
  ///
  /// In en, this message translates to:
  /// **'The topic of the last round: {topic}'**
  String card_battle_deal_title(String topic);

  /// No description provided for @card_battle_deal_text.
  ///
  /// In en, this message translates to:
  /// **'Save a good card for it!'**
  String get card_battle_deal_text;

  /// No description provided for @card_battle_last_topic.
  ///
  /// In en, this message translates to:
  /// **'Topic of the last round:'**
  String get card_battle_last_topic;

  /// No description provided for @card_battle_your_call.
  ///
  /// In en, this message translates to:
  /// **'You choose the topic!'**
  String get card_battle_your_call;

  /// No description provided for @card_battle_pick_card.
  ///
  /// In en, this message translates to:
  /// **'Tap the card you want to play!'**
  String get card_battle_pick_card;

  /// No description provided for @card_battle_what_for.
  ///
  /// In en, this message translates to:
  /// **'What should {name} compete in?'**
  String card_battle_what_for(String name);

  /// No description provided for @card_battle_used.
  ///
  /// In en, this message translates to:
  /// **'used'**
  String get card_battle_used;

  /// No description provided for @card_battle_their_call.
  ///
  /// In en, this message translates to:
  /// **'{name} is choosing a topic…'**
  String card_battle_their_call(String name);

  /// No description provided for @card_battle_their_call_text.
  ///
  /// In en, this message translates to:
  /// **'Then you play a card too.'**
  String get card_battle_their_call_text;

  /// No description provided for @card_battle_wait.
  ///
  /// In en, this message translates to:
  /// **'Wait a moment!'**
  String get card_battle_wait;

  /// No description provided for @card_battle_has_laid.
  ///
  /// In en, this message translates to:
  /// **'{name} has chosen and played a card.'**
  String card_battle_has_laid(String name);

  /// No description provided for @card_battle_has_laid_machine.
  ///
  /// In en, this message translates to:
  /// **'The machine has chosen and played a card.'**
  String get card_battle_has_laid_machine;

  /// No description provided for @card_battle_their_card.
  ///
  /// In en, this message translates to:
  /// **'{name} is choosing a card…'**
  String card_battle_their_card(String name);

  /// No description provided for @card_battle_their_card_machine.
  ///
  /// In en, this message translates to:
  /// **'The machine is choosing a card…'**
  String get card_battle_their_card_machine;

  /// No description provided for @card_battle_reveal.
  ///
  /// In en, this message translates to:
  /// **'Let’s see the cards!'**
  String get card_battle_reveal;

  /// No description provided for @card_battle_one_left.
  ///
  /// In en, this message translates to:
  /// **'You both have one card left!'**
  String get card_battle_one_left;

  /// No description provided for @card_battle_slot.
  ///
  /// In en, this message translates to:
  /// **'Your card goes here'**
  String get card_battle_slot;

  /// No description provided for @card_battle_you_next.
  ///
  /// In en, this message translates to:
  /// **'Your turn!'**
  String get card_battle_you_next;

  /// No description provided for @card_battle_they_next.
  ///
  /// In en, this message translates to:
  /// **'{name}’s turn'**
  String card_battle_they_next(String name);

  /// No description provided for @card_battle_worth.
  ///
  /// In en, this message translates to:
  /// **'This round is worth {points, plural, one{1 point} other{{points} points}}'**
  String card_battle_worth(int points);

  /// No description provided for @card_battle_score.
  ///
  /// In en, this message translates to:
  /// **'{first}–{second}'**
  String card_battle_score(int first, int second);

  /// No description provided for @card_battle_draw.
  ///
  /// In en, this message translates to:
  /// **'{values}, a draw! The next round is worth {points} points.'**
  String card_battle_draw(String values, int points);

  /// No description provided for @card_battle_draw_last.
  ///
  /// In en, this message translates to:
  /// **'{values}, a draw. The table decides: {name} is higher.'**
  String card_battle_draw_last(String values, String name);

  /// No description provided for @card_battle_places.
  ///
  /// In en, this message translates to:
  /// **'{isPrevious, select, true{{first} finished #{firstPlace}, {second} #{secondPlace}} other{{first} is #{firstPlace}, {second} is #{secondPlace}}}'**
  String card_battle_places(String isPrevious, String first, int firstPlace, String second, int secondPlace);

  /// No description provided for @card_battle_better.
  ///
  /// In en, this message translates to:
  /// **'{topic, select, goals{{values}: {name} scored more goals} won{{values}: {name} won more often} other{{values}: {name} is in better form}}'**
  String card_battle_better(String topic, String values, String name);

  /// No description provided for @card_battle_yours.
  ///
  /// In en, this message translates to:
  /// **'You win the round!'**
  String get card_battle_yours;

  /// No description provided for @card_battle_robots.
  ///
  /// In en, this message translates to:
  /// **'The machine wins it!'**
  String get card_battle_robots;

  /// No description provided for @card_battle_theirs.
  ///
  /// In en, this message translates to:
  /// **'{name} wins the round!'**
  String card_battle_theirs(String name);

  /// No description provided for @card_battle_even.
  ///
  /// In en, this message translates to:
  /// **'A draw!'**
  String get card_battle_even;

  /// No description provided for @card_battle_robot_won_1.
  ///
  /// In en, this message translates to:
  /// **'I calculated that.'**
  String get card_battle_robot_won_1;

  /// No description provided for @card_battle_robot_won_2.
  ///
  /// In en, this message translates to:
  /// **'Beep boop, mine!'**
  String get card_battle_robot_won_2;

  /// No description provided for @card_battle_robot_won_3.
  ///
  /// In en, this message translates to:
  /// **'Just as I planned.'**
  String get card_battle_robot_won_3;

  /// No description provided for @card_battle_robot_lost_1.
  ///
  /// In en, this message translates to:
  /// **'I got a faulty card. Surely.'**
  String get card_battle_robot_lost_1;

  /// No description provided for @card_battle_robot_lost_2.
  ///
  /// In en, this message translates to:
  /// **'I want a reshuffle!'**
  String get card_battle_robot_lost_2;

  /// No description provided for @card_battle_robot_lost_3.
  ///
  /// In en, this message translates to:
  /// **'Nobody taught me that.'**
  String get card_battle_robot_lost_3;

  /// No description provided for @card_battle_robot_even.
  ///
  /// In en, this message translates to:
  /// **'Even a machine did not see that coming.'**
  String get card_battle_robot_even;

  /// No description provided for @card_battle_card.
  ///
  /// In en, this message translates to:
  /// **'{name}: {goals} goals, {formKind, select, won{{form} wins} other{form {form} points}}, position {place}'**
  String card_battle_card(String name, int goals, String formKind, int form, int place);

  /// No description provided for @card_battle_card_back.
  ///
  /// In en, this message translates to:
  /// **'A card face down'**
  String get card_battle_card_back;

  /// No description provided for @card_battle_invited.
  ///
  /// In en, this message translates to:
  /// **'{name} challenged you!'**
  String card_battle_invited(String name);

  /// No description provided for @card_battle_invited_live.
  ///
  /// In en, this message translates to:
  /// **'{name} is here and waits for you. Five cards, three topics, first to three points.'**
  String card_battle_invited_live(String name);

  /// No description provided for @card_battle_invited_text.
  ///
  /// In en, this message translates to:
  /// **'Five cards, three topics, first to three points. You take turns, with {hours} hours for each step. Whoever does not step in time loses.'**
  String card_battle_invited_text(int hours);

  /// No description provided for @card_battle_waiting_title.
  ///
  /// In en, this message translates to:
  /// **'We told them'**
  String get card_battle_waiting_title;

  /// No description provided for @card_battle_waiting_text.
  ///
  /// In en, this message translates to:
  /// **'The game starts as soon as {name} accepts. Stay here!'**
  String card_battle_waiting_text(String name);

  /// No description provided for @card_battle_begin.
  ///
  /// In en, this message translates to:
  /// **'Start without them'**
  String get card_battle_begin;

  /// No description provided for @card_battle_sent_title.
  ///
  /// In en, this message translates to:
  /// **'{name} is next'**
  String card_battle_sent_title(String name);

  /// No description provided for @card_battle_sent_text.
  ///
  /// In en, this message translates to:
  /// **'There is {time} left for the step. We will tell you when it is your turn.'**
  String card_battle_sent_text(String time);

  /// No description provided for @card_battle_sent_hours.
  ///
  /// In en, this message translates to:
  /// **'{hours, plural, one{1 hour} other{{hours} hours}}'**
  String card_battle_sent_hours(int hours);

  /// No description provided for @card_battle_sent_soon.
  ///
  /// In en, this message translates to:
  /// **'We will tell you when it is your turn.'**
  String get card_battle_sent_soon;

  /// No description provided for @card_battle_over.
  ///
  /// In en, this message translates to:
  /// **'This game did not happen'**
  String get card_battle_over;

  /// No description provided for @card_battle_over_text.
  ///
  /// In en, this message translates to:
  /// **'The time ran out, or somebody could not play.'**
  String get card_battle_over_text;

  /// No description provided for @card_battle_last_card.
  ///
  /// In en, this message translates to:
  /// **'The card that decided it: {name}'**
  String card_battle_last_card(String name);

  /// No description provided for @card_battle_timeout_won.
  ///
  /// In en, this message translates to:
  /// **'{name} did not step in time.'**
  String card_battle_timeout_won(String name);

  /// No description provided for @card_battle_timeout_lost.
  ///
  /// In en, this message translates to:
  /// **'Your time ran out before you made a step.'**
  String get card_battle_timeout_lost;

  /// No description provided for @card_battle_status_waiting.
  ///
  /// In en, this message translates to:
  /// **'Football cards, {time}'**
  String card_battle_status_waiting(String time);

  /// No description provided for @card_battle_status_open.
  ///
  /// In en, this message translates to:
  /// **'Football cards. You can go on!'**
  String get card_battle_status_open;

  /// No description provided for @card_battle_status_sent.
  ///
  /// In en, this message translates to:
  /// **'Football cards. Your friend is next'**
  String get card_battle_status_sent;

  /// No description provided for @card_battle_play.
  ///
  /// In en, this message translates to:
  /// **'Play a card!'**
  String get card_battle_play;

  /// No description provided for @event_card_battle_body.
  ///
  /// In en, this message translates to:
  /// **'{code, select, invited{A friend challenged you to Football cards.} invited_live{A friend is waiting for you to play Football cards!} your_turn{Your friend has moved, it is your turn!} won{You won the game of Football cards!} lost{The game of Football cards is over. You did not win this time.} declined{Your friend cannot play now.} expired{Your challenge was not answered in time.} other{Football cards}}'**
  String event_card_battle_body(String code);

  /// No description provided for @football_quiz_title.
  ///
  /// In en, this message translates to:
  /// **'Football Quiz'**
  String get football_quiz_title;

  /// No description provided for @football_quiz_hint.
  ///
  /// In en, this message translates to:
  /// **'Challenge your friends to five football questions!'**
  String get football_quiz_hint;

  /// No description provided for @football_quiz_invite.
  ///
  /// In en, this message translates to:
  /// **'Challenge friends'**
  String get football_quiz_invite;

  /// No description provided for @football_quiz_friends_hint.
  ///
  /// In en, this message translates to:
  /// **'Pick up to seven friends. Everyone has {hours} hours to answer the same five questions.'**
  String football_quiz_friends_hint(int hours);

  /// No description provided for @football_quiz_games.
  ///
  /// In en, this message translates to:
  /// **'Your quiz challenges'**
  String get football_quiz_games;

  /// No description provided for @football_quiz_invited.
  ///
  /// In en, this message translates to:
  /// **'Invitation'**
  String get football_quiz_invited;

  /// No description provided for @football_quiz_invited_by.
  ///
  /// In en, this message translates to:
  /// **'{name} challenged you to a Football Quiz.'**
  String football_quiz_invited_by(String name);

  /// No description provided for @football_quiz_accept.
  ///
  /// In en, this message translates to:
  /// **'Let’s play!'**
  String get football_quiz_accept;

  /// No description provided for @football_quiz_declined.
  ///
  /// In en, this message translates to:
  /// **'Declined'**
  String get football_quiz_declined;

  /// No description provided for @football_quiz_playing.
  ///
  /// In en, this message translates to:
  /// **'Playing'**
  String get football_quiz_playing;

  /// No description provided for @football_quiz_waiting.
  ///
  /// In en, this message translates to:
  /// **'You’re done. The others still have time to play.'**
  String get football_quiz_waiting;

  /// No description provided for @football_quiz_player_done.
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get football_quiz_player_done;

  /// No description provided for @football_quiz_player_missed.
  ///
  /// In en, this message translates to:
  /// **'Ran out of time'**
  String get football_quiz_player_missed;

  /// No description provided for @football_quiz_expired.
  ///
  /// In en, this message translates to:
  /// **'This challenge closed without a result for you.'**
  String get football_quiz_expired;

  /// No description provided for @football_quiz_won.
  ///
  /// In en, this message translates to:
  /// **'You won the Football Quiz!'**
  String get football_quiz_won;

  /// No description provided for @football_quiz_lost.
  ///
  /// In en, this message translates to:
  /// **'Someone else got the most answers right this time.'**
  String get football_quiz_lost;

  /// No description provided for @football_quiz_draw.
  ///
  /// In en, this message translates to:
  /// **'A tie for first place!'**
  String get football_quiz_draw;

  /// No description provided for @football_quiz_deadline.
  ///
  /// In en, this message translates to:
  /// **'Deadline: {date}, {time}'**
  String football_quiz_deadline(String date, String time);

  /// No description provided for @football_quiz_already_open.
  ///
  /// In en, this message translates to:
  /// **'Someone already has a pending quiz invitation from you.'**
  String get football_quiz_already_open;

  /// No description provided for @football_quiz_invite_unavailable.
  ///
  /// In en, this message translates to:
  /// **'Someone is unavailable for a challenge. Refresh your friend list and try again.'**
  String get football_quiz_invite_unavailable;

  /// No description provided for @football_quiz_correct_option.
  ///
  /// In en, this message translates to:
  /// **'Correct answer: {option}'**
  String football_quiz_correct_option(String option);

  /// No description provided for @football_quiz_your_option.
  ///
  /// In en, this message translates to:
  /// **'Your answer: {option}'**
  String football_quiz_your_option(String option);

  /// No description provided for @football_quiz_machine_option.
  ///
  /// In en, this message translates to:
  /// **'Machine’s answer: {option}'**
  String football_quiz_machine_option(String option);

  /// No description provided for @football_quiz_sudden_death.
  ///
  /// In en, this message translates to:
  /// **'Sudden death ({score}–{score}) · The next difference decides!'**
  String football_quiz_sudden_death(int score);

  /// No description provided for @football_quiz_sudden_question.
  ///
  /// In en, this message translates to:
  /// **'Sudden death · Extra question {round}'**
  String football_quiz_sudden_question(int round);

  /// No description provided for @football_quiz_next_question.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get football_quiz_next_question;

  /// No description provided for @football_quiz_see_result.
  ///
  /// In en, this message translates to:
  /// **'See result'**
  String get football_quiz_see_result;

  /// No description provided for @football_quiz_right.
  ///
  /// In en, this message translates to:
  /// **'Correct!'**
  String get football_quiz_right;

  /// No description provided for @football_quiz_wrong.
  ///
  /// In en, this message translates to:
  /// **'Not quite'**
  String get football_quiz_wrong;

  /// No description provided for @football_quiz_review_toggle.
  ///
  /// In en, this message translates to:
  /// **'Review questions ({count})'**
  String football_quiz_review_toggle(int count);

  /// No description provided for @event_football_quiz_body.
  ///
  /// In en, this message translates to:
  /// **'{code, select, invited{You’ve been invited to a Football Quiz. Five questions. Are you in?} won{You won the Football Quiz!} lost{Your Football Quiz result is in.} draw{The Football Quiz ended in a tie.} expired{Your Football Quiz challenge has expired.} other{There is news about your Football Quiz.}}'**
  String event_football_quiz_body(String code);

  /// No description provided for @football_quiz_empty.
  ///
  /// In en, this message translates to:
  /// **'There aren’t enough questions for a round yet.'**
  String get football_quiz_empty;

  /// No description provided for @football_quiz_progress.
  ///
  /// In en, this message translates to:
  /// **'Question {position} of {total}'**
  String football_quiz_progress(int position, int total);

  /// No description provided for @football_quiz_score.
  ///
  /// In en, this message translates to:
  /// **'Correct answers: {score}/{total}'**
  String football_quiz_score(int score, int total);

  /// No description provided for @football_quiz_import_hint.
  ///
  /// In en, this message translates to:
  /// **'Paste 1–250 bilingual questions as a JSON array. Existing IDs are updated. Set active to false to remove a question from future rounds.'**
  String get football_quiz_import_hint;

  /// No description provided for @football_quiz_import_json.
  ///
  /// In en, this message translates to:
  /// **'Question batch (JSON)'**
  String get football_quiz_import_json;

  /// No description provided for @football_quiz_import_submit.
  ///
  /// In en, this message translates to:
  /// **'Import questions'**
  String get football_quiz_import_submit;

  /// No description provided for @football_quiz_import_done.
  ///
  /// In en, this message translates to:
  /// **'Questions saved: {count}'**
  String football_quiz_import_done(int count);

  /// No description provided for @football_quiz_import_invalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid JSON array of 1–250 questions.'**
  String get football_quiz_import_invalid;

  /// No description provided for @football_quiz_import_row.
  ///
  /// In en, this message translates to:
  /// **'Question {row} has invalid or duplicate data. The batch was not saved.'**
  String football_quiz_import_row(int row);

  /// No description provided for @football_quiz_import_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t import the questions. Try again.'**
  String get football_quiz_import_failed;

  /// No description provided for @football_quiz_export_download.
  ///
  /// In en, this message translates to:
  /// **'Download question bank (JSON)'**
  String get football_quiz_export_download;

  /// No description provided for @football_quiz_export_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t download the question bank. Try again.'**
  String get football_quiz_export_failed;

  /// No description provided for @play_all_quick_games.
  ///
  /// In en, this message translates to:
  /// **'All games'**
  String get play_all_quick_games;

  /// No description provided for @play_quick_games_empty.
  ///
  /// In en, this message translates to:
  /// **'There are no quick games available yet.'**
  String get play_quick_games_empty;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['en', 'hu'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {


  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en': return AppLocalizationsEn();
    case 'hu': return AppLocalizationsHu();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.'
  );
}
