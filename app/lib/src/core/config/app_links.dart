/// Public pages of the operator, set at build time with --dart-define. An entry
/// without an address is not shown in the settings.
abstract final class AppLinks {
  /// The website, where links from the app lead.
  static const site = String.fromEnvironment(
    'SITE_URL',
    defaultValue: 'https://tipsterino.hu',
  );
  static const terms = String.fromEnvironment('TERMS_URL');
  static const termsEnglish = String.fromEnvironment('TERMS_EN_URL');

  /// The terms in the language of the app: Hungarian, or English for everybody
  /// else. The Hungarian ones when the build has no English address.
  static String termsFor(
    String localeName, {
    String hungarian = terms,
    String english = termsEnglish,
  }) => localeName.startsWith('hu') || english.isEmpty ? hungarian : english;

  static const privacy = String.fromEnvironment('PRIVACY_URL');
  static const imprint = String.fromEnvironment('IMPRINT_URL');
  static const contactEmail = String.fromEnvironment('CONTACT_EMAIL');
}
