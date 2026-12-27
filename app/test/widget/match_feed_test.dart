import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tipsterino/l10n/app_localizations_en.dart';
import 'package:tipsterino/src/app/app.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/core/time/clock_provider.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/friends/domain/friendship.dart';
import 'package:tipsterino/src/features/friends/providers/friends_providers.dart';
import 'package:tipsterino/src/features/home/presentation/screens/home_screen.dart';
import 'package:tipsterino/src/features/match_feed/domain/match_card.dart';
import 'package:tipsterino/src/features/match_feed/presentation/screens/match_feed_screen.dart';
import 'package:tipsterino/src/features/match_feed/presentation/state/match_feed_providers.dart';
import 'package:tipsterino/src/features/match_feed/presentation/widgets/feed_card_view.dart';
import 'package:tipsterino/src/features/match_feed/presentation/widgets/outcome_tippers.dart';

import '../support/fake_match_feed_repository.dart';

final _now = DateTime.utc(2030, 1, 10, 12);

/// A card as the server sends it.
FeedCard _card(
  int id, {
  bool isRevealed = true,
  String? result,
  List<String> myOutcomes = const [],
  Map<String, String> friends = const {},
  int? friendCount,
  Map<String, int>? community,
  String? myReaction,
}) {
  final kickoffAt = _now.add(Duration(hours: isRevealed ? -1 : 1));
  return FeedCard.fromMap({
    'fixture_id': id,
    'league_name': 'NB I',
    'home_team': 'Home $id',
    'away_team': 'Away $id',
    'kickoff_at': kickoffAt.toIso8601String(),
    'betting_closes_at': kickoffAt.toIso8601String(),
    'revealed': isRevealed,
    'home_goals': result == null ? null : 2,
    'away_goals': result == null ? null : 1,
    'result': result,
    'odds_home': 1.5,
    'odds_draw': null,
    'odds_away': 4,
    'my_outcomes': myOutcomes,
    'my_reactions': {'fire': 2, 'added_later': 1},
    'friend_count': friendCount ?? friends.length,
    'friends': [
      for (final MapEntry(key: name, value: outcome) in friends.entries)
        {
          'id': name.toLowerCase(),
          'nickname': name,
          'avatar_key': null,
          'outcomes': [outcome],
          'reactions': myReaction == null
              ? <String, dynamic>{}
              : {myReaction: 1},
          'my_reaction': myReaction,
        },
    ],
    'community': community,
  });
}

void main() {
  final loc = AppLocalizationsEn();
  late FakeMatchFeedRepository repository;
  late StreamController<DateTime> clock;
  late bool isOn;
  late bool hasFriends;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    repository = FakeMatchFeedRepository();
    isOn = true;
    hasFriends = true;
  });

  Future<void> open(WidgetTester tester, String location) async {
    tester.view.physicalSize = const Size(1800, 9000);
    addTearDown(tester.view.reset);
    clock = StreamController<DateTime>.broadcast();
    addTearDown(clock.close);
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
          appSettingsProvider.overrideWith(
            (_) async => AppSettings({'feed_enabled': isOn ? 1 : 0}),
          ),
          clockProvider.overrideWith((_) async* {
            yield _now;
            yield* clock.stream;
          }),
          matchFeedRepositoryProvider.overrideWithValue(repository),
          acceptedFriendsProvider.overrideWith(
            (_) => Stream.value([
              if (hasFriends)
                Friendship(
                  userId: 'me',
                  friendId: 'zsofi',
                  status: FriendStatus.accepted,
                  createdAt: _now,
                  profile: const FriendProfile(id: 'zsofi', nickname: 'Zsofi'),
                  isRequester: true,
                ),
            ]),
          ),
        ],
        child: const TipsterinoApp(),
      ),
    );
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go(location);
    await tester.pumpAndSettle();
  }

  testWidgets('nothing is seen while the feature is off', (tester) async {
    isOn = false;
    hasFriends = false;
    repository.cards = [_card(1)];
    await open(tester, '/home');
    expect(find.text(loc.feed_title), findsNothing);
    expect(find.text(loc.feed_invite_title), findsNothing);
    expect(repository.loads, 0);

    await open(tester, '/settings');
    expect(find.text(loc.settings_tips_shared), findsNothing);

    // Its address, typed into a browser, leads to the home screen.
    await open(tester, '/friends-tips');
    expect(find.byType(MatchFeedScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(repository.loads, 0);
  });

  testWidgets('home shows three cards and leads to all', (tester) async {
    repository.cards = [for (var id = 1; id <= 4; id++) _card(id)];
    await open(tester, '/home');
    expect(find.byType(FeedCardView), findsNWidgets(3));

    final title = find.ancestor(
      of: find.text(loc.feed_title),
      matching: find.byType(Row),
    );
    await tester.tap(
      find.descendant(of: title, matching: find.text(loc.tasks_all)),
    );
    await tester.pumpAndSettle();
    expect(find.byType(MatchFeedScreen), findsOneWidget);
    expect(find.byType(FeedCardView), findsNWidgets(4));
    expect(find.text(loc.feed_shared_info), findsOneWidget);
  });

  testWidgets('tips are hidden until the kickoff', (tester) async {
    repository.cards = [
      _card(1, isRevealed: false, friendCount: 2),
      _card(2, isRevealed: false, friendCount: 1, myOutcomes: ['home']),
    ];
    await open(tester, '/friends-tips');
    expect(find.text(loc.feed_friends_tipped(2)), findsOneWidget);
    expect(find.text(loc.feed_friends_tipped(1)), findsOneWidget);
    expect(find.text('?'), findsNWidgets(3));
    expect(find.text(loc.feed_tip), findsOneWidget, reason: 'only untipped');
    expect(find.text(loc.feed_my_tip(loc.bet_outcome_home)), findsOneWidget);

    // At the kickoff the cards turn over without a touch.
    repository.cards = [
      _card(1, friends: {'Zsofi': 'home', 'Bence': 'away'}),
    ];
    clock.add(_now.add(const Duration(hours: 1)));
    await tester.pumpAndSettle();
    expect(repository.loads, 2);
    expect(find.text('Zsofi'), findsOneWidget);
    expect(find.text('Bence'), findsOneWidget);
  });

  testWidgets('the summary tells who got it right', (tester) async {
    const friends = {'Zsofi': 'home', 'Bence': 'away'};
    repository.cards = [
      _card(1, result: 'draw', myOutcomes: ['draw'], friends: friends),
      _card(2, result: 'draw', myOutcomes: ['home'], friends: friends),
      _card(
        3,
        result: 'home',
        myOutcomes: ['home'],
        friends: {'Zsofi': 'home'},
      ),
      _card(4, result: 'home', myOutcomes: ['home'], friends: friends),
      _card(
        5,
        result: 'away',
        myOutcomes: ['home'],
        community: {'home': 60, 'draw': 15, 'away': 25},
      ),
      _card(6, result: 'home', myOutcomes: ['home']),
      // The match has no result yet.
      _card(7, myOutcomes: ['home']),
    ];
    await open(tester, '/friends-tips');
    expect(find.text(loc.feed_only_me), findsOneWidget);
    expect(find.text(loc.feed_nobody), findsOneWidget);
    expect(find.text(loc.feed_everybody), findsOneWidget);
    expect(find.text(loc.feed_missed_share(25)), findsOneWidget);
    expect(find.text('60%'), findsOneWidget);
    expect(find.text(loc.feed_hit), findsOneWidget);
    expect(find.text(loc.feed_started), findsOneWidget);
    expect(find.byIcon(Icons.check_circle), findsNWidgets(6));
  });

  testWidgets('the odds stay one line high, however many tipped', (
    tester,
  ) async {
    const names = ['Anna', 'Bence', 'Cili', 'Dani', 'Emma', 'Feri'];
    repository.cards = [
      _card(1, result: 'draw', friends: {for (final n in names) n: 'away'}),
      _card(2, friends: {for (final n in names.take(5)) n: 'home'}),
    ];
    await open(tester, '/friends-tips');
    for (final odds in find.byType(OutcomeOdds).evaluate()) {
      expect(odds.size!.height, lessThan(48));
    }

    final first = find.byType(FeedCardView).first;
    Finder inFirst(String text) =>
        find.descendant(of: first, matching: find.text(text));
    expect(inFirst('Dani'), findsOneWidget);
    expect(inFirst('Emma'), findsNothing);
    // For one more person there is no button.
    expect(find.text('Emma'), findsOneWidget);

    await tester.tap(find.text(loc.feed_more_people(2)));
    await tester.pumpAndSettle();
    expect(inFirst('Emma'), findsOneWidget);
    expect(inFirst('Feri'), findsOneWidget);
    expect(find.text(loc.feed_more_people(2)), findsNothing);
  });

  testWidgets('a friend gets a reaction, and it can be taken back', (
    tester,
  ) async {
    repository.cards = [
      _card(1, friends: {'Zsofi': 'home'}),
    ];
    await open(tester, '/friends-tips');
    await tester.tap(find.text('Zsofi'));
    await tester.pumpAndSettle();
    repository.cards = [
      _card(1, friends: {'Zsofi': 'home'}, myReaction: 'clap'),
    ];
    await tester.tap(find.byTooltip(loc.feed_reaction_clap));
    await tester.pumpAndSettle();
    expect(repository.sent.last, (
      fixtureId: 1,
      friendId: 'zsofi',
      reaction: TipReaction.clap,
    ));
    expect(find.bySemanticsLabel(loc.feed_reaction_clap), findsOneWidget);

    repository.answer = false;
    await tester.tap(find.text('Zsofi'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(loc.feed_reaction_clap));
    await tester.pumpAndSettle();
    expect(repository.sent.last.reaction, isNull);
    expect(find.text(loc.feed_reaction_gone), findsOneWidget);
  });

  testWidgets('without friends an invite is offered', (tester) async {
    hasFriends = false;
    await open(tester, '/home');
    expect(find.text(loc.feed_invite_title), findsOneWidget);
    await open(tester, '/friends-tips');
    expect(find.text(loc.feed_empty), findsOneWidget);
    expect(find.text(loc.feed_invite_title), findsOneWidget);
  });

  testWidgets('sharing the tips can be turned off', (tester) async {
    await open(tester, '/settings');
    final row = find.widgetWithText(SwitchListTile, loc.settings_tips_shared);
    bool isOn() => tester.widget<SwitchListTile>(row).value;
    expect(isOn(), isTrue);

    repository.answer = Exception('offline');
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(find.text(loc.settings_save_error), findsOneWidget);
    expect(isOn(), isTrue);

    repository.answer = true;
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(repository.isShared, isFalse);
    expect(isOn(), isFalse);
  });
}
