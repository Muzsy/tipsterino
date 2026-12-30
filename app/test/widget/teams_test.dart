import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tipsterino/l10n/app_localizations_en.dart';
import 'package:tipsterino/src/app/app.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/core/settings/display_settings.dart';
import 'package:tipsterino/src/core/time/clock_provider.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/bets/bets.dart';
import 'package:tipsterino/src/features/daily_question/domain/daily_question.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/invites/domain/invite.dart';
import 'package:tipsterino/src/features/invites/presentation/state/invites_providers.dart';
import 'package:tipsterino/src/features/match_questions/presentation/state/match_questions_providers.dart';
import 'package:tipsterino/src/features/teams/presentation/screens/team_screen.dart';
import 'package:tipsterino/src/features/teams/teams.dart';
import 'package:tipsterino/src/shared/theme/app_look.dart';
import 'package:tipsterino/src/shared/widgets/paper_rain.dart';
import 'package:tipsterino/src/shared/widgets/scoreboard.dart';

import '../support/app_fonts.dart';
import '../support/fake_challenges_repository.dart';
import '../support/fake_invites_repository.dart';
import '../support/fake_match_questions_repository.dart';
import '../support/fake_team_chat_repository.dart';
import '../support/fake_teams_repository.dart';

final _beforeKickoff = DateTime.utc(2030, 1, 10, 12);
final _afterKickoff = DateTime.utc(2030, 1, 10, 18);

void main() {
  final loc = AppLocalizationsEn();
  late FakeTeamsRepository repository;
  late FakeTeamChatRepository chat;
  late FakeInvitesRepository invites;
  late FakeMatchQuestionsRepository answers;
  late List<String> shared;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    repository = FakeTeamsRepository();
    chat = FakeTeamChatRepository();
    invites = FakeInvitesRepository();
    answers = FakeMatchQuestionsRepository();
    shared = [];
  });

  Future<void> open(
    WidgetTester tester,
    String location, {
    bool isEnabled = true,
    AuthStatus status = AuthStatus.authenticated,
    DateTime? now,
    Duration? settingsDelay,
    bool canChallenge = true,
  }) async {
    tester.view.physicalSize = const Size(1800, 6000);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          authNotifierProvider.overrideWith(
            (ref) => AuthNotifier(
              ref,
              initialState: AuthViewState(status: status),
              autoListen: false,
            ),
          ),
          currentUserIdProvider.overrideWithValue(
            status == AuthStatus.authenticated ? 'me' : null,
          ),
          supabaseConfigProvider.overrideWithValue(
            const SupabaseConfiguration(isConfigured: false),
          ),
          appSettingsProvider.overrideWith((_) async {
            if (settingsDelay != null) {
              await Future<void>.delayed(settingsDelay);
            }
            return AppSettings({
              'teams_enabled': isEnabled ? 1 : 0,
              'team_challenges_enabled': canChallenge ? 1 : 0,
            });
          }),
          clockProvider.overrideWith(
            (_) => Stream.value(now ?? _beforeKickoff),
          ),
          teamsRepositoryProvider.overrideWithValue(repository),
          teamChatRepositoryProvider.overrideWithValue(chat),
          invitesRepositoryProvider.overrideWithValue(invites),
          matchQuestionsRepositoryProvider.overrideWithValue(answers),
          shareTextProvider.overrideWithValue((text) async => shared.add(text)),
        ],
        child: const TipsterinoApp(),
      ),
    );
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go(location);
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  testWidgets('nothing of teams is shown while they are off', (tester) async {
    repository
      ..team = testTeam()
      ..match = testTeamMatch();
    await open(tester, '/home', isEnabled: false);
    expect(find.text(loc.teams_match), findsNothing);
    await tap(tester, loc.profileTab);
    expect(find.text(loc.challenges_title), findsOneWidget);
    expect(find.text(loc.teams_title), findsNothing);

    for (final page in ['', '/tips', '/chat', '/members', '/invite']) {
      // The page is opened before the settings are known.
      await open(
        tester,
        '/team$page',
        isEnabled: false,
        settingsDelay: const Duration(seconds: 5),
      );
      expect(find.text(loc.teams_unavailable), findsOneWidget, reason: page);
      expect(find.byType(FilledButton), findsNothing, reason: page);
    }
    expect(repository.inviteCodeCalls, 0);
  });

  testWidgets('a team is created from the profile', (tester) async {
    await open(tester, '/profile');
    await tap(tester, loc.teams_title);
    await tap(tester, loc.teams_create);
    await tester.enterText(find.byType(TextField), 'ab');
    await tap(tester, loc.teams_create);
    expect(find.text(loc.teams_error_name), findsOneWidget);
    expect(repository.calls, isEmpty);

    await tester.enterText(find.byType(TextField), ' Keddi Kispad ');
    repository.refusal = 'rate_limited';
    await tap(tester, loc.teams_create);
    expect(find.text(loc.teams_error_rate_limited), findsOneWidget);

    repository.refusal = null;
    await tap(tester, loc.teams_create);
    await tester.enterText(find.byType(TextField), 'Keddi Kispad');
    await tap(tester, loc.teams_create);
    expect(repository.calls.last, 'create Keddi Kispad');
    expect(find.text('Keddi Kispad'), findsOneWidget);
    expect(find.text(loc.teams_no_match), findsOneWidget);
    expect(find.text(loc.teams_record_title), findsNothing);
  });

  testWidgets('tips are sent for every match of the week', (tester) async {
    repository
      ..team = testTeam()
      ..match = testTeamMatch();
    await open(tester, '/home');
    await tap(tester, loc.teams_versus('Iroda FC'));
    expect(find.text(loc.teams_player_waiting), findsNWidgets(2));
    expect(find.text(loc.teams_record(2, 0, 1)), findsOneWidget);
    await tap(tester, loc.teams_tip);

    await tester.tap(find.text('2.10').first);
    await tester.pumpAndSettle();
    expect(find.text(loc.teams_tip_all(1)), findsOneWidget);
    await tap(tester, loc.challenges_save);
    expect(repository.sent, isEmpty);

    await tester.tap(find.text('3.40').last);
    await tester.pumpAndSettle();
    repository.refusal = 'closed';
    await tap(tester, loc.challenges_save);
    expect(find.text(loc.teams_error_closed), findsOneWidget);
    repository
      ..refusal = null
      ..match = testTeamMatch(iTipped: true);
    await tap(tester, loc.challenges_save);
    expect(repository.sent.last, {1: BetOutcome.home, 2: BetOutcome.away});
    expect(find.text(loc.challenges_saved), findsOneWidget);
    expect(find.text(loc.teams_tippers(1)), findsOneWidget);
  });

  testWidgets('the questions of the team match are answered', (tester) async {
    repository
      ..team = testTeam()
      ..match = testTeamMatch(questions: [testMatchQuestion(7)]);
    await open(tester, '/team/tips');
    await tap(tester, loc.question_no);
    expect(answers.sent, [(7, QuestionAnswer.no)]);
  });

  testWidgets('who changed team waits for the next week', (tester) async {
    repository
      ..team = testTeam()
      ..match = testTeamMatch(canTip: false);
    await open(tester, '/team');
    expect(find.text(loc.teams_status_next_round), findsOneWidget);
    await tap(tester, loc.teams_show_tips);
    expect(find.text(loc.challenges_save), findsNothing);
  });

  testWidgets('after the kickoff the points and the tips are shown', (
    tester,
  ) async {
    repository
      ..team = testTeam()
      ..match = testTeamMatch(
        canTip: false,
        iTipped: true,
        opponentKind: 'field',
        opponentName: null,
        matches: [
          {
            ...testChallengeMatch(1, result: 'home', mine: 'home'),
            'tips': [
              {'nickname': 'Zsófi', 'avatar_key': 'owl', 'outcome': 'draw'},
              {'nickname': null, 'avatar_key': null, 'outcome': 'home'},
            ],
          },
          {...testChallengeMatch(2, mine: 'away'), 'tips': null},
        ],
      );
    await open(tester, '/team', now: _afterKickoff);
    expect(find.text('2.50 – 1.38'), findsOneWidget);
    expect(find.text(loc.teams_opponent_field), findsOneWidget);
    expect(find.text(loc.teams_status_running(1)), findsOneWidget);
    expect(find.text('5.50'), findsOneWidget);
    expect(find.text(loc.teams_player_out), findsOneWidget);
    expect(find.byType(PaperRain), findsNothing);

    await tap(tester, loc.teams_show_tips);
    expect(find.byType(OutcomeButtons), findsNothing);
    expect(
      find.text(loc.challenges_points(loc.bet_outcome_draw, '0.00')),
      findsOneWidget,
    );
    expect(find.text(loc.teams_hidden_member), findsOneWidget);
    expect(find.text(loc.challenges_hidden), findsOneWidget);

    repository.match = testTeamMatch(
      canTip: false,
      iTipped: true,
      result: 'won',
    );
    await open(tester, '/team', now: _afterKickoff);
    expect(find.text(loc.teams_status_won_xp(30)), findsOneWidget);
    expect(find.byType(PaperRain), findsOneWidget);
  });

  testWidgets('the captain manages the team', (tester) async {
    repository.team = testTeam();
    await open(tester, '/team/members');
    expect(find.text(loc.teams_captain), findsOneWidget);
    expect(find.text(loc.teams_resting), findsOneWidget);
    expect(find.text(loc.safety_report_team), findsNothing);

    final menu = find.byTooltip(loc.teams_member_menu('Zsófi'));
    await tester.tap(menu);
    await tester.pumpAndSettle();
    await tap(tester, loc.teams_hand_over);
    await tap(tester, loc.common_cancel);
    expect(repository.calls, isEmpty);
    await tester.tap(menu);
    await tester.pumpAndSettle();
    await tap(tester, loc.teams_remove);
    await tap(tester, loc.teams_remove);
    await tap(tester, loc.teams_rename);
    await tester.enterText(find.byType(TextField), 'New name');
    await tap(tester, loc.teams_rename);
    expect(repository.calls, ['remove m2', 'rename New name']);

    await tap(tester, loc.teams_leave);
    await tap(tester, loc.teams_leave);
    expect(find.text(loc.teams_create), findsOneWidget);
  });

  testWidgets('a member can report the name and only leave', (tester) async {
    repository.team = testTeam(isCaptain: false);
    await open(tester, '/team/members');
    expect(find.byTooltip(loc.teams_member_menu('Zsófi')), findsNothing);
    expect(find.text(loc.teams_rename), findsNothing);
    await tap(tester, loc.safety_report_team);
    expect(find.byType(AlertDialog), findsOneWidget);
  });

  testWidgets('friends are invited with one tap, others found by name', (
    tester,
  ) async {
    repository
      ..team = testTeam()
      ..friends = [
        testTeamInvitee('anna'),
        testTeamInvitee('bela', 'invited'),
        testTeamInvitee('cili', 'member'),
        testTeamInvitee('dani', 'unavailable'),
      ]
      ..players = [testTeamInvitee('stranger')];
    await open(tester, '/team/invite');
    for (final text in [
      loc.teams_invite_one,
      loc.teams_invite_invited,
      loc.teams_invite_member,
      loc.teams_invite_unavailable,
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    // The link is the last way.
    expect(
      tester.getTopLeft(find.text(loc.teams_invite_link_title)).dy,
      greaterThan(tester.getTopLeft(find.text('dani')).dy),
    );

    await tap(tester, loc.teams_invite_one);
    expect(repository.calls, ['invite anna']);
    expect(find.text(loc.teams_invite_invited), findsNWidgets(2));

    Future<void> search(String text) async {
      await tester.enterText(find.byType(TextField), text);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
    }

    await search('s');
    expect(find.text('anna'), findsOneWidget);
    await search('nobody');
    expect(find.text(loc.friends_search_no_results), findsOneWidget);
    await search(' stran ');
    expect(find.text('anna'), findsNothing);
    repository.refusal = 'rate_limited';
    await tap(tester, loc.teams_invite_one);
    expect(find.text(loc.teams_invite_rate_limited), findsOneWidget);
    repository.refusal = null;
    await tap(tester, loc.teams_invite_one);
    expect(repository.calls.last, 'invite stranger');
    expect(find.text(loc.teams_invite_invited), findsOneWidget);

    await tester.tap(find.byTooltip(loc.friends_search_clear));
    await tester.pumpAndSettle();
    expect(find.text('anna'), findsOneWidget);
  });

  testWidgets('nobody can be invited into a full team', (tester) async {
    repository
      ..team = testTeam(maxMembers: 3)
      ..friends = [testTeamInvitee('anna')];
    await open(tester, '/team/invite');
    await tap(tester, loc.teams_invite_one);
    expect(repository.calls, isEmpty);
  });

  testWidgets('an invitation is answered on the page of the team', (
    tester,
  ) async {
    repository.invitations = [
      testTeamInvitation('Zsófi', 'Keddi Kispad'),
      testTeamInvitation('Béla', 'Iroda'),
      testTeamInvitation('Cili', 'Gone'),
    ];
    await open(
      tester,
      '/team',
      settingsDelay: const Duration(milliseconds: 50),
    );
    // Not announced as new: it was there before the app started.
    expect(find.bySemanticsLabel(loc.notice_close), findsNothing);
    final iroda = find.ancestor(
      of: find.text(loc.teams_invitation('Béla', 'Iroda')),
      matching: find.byType(Card),
    );
    await tester.tap(
      find.descendant(of: iroda, matching: find.text(loc.teams_not_now)),
    );
    await tester.pumpAndSettle();
    expect(repository.calls, ['answer to Iroda false']);
    expect(iroda, findsNothing);

    repository.invitationAnswer = 'invalid';
    await tap(tester, loc.teams_join);
    expect(find.text(loc.teams_invitation_gone), findsOneWidget);
    expect(find.text(loc.teams_invitation('Cili', 'Gone')), findsNothing);

    repository.invitationAnswer = 'full';
    await tap(tester, loc.teams_join);
    expect(find.text(loc.teams_error_full), findsOneWidget);

    repository.invitationAnswer = 'joined';
    await tap(tester, loc.teams_join);
    expect(repository.calls.last, 'answer to Keddi Kispad true');
    expect(find.text(loc.teams_join), findsNothing);
    expect(find.text(loc.teams_no_match), findsOneWidget);
  });

  group('after signing up', () {
    Future<String> startPath({String? code = 'teamcode'}) {
      final container = ProviderContainer(
        overrides: [
          signupInviteCodeProvider.overrideWithValue(code),
          invitesRepositoryProvider.overrideWithValue(invites),
          teamsRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);
      return container.read(startPathProvider)();
    }

    test('a team link leads into the team or tells why not', () async {
      expect(await startPath(code: null), '/home');
      expect(await startPath(), '/home', reason: 'invited as a friend');
      invites.invite = const Invite(
        inviter: FriendProfile(id: '', nickname: 'Zsófi'),
        team: (name: 'Keddi Kispad', members: 10, maxMembers: 10),
      );
      expect(await startPath(), '/meghivo/teamcode');
      repository.team = testTeam();
      expect(await startPath(), '/team');
      repository.fails = true;
      expect(await startPath(), '/home');
    });
  });

  testWidgets('the team link is shared, the captain can cancel all', (
    tester,
  ) async {
    const link = 'https://tipsterino.hu/meghivo/teamcode';
    repository.team = testTeam();
    await open(tester, '/team');
    await tap(tester, loc.teams_invite);
    await tap(tester, loc.invites_share);
    expect(shared, [loc.teams_invite_message('Keddi Kispad', link)]);
    await tap(tester, loc.teams_reset_invites);
    await tap(tester, loc.teams_reset_invites);
    expect(repository.calls, ['reset invites']);

    repository.team = testTeam(isCaptain: false);
    await open(tester, '/team/invite');
    expect(find.text(link), findsOneWidget);
    expect(find.text(loc.teams_reset_invites), findsNothing);
  });

  testWidgets('a team invite leads into the team', (tester) async {
    invites.invite = const Invite(
      inviter: FriendProfile(id: '', nickname: 'Zsófi'),
      team: (name: 'Keddi Kispad', members: 4, maxMembers: 10),
    );
    final heading = loc.teams_landing_heading('Zsófi', 'Keddi Kispad');
    await open(tester, '/meghivo/teamcode', status: AuthStatus.unauthenticated);
    expect(find.text(heading), findsOneWidget);
    expect(find.text(loc.teams_landing_guest), findsOneWidget);
    expect(find.text(loc.teams_join), findsNothing);

    repository.joinAnswer = 'full';
    await open(tester, '/meghivo/teamcode');
    await tap(tester, loc.teams_join);
    expect(find.text(loc.teams_error_full), findsOneWidget);
    repository.joinAnswer = 'joined';
    await tap(tester, loc.teams_join);
    expect(repository.calls.last, 'join teamcode');
    expect(invites.redeemed, isEmpty);
    expect(find.byType(TeamScreen), findsOneWidget);
    expect(find.text('Keddi Kispad'), findsOneWidget);
  });

  testWidgets('a team that failed to load can be loaded again', (tester) async {
    repository
      ..team = testTeam()
      ..fails = true;
    await open(tester, '/team');
    expect(find.text(loc.teams_load_error), findsOneWidget);
    repository.fails = false;
    await tap(tester, loc.common_retry);
    expect(find.text('Keddi Kispad'), findsOneWidget);
  });

  testWidgets('the next opponent is chosen from a list', (tester) async {
    repository
      ..team = testTeam()
      ..match = testTeamMatch()
      ..challenges = testTeamChallenges()
      ..rivals = [
        testRival('Iroda FC', isChallenged: true),
        testRival('Lelátó Szélén'),
        testRival('Hétfői Hősök', members: 3, won: 0),
      ];
    await open(tester, '/team');
    expect(find.text(loc.teams_rival_none), findsOneWidget);
    await tap(tester, loc.teams_rival_list);
    expect(find.text('4 members · 3 W, 0 D, 0 L'), findsNWidgets(2));
    expect(find.text('3 members · New team'), findsOneWidget);
    expect(find.text(loc.teams_rival_sent), findsOneWidget);
    await tap(tester, loc.teams_rival_challenge);
    expect(repository.calls, ['challenge Hétfői Hősök']);
    expect(find.text(loc.teams_rival_sent), findsNWidgets(2));
    await tap(tester, loc.teams_rival_sent);
    expect(repository.calls, hasLength(1), reason: 'already challenged');

    repository.challengeRefusal = 'limit';
    await tap(tester, loc.teams_rival_challenge);
    expect(find.text(loc.teams_rival_full), findsOneWidget);

    await tap(tester, loc.teams_rival_listed);
    expect(repository.calls.last, 'listed false');
  });

  testWidgets('a challenge is answered on the page of the team', (
    tester,
  ) async {
    repository
      ..team = testTeam(isCaptain: false)
      ..challenges = testTeamChallenges(received: ['Kanapé XI']);
    await open(tester, '/team');
    await tap(tester, loc.teams_rival_accept);
    expect(repository.calls, ['answer from Kanapé XI true']);
    expect(find.text(loc.teams_rival_accept), findsNothing);
    expect(find.text('Kanapé XI'), findsOneWidget);
    expect(find.textContaining('Tipping opens:'), findsOneWidget);

    // On the list too, and only the captain can take the team off it.
    repository.challenges = testTeamChallenges(received: ['Iroda FC']);
    await open(tester, '/team/opponents');
    expect(find.text(loc.teams_rival_empty), findsOneWidget);
    expect(find.text(loc.teams_rival_listed), findsNothing);
    repository.challengeAnswer = 'invalid';
    await tap(tester, loc.teams_rival_accept);
    expect(find.text(loc.teams_rival_gone), findsOneWidget);
    expect(find.text(loc.teams_rival_accept), findsNothing);
  });

  testWidgets('a small team or the switch hides the list', (tester) async {
    repository
      ..team = testTeam()
      ..challenges = testTeamChallenges(isBigEnough: false)
      ..rivals = [testRival('Iroda FC')];
    await open(tester, '/team');
    expect(find.text(loc.teams_rival_too_small(3)), findsOneWidget);
    expect(find.text(loc.teams_rival_list), findsNothing);

    repository.challenges = testTeamChallenges(received: ['Kanapé XI']);
    await open(tester, '/team', canChallenge: false);
    expect(find.text(loc.teams_rival_next), findsNothing);
    expect(find.text(loc.teams_rival_accept), findsNothing);
    await open(tester, '/team/opponents', canChallenge: false);
    expect(find.text('Iroda FC'), findsNothing);
  });

  testWidgets('the chat shows messages and what happened', (tester) async {
    repository.team = testTeam();
    chat.latest = [
      testChatEntry(
        9,
        kind: 'result',
        from: null,
        data: {
          'opponent_kind': 'team',
          'opponent_name': 'Iroda FC',
          'my_points': 2.5,
          'their_points': 1,
          'result': 'won',
        },
      ),
      testChatEntry(
        8,
        kind: 'match',
        from: null,
        data: {
          'home_team': 'Paks',
          'away_team': 'MTK',
          'home_goals': 2,
          'away_goals': 1,
          'result': 'home',
          'hits': ['Me', 'Zsófi'],
        },
      ),
      testChatEntry(7, content: 'Paks!'),
      testChatEntry(6, from: 'Me', content: 'mine'),
      testChatEntry(5),
      testChatEntry(
        4,
        kind: 'round',
        from: null,
        data: {'opponent_kind': 'favourites', 'result': 'won'},
      ),
      testChatEntry(3, kind: 'joined'),
      testChatEntry(
        2,
        kind: 'challenge_accepted',
        data: {'team_name': 'Kanapé XI'},
      ),
      testChatEntry(
        1,
        kind: 'challenge_agreed',
        from: null,
        data: {'team_name': null},
      ),
    ];
    chat.unread = 1;
    await open(tester, '/team');
    expect(find.text('1'), findsWidgets, reason: 'the badges');
    await tap(tester, loc.play_chat);

    for (final text in [
      loc.teams_chat_result('2.50 – 1.00', loc.teams_status_won),
      '${loc.teams_chat_fixture('Paks', 'MTK', '2–1')}\n'
          '${loc.teams_chat_hits('Me, Zsófi')}',
      'Paks!',
      'mine',
      loc.teams_chat_deleted,
      loc.teams_chat_round(loc.teams_opponent_favourites),
      loc.teams_chat_joined('Zsófi'),
      loc.teams_chat_challenge_accepted('Zsófi', 'Kanapé XI'),
      loc.teams_chat_challenge_agreed(loc.teams_opponent_ended),
    ]) {
      expect(find.text(text), findsOneWidget);
    }
    expect(chat.read, [9]);

    // A new message is on screen, so it is read and gets no notice.
    chat
      ..latest = [testChatEntry(10, content: 'new'), ...chat.latest]
      ..unread = 1
      ..change();
    await tester.pumpAndSettle();
    expect(find.text('new'), findsOneWidget);
    expect(find.text(loc.notice_team_message), findsNothing);
    expect(chat.read, [9, 10]);
  });

  testWidgets('an own message tells how many have read it', (tester) async {
    repository.team = testTeam();
    chat.latest = [
      testChatEntry(3, content: 'theirs'),
      testChatEntry(2, from: 'Me', content: 'new', readBy: 0),
      testChatEntry(1, from: 'Me', content: 'old', readBy: 2),
    ];
    await open(tester, '/team/chat');
    expect(find.byTooltip(loc.chat_sent), findsOneWidget);
    expect(find.byIcon(Icons.done), findsOneWidget);
    expect(find.byIcon(Icons.done_all), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.done_all));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text(loc.teams_chat_read_by(2)), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('a message is sent, a refused one stays in the field', (
    tester,
  ) async {
    repository.team = testTeam();
    await open(tester, '/team/chat');
    expect(find.text(loc.teams_chat_empty), findsOneWidget);
    await tester.enterText(find.byType(TextField), ' hi ');
    await tester.pump();
    chat.refusal = 'rate_limited';
    await tester.tap(find.byIcon(Icons.send));
    await tester.pumpAndSettle();
    expect(find.text(loc.teams_error_rate_limited), findsOneWidget);
    expect(find.text(' hi '), findsOneWidget);
    chat.refusal = null;
    await tester.tap(find.byIcon(Icons.send));
    await tester.pumpAndSettle();
    expect(chat.sent, ['hi']);
    expect(find.text(' hi '), findsNothing);
  });

  testWidgets('older messages load while scrolling back', (tester) async {
    repository.team = testTeam();
    chat
      ..latest = [
        for (var seq = 100; seq > 50; seq--)
          testChatEntry(seq, content: 'message $seq'),
      ]
      ..older = [
        for (var seq = 50; seq > 0; seq--)
          testChatEntry(seq, content: 'message $seq'),
      ];
    await open(tester, '/team/chat');
    await tester.scrollUntilVisible(
      find.text('message 1'),
      500,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
      maxScrolls: 100,
    );
    expect(find.text('message 2'), findsOneWidget);
  });

  testWidgets('only the captain deletes, others can report', (tester) async {
    chat.latest = [testChatEntry(1, content: 'rude')];
    repository.team = testTeam(isCaptain: false);
    await open(tester, '/team/chat');
    await tester.longPress(find.text('rude'));
    await tester.pumpAndSettle();
    expect(find.text(loc.teams_chat_delete), findsNothing);
    await tap(tester, loc.safety_report_message);
    expect(find.text(loc.safety_report_message_info), findsOneWidget);

    repository.team = testTeam();
    await open(tester, '/team/chat');
    await tester.longPress(find.text('rude'));
    await tester.pumpAndSettle();
    await tap(tester, loc.teams_chat_delete);
    await tap(tester, loc.teams_chat_delete);
    expect(chat.deleted, ['id1']);
  });

  testWidgets('a new team message is announced elsewhere', (tester) async {
    repository.team = testTeam();
    await open(tester, '/matches');
    chat
      ..unread = 1
      ..latest = [testChatEntry(1, content: 'hello')]
      ..change();
    await tester.pumpAndSettle();
    await tap(tester, loc.notice_team_message);
    expect(find.text('hello'), findsOneWidget);
  });

  testWidgets('who joins appears without opening the page again', (
    tester,
  ) async {
    repository.team = testTeam();
    await open(tester, '/team/members');
    expect(find.text('Bence'), findsNothing);

    // Joining leaves an entry in the chat that does not count as unread.
    repository.team = testTeam(newcomer: 'Bence');
    chat.change();
    await tester.pumpAndSettle();
    expect(find.text('Bence'), findsOneWidget);
    expect(find.text(loc.notice_team_message), findsNothing);
  });

  testWidgets('no look breaks the name of a team inside a word', (
    tester,
  ) async {
    // The real letters: how wide a name is depends on them.
    await loadAppFonts(tester);
    for (final (mine, theirs) in [
      ('Próba Baglyok', 'Megszűnt csapat'),
      ('Káposztásmegyeriek FC', 'Az esélyesek'),
    ]) {
      repository
        ..team = testTeam(name: mine)
        ..match = testTeamMatch(result: 'won', opponentName: theirs);
      await open(tester, '/team', now: _afterKickoff);
      // A small phone.
      tester.view.physicalSize = const Size(1080, 6000);
      final settings = ProviderScope.containerOf(
        tester.element(find.byType(ScoreboardPanel)),
      ).read(displaySettingsProvider.notifier);
      for (final look in AppLook.values) {
        await settings.setLook(look);
        await tester.pumpAndSettle();
        for (final name in [mine, theirs]) {
          final text = tester.renderObject<RenderParagraph>(
            find.descendant(
              of: find.byType(ScoreboardPanel),
              matching: find.text(name, findRichText: true),
            ),
          );
          for (final word in RegExp(r'\S+').allMatches(name)) {
            final boxes = text.getBoxesForSelection(
              TextSelection(baseOffset: word.start, extentOffset: word.end),
            );
            expect(
              {for (final box in boxes) box.top.round()},
              hasLength(1),
              reason: '${word[0]} in ${look.name}',
            );
          }
        }
      }
    }
  });

  testWidgets('without a team there is no chat', (tester) async {
    await open(tester, '/team/chat');
    expect(find.text(loc.teams_join_hint), findsOneWidget);
  });
}
