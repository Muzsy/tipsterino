import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/l10n/app_localizations_en.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/features/auth/presentation/state/auth_provider.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/safety/presentation/blocked_users_screen.dart';
import 'package:tipsterino/src/features/safety/presentation/safety_providers.dart';

import '../support/fake_safety_repository.dart';

void main() {
  testWidgets('a blocked user can be unblocked', (tester) async {
    final loc = AppLocalizationsEn();
    final repository = FakeSafetyRepository()
      ..users = const [
        FriendProfile(id: '1', nickname: 'first'),
        FriendProfile(id: '2', nickname: 'second'),
      ];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserIdProvider.overrideWithValue('me'),
          supabaseConfigProvider.overrideWithValue(
            const SupabaseConfiguration(isConfigured: true),
          ),
          safetyRepositoryProvider.overrideWithValue(repository),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: BlockedUsersScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(loc.safety_unblock).first);
    await tester.pumpAndSettle();
    expect(find.text('first'), findsNothing);
    expect(find.text('second'), findsOneWidget);

    await tester.tap(find.text(loc.safety_unblock));
    await tester.pumpAndSettle();
    expect(find.text(loc.safety_blocked_empty), findsOneWidget);
  });
}
