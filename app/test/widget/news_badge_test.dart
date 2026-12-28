import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tipsterino/src/features/notifications/presentation/widgets/news_badge.dart';
import 'package:tipsterino/src/shared/theme/app_look.dart';
import 'package:tipsterino/src/shared/theme/app_theme.dart';

void main() {
  for (final look in AppLook.values) {
    testWidgets('${look.name}: a long number stays on the screen', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(390, 800)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      for (final (count, label) in [(1, '1'), (11, '11'), (120, '99+')]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.of(look, Brightness.dark),
            home: Scaffold(
              appBar: AppBar(
                actions: [
                  IconButton(
                    onPressed: () {},
                    icon: NewsBadge(
                      count: count,
                      child: const Icon(Icons.notifications_outlined),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(label), findsOneWidget);
        expect(
          // The badge has a padding of 4 around its number.
          tester.getRect(find.text(label)).right + 4,
          lessThanOrEqualTo(390),
          reason: label,
        );
      }
    });
  }

  testWidgets('nothing is shown for 0', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: NewsBadge(count: 0, child: Icon(Icons.chat))),
    );
    expect(find.text('0'), findsNothing);
  });
}
