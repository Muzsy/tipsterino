import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tipsterino/src/app/router/one_line_labels.dart';
import 'package:tipsterino/src/shared/theme/app_look.dart';
import 'package:tipsterino/src/shared/theme/app_theme.dart';

void main() {
  const short = ['A', 'B', 'C', 'D', 'E'];
  const long = ['Kezdőlap', 'Meccsek', 'Wettscheinübersicht', 'Rang', 'Profil'];

  /// Returns the font size of the labels.
  Future<double> pump(
    WidgetTester tester,
    List<String> labels, {
    AppLook look = AppLook.stickers,
    int selected = 0,
    double textScale = 1,
  }) async {
    tester.view
      ..physicalSize = const Size(320, 568)
      ..devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.of(look, Brightness.light),
        home: Scaffold(
          bottomNavigationBar: OneLineLabels(
            labels: labels,
            child: NavigationBar(
              selectedIndex: selected,
              destinations: [
                for (final label in labels)
                  NavigationDestination(
                    icon: const Icon(Icons.home),
                    label: label,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return tester.widget<Text>(find.text(labels.first)).style!.fontSize!;
  }

  for (final look in AppLook.values) {
    testWidgets('a long label stays in one line in the look ${look.name}', (
      tester,
    ) async {
      final normal = await pump(tester, short, look: look);
      for (final textScale in [1.0, 2.0]) {
        // Selected, so bold.
        final size = await pump(
          tester,
          long,
          look: look,
          selected: 2,
          textScale: textScale,
        );
        expect(size, lessThan(normal));
        for (final label in long) {
          final text = tester.renderObject<RenderParagraph>(
            find.descendant(
              of: find.text(label),
              matching: find.byType(RichText),
            ),
          );
          final lines = text
              .getBoxesForSelection(
                TextSelection(baseOffset: 0, extentOffset: label.length),
              )
              .map((box) => box.top)
              .toSet();
          expect(lines, hasLength(1), reason: '$label at $textScale');
        }
      }
    });
  }

  testWidgets('short labels keep their size', (tester) async {
    final theme = AppTheme.of(AppLook.stickers, Brightness.light);
    expect(await pump(tester, short), theme.textTheme.labelMedium!.fontSize);
  });
}
