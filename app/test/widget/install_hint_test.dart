import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/l10n/app_localizations_en.dart';
import 'package:tipsterino/src/features/home/presentation/state/install_hint_provider.dart';
import 'package:tipsterino/src/features/home/presentation/widgets/install_hint.dart';
import 'package:tipsterino/src/shared/theme/app_look.dart';
import 'package:tipsterino/src/shared/theme/app_theme.dart';

void main() {
  final loc = AppLocalizationsEn();

  Future<void> pump(WidgetTester tester, {bool inMobileBrowser = true}) async {
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          isInMobileBrowserProvider.overrideWithValue(inMobileBrowser),
        ],
        child: MaterialApp(
          theme: AppTheme.of(AppLook.initial, Brightness.light),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: const Scaffold(body: InstallHint()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('shows the steps of the phone until it is closed', (
    tester,
  ) async {
    await pump(tester);
    expect(
      find.text(
        defaultTargetPlatform == TargetPlatform.iOS
            ? loc.home_install_body_ios
            : loc.home_install_body_android,
      ),
      findsOneWidget,
    );

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(find.text(loc.home_install_title), findsNothing);

    await pump(tester);
    expect(find.text(loc.home_install_title), findsNothing);
  }, variant: TargetPlatformVariant({TargetPlatform.iOS, TargetPlatform.android}));

  testWidgets('is not shown in the app or on a computer', (tester) async {
    await pump(tester, inMobileBrowser: false);
    expect(find.text(loc.home_install_title), findsNothing);
  });
}
