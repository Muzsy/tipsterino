/// Password rules of the app. The server enforces the minimum length only.
class PasswordPolicy {
  const PasswordPolicy(this.password);

  static final _special = RegExp(r'[^\w\s]');

  final String password;

  bool get hasMinLength => password.length >= 8;
  bool get hasUppercase => password.contains(RegExp('[A-Z]'));
  bool get hasLowercase => password.contains(RegExp('[a-z]'));

  /// Neither a letter, a digit, an underscore nor whitespace.
  bool get hasSpecialChar => password.contains(_special);

  bool get isValid =>
      hasMinLength && hasUppercase && hasLowercase && hasSpecialChar;
}
