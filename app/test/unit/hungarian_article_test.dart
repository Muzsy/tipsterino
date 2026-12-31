import 'package:flutter_test/flutter_test.dart';

import 'package:tipsterino/src/shared/text/hungarian_article.dart';

void main() {
  for (final (name, expected) in [
    ('Barcelona', 'a Barcelona'),
    ('Arsenal', 'az Arsenal'),
    ('Újpest', 'az Újpest'),
    ('FC Augsburg', 'az FC Augsburg'),
    ('MTK Budapest', 'az MTK Budapest'),
    ('PSV Eindhoven', 'a PSV Eindhoven'),
    ('VfB Stuttgart', 'a VfB Stuttgart'),
    ('LASK Linz', 'a LASK Linz'),
    ('1. FC Köln', 'az 1. FC Köln'),
    ('1899 Hoffenheim', 'az 1899 Hoffenheim'),
    ('10 Lions', 'a 10 Lions'),
  ]) {
    test(expected, () => expect(withHungarianArticle(name), expected));
  }

  test('at the start of a sentence', () {
    expect(withHungarianArticle('Inter', isFirst: true), 'Az Inter');
  });
}
