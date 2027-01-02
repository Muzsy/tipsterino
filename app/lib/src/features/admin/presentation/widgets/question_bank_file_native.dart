import 'dart:typed_data';
import 'dart:ui';

import 'package:share_plus/share_plus.dart';

Future<void> saveQuestionBank(Uint8List bytes, Rect origin) async {
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile.fromData(bytes, mimeType: 'application/json')],
      fileNameOverrides: ['football-quiz-questions.json'],
      sharePositionOrigin: origin,
    ),
  );
}
