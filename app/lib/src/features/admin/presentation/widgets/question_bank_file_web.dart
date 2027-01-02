import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';
import 'dart:ui';

import 'package:web/web.dart' as web;

Future<void> saveQuestionBank(Uint8List bytes, Rect origin) async {
  final blob = web.Blob(
    [bytes.toJS].toJS,
    web.BlobPropertyBag(type: 'application/json;charset=utf-8'),
  );
  final url = web.URL.createObjectURL(blob);
  final link = web.HTMLAnchorElement()
    ..href = url
    ..download = 'football-quiz-questions.json'
    ..style.display = 'none';
  try {
    web.document.body!.appendChild(link);
    link.click();
  } finally {
    link.remove();
    Timer(const Duration(seconds: 1), () => web.URL.revokeObjectURL(url));
  }
}
