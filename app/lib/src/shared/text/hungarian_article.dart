final _letters = RegExp(r'^[A-Z]{1,3}(?![A-Za-z])');
final _spokenVowel = RegExp('^[AEFILMNORSUXY]');
final _vowel = RegExp('^[aáeéiíoóöőuúüű]', caseSensitive: false);
final _number = RegExp(r'^\d+');

/// "az Arsenal", "a Barcelona"; with [isFirst] as the start of a sentence. Short
/// capitals are spelled out when read: "az FC Porto", "a PSG".
String withHungarianArticle(String name, {bool isFirst = false}) {
  final bool hasVowel;
  if (_number.stringMatch(name) case final number?) {
    // Read as "egy", "öt" or "ezer".
    hasVowel =
        number.startsWith('5') ||
        number.startsWith('1') && number.length % 3 == 1;
  } else if (_letters.hasMatch(name)) {
    hasVowel = _spokenVowel.hasMatch(name);
  } else {
    hasVowel = _vowel.hasMatch(name);
  }
  return '${isFirst ? 'A' : 'a'}${hasVowel ? 'z' : ''} $name';
}
