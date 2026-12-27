import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tipsterino/src/shared/widgets/app_logo.dart';

void main() {
  Future<void> pumpLogo(WidgetTester tester, AppLogo logo) async {
    await tester.pumpWidget(MaterialApp(home: Center(child: logo)));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }

  List<String> assets(WidgetTester tester) => [
    for (final picture in tester.widgetList<SvgPicture>(
      find.byType(SvgPicture),
    ))
      (picture.bytesLoader as SvgAssetLoader).assetName,
  ];

  testWidgets('the name follows the surface and is read out once', (
    tester,
  ) async {
    await pumpLogo(tester, const AppLogo(color: Colors.black));
    expect(assets(tester), [
      'assets/brand/icon.svg',
      'assets/brand/wordmark.svg',
    ]);
    expect(find.bySemanticsLabel('Tipsterino'), findsOneWidget);

    await pumpLogo(tester, const AppLogo(color: Colors.white));
    expect(assets(tester).last, 'assets/brand/wordmark_on_dark.svg');
  });

  testWidgets('the icon alone still has the name for screen readers', (
    tester,
  ) async {
    await pumpLogo(
      tester,
      const AppLogo(color: Colors.black, isIconOnly: true),
    );
    expect(assets(tester), ['assets/brand/icon.svg']);
    expect(find.bySemanticsLabel('Tipsterino'), findsOneWidget);
  });
}
