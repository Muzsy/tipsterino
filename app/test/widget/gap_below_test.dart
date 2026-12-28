import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tipsterino/src/shared/widgets/gap_below.dart';

void main() {
  testWidgets('hidden blocks leave no gap between the others', (tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Column(
          children: [
            GapBelow(child: SizedBox(key: Key('first'), height: 20)),
            GapBelow(child: SizedBox.shrink()),
            GapBelow(child: SizedBox.shrink()),
            GapBelow(child: SizedBox(key: Key('second'), height: 20)),
          ],
        ),
      ),
    );
    final first = tester.getBottomLeft(find.byKey(const Key('first'))).dy;
    final second = tester.getTopLeft(find.byKey(const Key('second'))).dy;
    expect(second - first, 8);
  });
}
