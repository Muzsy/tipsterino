import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tipsterino/src/shared/widgets/pop_in.dart';

void main() {
  double scale(WidgetTester tester) =>
      tester.widget<ScaleTransition>(find.byType(ScaleTransition)).scale.value;

  testWidgets('A page of the menu plays its drawings only once', (
    tester,
  ) async {
    final opened = <String>{};
    Widget page() => PopInOnce(
      name: 'play',
      opened: opened,
      child: const PopIn(child: SizedBox()),
    );

    await tester.pumpWidget(page());
    expect(scale(tester), 0);
    await tester.pumpAndSettle();
    expect(scale(tester), 1);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(page());
    expect(scale(tester), 1);
  });
}
