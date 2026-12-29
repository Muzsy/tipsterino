import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Loads the real letters, for tests that depend on how wide a text is.
Future<void> loadAppFonts(WidgetTester tester) => tester.runAsync(() async {
  final fonts = jsonDecode(await rootBundle.loadString('FontManifest.json'));
  for (final font in fonts as List) {
    final loader = FontLoader(font['family'] as String);
    for (final file in font['fonts'] as List) {
      loader.addFont(rootBundle.load(file['asset'] as String));
    }
    await loader.load();
  }
});
