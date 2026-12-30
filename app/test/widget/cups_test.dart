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
import 'package:tipsterino/src/features/bets/bets.dart';
import 'package:tipsterino/src/features/cups/cups.dart';
import 'package:tipsterino/src/features/cups/domain/cup.dart';
import 'package:tipsterino/src/features/friends/domain/friendship.dart';
import 'package:tipsterino/src/features/friends/providers/friends_providers.dart';
import 'package:tipsterino/src/features/invites/domain/invite.dart';
import 'package:tipsterino/src/features/invites/presentation/state/invites_providers.dart';

import '../support/fake_challenges_repository.dart';
import '../support/fake_cups_repository.dart';
import '../support/fake_invites_repository.dart';

final _now = DateTime.utc(2026, 12, 27, 12);
const _later = '2026-12-27T17:00:00+00:00';
const _earlier = '2026-12-26T17:00:00+00:00';

void main() {
  final loc = AppLocalizationsEn();
  late FakeCupsRepository cups;
  late FakeInvitesRepository invites;
  late List<String> shared;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    cups = FakeCupsRepository();
    invites = FakeInvitesRepository();
    shared = [];
  });

  Future<void> open(
    WidgetTester tester,
    String location, {
    bool isEnabled = true,
    bool hasHub = false,
    bool hasFriends = true,
    Size size = const Size(1320, 6000),
  }) async {
    tester.view.physicalSize = size;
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
          appSettingsProvider.overrideWith(
            (_) async => AppSettings({
              'cups_enabled': isEnabled ? 1 : 0,
              'cup_week_matches': 5,
              'cup_day_matches': 3,
              'play_tab_enabled': 1,
              'play_hub_enabled': hasHub ? 1 : 0,
            }),
          ),
          clockProvider.overrideWith((_) => Stream.value(_now)),
          cupsRepositoryProvider.overrideWithValue(cups),
          invitesRepositoryProvider.overrideWithValue(invites),
          shareTextProvider.overrideWithValue((text) async => shared.add(text)),
          acceptedFriendsProvider.overrideWith(
            (_) => Stream.value([
              for (final name in hasFriends ? ['Anna', 'Bence'] : const [])
                Friendship(
                  userId: 'me',
                  friendId: 'id-$name',
                  isRequester: true,
                  status: FriendStatus.accepted,
                  createdAt: _now,
                  profile: FriendProfile(id: 'id-$name', nickname: name),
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

  testWidgets('nothing opens while cups are switched off', (tester) async {
    cups.cups = [testCup()];
    for (final location in ['/cups', '/cups/new', '/cups/c1']) {
      await open(tester, location, isEnabled: false);
      expect(find.text(loc.cups_title), findsNothing, reason: location);
      expect(find.text('Kispad Kupa'), findsNothing, reason: location);
      expect(find.text(loc.cups_create), findsNothing, reason: location);
    }
  });

  testWidgets('a daily cup is started with the chosen friends', (tester) async {
    await open(tester, '/cups');
    expect(find.text(loc.cups_intro), findsOneWidget);
    await tester.tap(find.text(loc.cups_new));
    await tester.pumpAndSettle();

    await tester.tap(find.text(loc.cups_create));
    await tester.pumpAndSettle();
    expect(cups.created, isEmpty, reason: 'it has no name');

    await tester.enterText(find.byType(TextField), ' Office Cup ');
    await tester.tap(find.bySemanticsLabel(loc.cups_trophy('mug')));
    await tester.tap(find.text(loc.cups_rhythm_day));
    await tester.pumpAndSettle();
    expect(find.text(loc.cups_rhythm_day_hint(3)), findsOneWidget);
    for (final days in [5, 7, 14]) {
      expect(find.text(loc.cups_length_days(days)), findsOneWidget);
    }
    await tester.tap(find.text(loc.cups_length_days(5)));
    await tester.tap(find.text('Anna'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(loc.cups_create));
    await tester.pumpAndSettle();

    expect(cups.created, [
      (
        name: 'Office Cup',
        trophy: CupTrophy.mug,
        rhythm: CupRhythm.day,
        length: 5,
      ),
    ]);
    expect(cups.invited, ['id-Anna']);
    expect(find.text(loc.cups_status_missing(3)), findsOneWidget);
  });

  testWidgets('the perk of the beta is told only once', (tester) async {
    cups.hasBetaPerkNotice = true;
    await open(tester, '/cups/new');
    expect(find.text(loc.cups_beta_perk), findsOneWidget);
    await open(tester, '/cups');
    await open(tester, '/cups/new');
    expect(find.text(loc.cups_beta_perk), findsNothing);
  });

  testWidgets(
    'on a phone a missing name is shown, and friends are not needed',
    (tester) async {
      await open(
        tester,
        '/cups/new',
        hasFriends: false,
        size: const Size(1080, 1700),
      );
      await tester.drag(find.byType(ListView), const Offset(0, -2000));
      await tester.pumpAndSettle();
      expect(find.text(loc.cups_no_friends_yet), findsOneWidget);
      expect(find.byType(TextField).hitTestable(), findsNothing);
      await tester.tap(find.text(loc.cups_create));
      await tester.pumpAndSettle();
      expect(find.text(loc.teams_error_name).hitTestable(), findsOneWidget);
      expect(tester.testTextInput.isVisible, isTrue);

      await tester.enterText(find.byType(TextField), 'Office Cup');
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, -2000));
      await tester.pumpAndSettle();
      await tester.tap(find.text(loc.cups_create));
      await tester.pumpAndSettle();
      expect(cups.created, hasLength(1));
    },
  );

  testWidgets('a refused cup says why', (tester) async {
    cups.refusal = 'too_many_cups';
    await open(tester, '/cups/new');
    await tester.enterText(find.byType(TextField), 'Office Cup');
    await tester.tap(find.text(loc.cups_create));
    await tester.pumpAndSettle();
    expect(find.text(loc.cups_error_too_many), findsOneWidget);
  });

  testWidgets('an invitation can be accepted from the hub', (tester) async {
    cups.cups = [testCup(isOrganiser: false, hasJoined: false)];
    await open(tester, '/play', hasHub: true);
    expect(find.text(loc.cups_invitation('Zsófi')), findsOneWidget);
    await tester.tap(find.text(loc.cups_join));
    await tester.pumpAndSettle();
    expect(cups.answers, [true]);
  });

  testWidgets('an invitation can be declined on the cup', (tester) async {
    cups.cups = [testCup(isOrganiser: false, hasJoined: false)];
    await open(tester, '/cups/c1');
    expect(find.text(loc.cups_free), findsOneWidget);
    expect(
      find.textContaining('For 4 weeks you all tip on the same 5 games'),
      findsOneWidget,
    );
    await tester.tap(find.text(loc.teams_not_now));
    await tester.pumpAndSettle();
    expect(cups.answers, [false]);
    expect(find.text('Kispad Kupa'), findsNothing);
  });

  testWidgets('the organiser invites friends and shares the link', (
    tester,
  ) async {
    cups.cups = [testCup()];
    await open(tester, '/cups/c1');
    await tester.tap(find.text(loc.cups_invite));
    await tester.pumpAndSettle();
    expect(find.text('1 of 16 places are taken.'), findsOneWidget);
    await tester.tap(find.text(loc.teams_invite_one).last);
    await tester.pumpAndSettle();
    expect(cups.invited, ['id-Bence']);
    await tester.tap(find.text(loc.invites_share));
    await tester.pumpAndSettle();
    expect(shared.single, contains('/meghivo/abcdefghij'));
  });

  Map<String, dynamic> round({
    bool isClosed = false,
    String? mine,
    List<Map<String, dynamic>>? tips,
  }) => {
    'round_id': 'r1',
    'number': 1,
    'closes_at': isClosed ? _earlier : _later,
    'closed_at': null,
    'tippers': 2,
    'matches': [
      for (final id in [1, 2])
        {...testChallengeMatch(id, mine: mine), 'tips': tips},
    ],
  };

  testWidgets('tips are sent for every match of the open round', (
    tester,
  ) async {
    cups
      ..cups = [
        testCup(rounds: [testCupRound(1, closesAt: _later)]),
      ]
      ..round = round();
    await open(tester, '/cups/c1');
    await tester.tap(find.text(loc.teams_tip));
    await tester.pumpAndSettle();
    expect(find.text(loc.cups_tippers(2)), findsOneWidget);

    await tester.tap(find.text('2.10').first);
    await tester.pumpAndSettle();
    expect(find.text(loc.teams_tip_all(1)), findsOneWidget);
    await tester.tap(find.text('3.40').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(loc.challenges_save));
    await tester.pumpAndSettle();
    expect(cups.sent, [
      {1: BetOutcome.home, 2: BetOutcome.away},
    ]);
    expect(find.text(loc.challenges_saved), findsOneWidget);
  });

  testWidgets('the tips of the others show once the server sends them', (
    tester,
  ) async {
    cups.cups = [
      testCup(rounds: [testCupRound(1, closesAt: _earlier, hasTipped: true)]),
    ];
    cups.round = round(isClosed: true, mine: 'home');
    await open(tester, '/cups/c1/rounds/r1');
    expect(find.text(loc.challenges_hidden), findsNWidgets(2));

    cups.round = round(
      isClosed: true,
      mine: 'home',
      tips: [
        {'nickname': 'Anna', 'outcome': 'draw'},
        {'nickname': null, 'outcome': 'away'},
      ],
    );
    await open(tester, '/cups');
    await open(tester, '/cups/c1/rounds/r1');
    expect(find.text('Anna'), findsNWidgets(2));
    expect(find.text(loc.teams_hidden_member), findsNWidgets(2));
    expect(find.text(loc.challenges_save), findsNothing);
  });

  testWidgets('a finished cup shows the winner and starts the next one', (
    tester,
  ) async {
    cups.cups = [
      testCup(
        isFinished: true,
        isJoinable: false,
        players: [
          testCupPlayer(
            'Zsófi',
            isMe: true,
            points: 21.4,
            hits: 9,
            isWinner: true,
          ),
          testCupPlayer('Anna', points: 18.2, hits: 8, place: 2),
        ],
        rounds: [
          testCupRound(1, closesAt: _earlier, isFinished: true, points: 4),
          testCupRound(
            2,
            closesAt: _earlier,
            isFinished: true,
            hasTipped: true,
            points: 2,
            isDropped: true,
          ),
        ],
        history: [
          {
            'edition': 1,
            'winners': ['Zsófi'],
          },
        ],
      ),
    ];
    await open(tester, '/cups/c1');
    expect(find.text(loc.cups_status_won), findsOneWidget);
    expect(find.text(loc.cups_dropped), findsOneWidget);
    expect(find.text(loc.cups_missed), findsOneWidget);
    expect(find.text(loc.cups_history), findsOneWidget);

    await tester.tap(find.text(loc.cups_share_button));
    await tester.pumpAndSettle();
    expect(shared.single, contains('Zsófi'));

    await tester.tap(find.text(loc.cups_repeat));
    await tester.pumpAndSettle();
    expect(find.text(loc.cups_edition('Kispad Kupa', 2)), findsOneWidget);
  });

  testWidgets('leaving asks first', (tester) async {
    cups.cups = [testCup(isOrganiser: false)];
    await open(tester, '/cups/c1');
    await tester.tap(find.byType(PopupMenuButton<void>));
    await tester.pumpAndSettle();
    await tester.tap(find.text(loc.cups_leave));
    await tester.pumpAndSettle();
    expect(cups.left, isEmpty);
    await tester.tap(find.widgetWithText(TextButton, loc.cups_leave));
    await tester.pumpAndSettle();
    expect(cups.left, ['c1']);
  });

  testWidgets('the link leads into the cup', (tester) async {
    cups.cups = [testCup(isOrganiser: false)];
    invites.invite = Invite.fromMap(const {
      'kind': 'cup',
      'nickname': 'Zsófi',
      'avatar_key': 'owl',
      'cup_name': 'Kispad Kupa',
      'trophy': 3,
      'member_count': 2,
      'max_members': 16,
    });
    await open(tester, '/meghivo/abcdefghij');
    expect(
      find.text(loc.cups_landing_heading('Zsófi', 'Kispad Kupa')),
      findsOneWidget,
    );
    cups.joinAnswer = 'full';
    await tester.tap(find.text(loc.cups_join));
    await tester.pumpAndSettle();
    expect(find.text(loc.cups_error_full), findsOneWidget);

    cups.joinAnswer = 'joined';
    await tester.tap(find.text(loc.cups_join));
    await tester.pumpAndSettle();
    expect(cups.joined, ['abcdefghij', 'abcdefghij']);
    expect(find.text(loc.cups_status_missing(3)), findsOneWidget);
  });
}
