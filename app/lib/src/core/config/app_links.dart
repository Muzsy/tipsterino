/// Public pages of the operator, set at build time with --dart-define. An entry
/// without an address is not shown in the settings.
abstract final class AppLinks {
  /// The website, where links from the app lead.
  static const site = String.fromEnvironment(
    'SITE_URL',
    defaultValue: 'https://tipsterino.hu',
  );
  static const terms = String.fromEnvironment('TERMS_URL');
  static const privacy = String.fromEnvironment('PRIVACY_URL');
  static const imprint = String.fromEnvironment('IMPRINT_URL');
  static const contactEmail = String.fromEnvironment('CONTACT_EMAIL');
}
