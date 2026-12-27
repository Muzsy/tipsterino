import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/src/app/app.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/features/auth/presentation/state/auth_provider.dart';
import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/friends/domain/friendship.dart';
import 'package:tipsterino/src/features/friends/providers/friends_providers.dart';

Widget _buildFriendsScreen([List<Override> overrides = const []]) {
  return ProviderScope(
    overrides: [
      authNotifierProvider.overrideWith(
        (ref) => AuthNotifier(
          ref,
          initialState: const AuthViewState(
            status: AuthStatus.authenticated,
          ),
          autoListen: false,
        ),
      ),
      supabaseConfigProvider.overrideWithValue(
        const SupabaseConfiguration(isConfigured: false),
      ),
      ...overrides,
    ],
    child: const TipsterinoApp(),
  );
}

void main() {
  group('FriendsScreen', () {
    testWidgets('renders with AppBar title', (tester) async {
      await tester.pumpWidget(_buildFriendsScreen());
      await tester.pumpAndSettle();

      // Navigate to friends screen.
      final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
      router.go('/friends');
      await tester.pumpAndSettle();

      // AppBar title should be present.
      expect(find.widgetWithText(AppBar, 'Friends'), findsOneWidget);
    });

    testWidgets('shows search input field', (tester) async {
      await tester.pumpWidget(_buildFriendsScreen());
      await tester.pumpAndSettle();

      final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
      router.go('/friends');
      await tester.pumpAndSettle();

      // Search TextField should be present.
      final loc = await AppLocalizations.delegate.load(const Locale('en'));
      expect(find.text(loc.friends_search_placeholder), findsOneWidget);
    });

    testWidgets('shows empty state for accepted friends section',
        (tester) async {
      await tester.pumpWidget(_buildFriendsScreen());
      await tester.pumpAndSettle();

      final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
      router.go('/friends');
      await tester.pumpAndSettle();

      // Empty state message should be visible (since no friends loaded).
      final loc = await AppLocalizations.delegate.load(const Locale('en'));
      expect(find.text(loc.friends_empty_state), findsOneWidget);
    });

    testWidgets('incoming requests take place only when there are any', (
      tester,
    ) async {
      final loc = await AppLocalizations.delegate.load(const Locale('en'));
      for (final count in [0, 1]) {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(
          _buildFriendsScreen([
            incomingFriendRequestsProvider.overrideWith(
              (_) => Stream.value([
                if (count > 0)
                  Friendship(
                    userId: 'zsofi',
                    friendId: 'me',
                    status: FriendStatus.pending,
                    createdAt: DateTime.utc(2030),
                    profile: const FriendProfile(
                      id: 'zsofi',
                      nickname: 'Zsófi',
                    ),
                    isRequester: false,
                  ),
              ]),
            ),
          ]),
        );
        await tester.pumpAndSettle();
        GoRouter.of(tester.element(find.byType(Scaffold).first)).go('/friends');
        await tester.pumpAndSettle();
        expect(
          find.text('${loc.friends_requests_title} (1)'),
          count > 0 ? findsOneWidget : findsNothing,
        );
        expect(
          find.textContaining(loc.friends_requests_title),
          count > 0 ? findsOneWidget : findsNothing,
        );
      }
    });

    testWidgets('shows friends section header', (tester) async {
      await tester.pumpWidget(_buildFriendsScreen());
      await tester.pumpAndSettle();

      final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
      router.go('/friends');
      await tester.pumpAndSettle();

      // Friends section header should be present.
      final loc = await AppLocalizations.delegate.load(const Locale('en'));
      // The AppBar title has the same text, so look only inside the list.
      expect(
        find.descendant(
          of: find.byType(CustomScrollView),
          matching: find.text(loc.friends_section_friends),
        ),
        findsOneWidget,
      );
    });

    testWidgets('a friend opens the chat, the avatar the profile', (
      tester,
    ) async {
      await tester.pumpWidget(
        _buildFriendsScreen([
          acceptedFriendsProvider.overrideWith(
            (_) => Stream.value([
              Friendship(
                userId: 'me',
                friendId: 'zsofi',
                status: FriendStatus.accepted,
                createdAt: DateTime.utc(2030),
                profile: const FriendProfile(id: 'zsofi', nickname: 'Zsófi'),
                isRequester: true,
              ),
            ]),
          ),
        ]),
      );
      await tester.pumpAndSettle();
      final loc = await AppLocalizations.delegate.load(const Locale('en'));
      final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
      router.go('/friends');
      await tester.pumpAndSettle();

      await tester.tap(find.text('Zsófi'));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, '/chat/zsofi');

      router.pop();
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(loc.friends_open_profile));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, '/users/zsofi');
    });
  });
}
