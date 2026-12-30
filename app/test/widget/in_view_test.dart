import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tipsterino/src/shared/widgets/in_view.dart';

void main() {
  testWidgets('what is scrolled out of the page stands still', (tester) async {
    late BuildContext inside;
    final page = ScrollController();
    addTearDown(page.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: SingleChildScrollView(
          controller: page,
          child: Column(
            children: [
              InView(
                child: Builder(
                  builder: (context) {
                    inside = context;
                    return const SizedBox(height: 100);
                  },
                ),
              ),
              const SizedBox(height: 3000),
            ],
          ),
        ),
      ),
    );
    bool plays() => TickerMode.valuesOf(inside).enabled;
    expect(plays(), isTrue);
    page.jumpTo(50);
    await tester.pump();
    expect(plays(), isTrue);
    page.jumpTo(500);
    await tester.pump();
    expect(plays(), isFalse);
    page.jumpTo(0);
    await tester.pump();
    expect(plays(), isTrue);
  });
}
