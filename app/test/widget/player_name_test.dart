import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tipsterino/src/shared/widgets/player_name.dart';

void main() {
  // Every letter of the test font is as wide as it is high.
  Future<Text> show(WidgetTester tester, String name) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: 101,
            child: PlayerName(name, style: const TextStyle(fontSize: 10)),
          ),
        ),
      ),
    );
    return tester.widget<Text>(find.text(name));
  }

  testWidgets('a long word gets smaller, and is cut only at the end', (
    tester,
  ) async {
    var text = await show(tester, 'short name');
    expect(text.style!.fontSize, 10);
    expect(text.maxLines, 2);

    text = await show(tester, 'twelveletter');
    expect(text.style!.fontSize, closeTo(100 / 12, 0.1));

    text = await show(tester, 'a_name_of_twenty_two_l');
    expect(text.style!.fontSize, 7);
    expect(text.maxLines, 1);
  });
}
