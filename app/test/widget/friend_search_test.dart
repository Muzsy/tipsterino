import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tipsterino/l10n/app_localizations_en.dart';
import 'package:tipsterino/src/app/app.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/friends/domain/friendship.dart';
import 'package:tipsterino/src/features/friends/providers/friends_providers.dart';
import 'package:tipsterino/src/features/invites/presentation/state/invites_providers.dart';

import '../support/fake_friends_repository.dart';
import '../support/fake_invites_repository.dart';

void main() {
  final loc = AppLocalizationsEn();
  late FakeFriendsRepository repository;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    repository = FakeFriendsRepository([
      const FriendSearchResult(
        profile: FriendProfile(id: 'anna', nickname: 'player_anna'),
      ),
      const FriendSearchResult(
        profile: FriendProfile(id: 'bela', nickname: 'player_bela'),
        status: FriendStatus.accepted,
      ),
    ]);
  });

  Future<void> open(WidgetTester tester, String location) async {
    tester.view
      ..physicalSize = const Size(390, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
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
          currentUserIdProvider.overrideWithValue('me'),
          friendsRepositoryProvider.overrideWithValue(repository),
          invitesRepositoryProvider.overrideWithValue(FakeInvitesRepository()),
        ],
        child: const TipsterinoApp(),
      ),
    );
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go(location);
    await tester.pumpAndSettle();
  }

  Future<void> search(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
  }

  for (final location in ['/friends', '/invite-friends']) {
    testWidgets('a new user finds a player and sends a request on $location', (
      tester,
    ) async {
      await open(tester, location);
      await search(tester, 'player');
      expect(find.text('player_anna'), findsOneWidget);
      // A friend is found too, without another request.
      expect(find.text(loc.friends_status_friend), findsOneWidget);
      expect(find.byTooltip(loc.friends_open_chat), findsOneWidget);

      await tester.tap(find.text(loc.friends_add));
      await tester.pumpAndSettle();
      expect(find.text(loc.friends_request_sent), findsOneWidget);
      expect(find.text(loc.friends_status_request_sent), findsOneWidget);
      expect(find.text(loc.friends_add), findsNothing);
    });
  }

  testWidgets('short, unknown and too many searches', (tester) async {
    await open(tester, '/friends');
    await search(tester, ' p ');
    expect(repository.searches, isEmpty);

    await search(tester, 'nobody');
    expect(find.text(loc.friends_search_no_results), findsOneWidget);
    await tester.tap(find.byTooltip(loc.friends_search_clear));
    await tester.pumpAndSettle();
    expect(find.text(loc.friends_search_no_results), findsNothing);

    repository.isLimited = true;
    await search(tester, 'player');
    expect(find.text(loc.friends_error_search_limited), findsOneWidget);
    repository.isLimited = false;
    await tester.tap(find.text(loc.common_retry));
    await tester.pumpAndSettle();
    expect(find.text('player_anna'), findsOneWidget);
  });

  testWidgets('the friends page of a new user leads to the invite link too', (
    tester,
  ) async {
    await open(tester, '/friends');
    await tester.tap(find.text(loc.invites_send_link));
    await tester.pumpAndSettle();
    expect(find.text(loc.friends_search_title), findsOneWidget);
    expect(find.text(loc.invites_share), findsOneWidget);
  });
}
