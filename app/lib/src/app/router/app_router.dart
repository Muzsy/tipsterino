import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'app_shell.dart';
import 'menu_pages.dart';
import 'package:tipsterino/src/features/football_quiz/presentation/football_quiz_game_screen.dart';
import 'package:tipsterino/src/features/card_battle/card_battle.dart';
import 'package:tipsterino/src/features/changing_room/presentation/screens/changing_room_screen.dart';
import 'package:tipsterino/src/features/admin/presentation/screens/admin_screen.dart';
import 'package:tipsterino/src/features/admin/presentation/screens/admin_user_screen.dart';
import 'package:tipsterino/src/features/auth/presentation/state/auth_provider.dart';
import 'package:tipsterino/src/features/auth/presentation/screens/auth_callback_screen.dart';
import 'package:tipsterino/src/features/auth/presentation/screens/delete_account_screen.dart';
import 'package:tipsterino/src/features/auth/presentation/screens/forgot_password_screen.dart';
import 'package:tipsterino/src/features/auth/presentation/screens/login_screen.dart';
import 'package:tipsterino/src/features/auth/presentation/screens/reset_password_screen.dart';
import 'package:tipsterino/src/features/auth/presentation/screens/verify_email_pending_screen.dart';
import 'package:tipsterino/src/features/auth/presentation/screens/sign_up_wizard_screen.dart';
import 'package:tipsterino/src/features/challenges/presentation/screens/challenge_friend_screen.dart';
import 'package:tipsterino/src/features/challenges/presentation/screens/challenge_screen.dart';
import 'package:tipsterino/src/features/challenges/presentation/screens/challenges_screen.dart';
import 'package:tipsterino/src/features/challenges/presentation/screens/new_challenge_screen.dart';
import 'package:tipsterino/src/features/cups/presentation/screens/cup_invite_screen.dart';
import 'package:tipsterino/src/features/cups/presentation/screens/cup_round_screen.dart';
import 'package:tipsterino/src/features/cups/presentation/screens/cup_screen.dart';
import 'package:tipsterino/src/features/cups/presentation/screens/cups_screen.dart';
import 'package:tipsterino/src/features/cups/presentation/screens/new_cup_screen.dart';
import 'package:tipsterino/src/features/events/presentation/screens/events_inbox_screen.dart';
import 'package:tipsterino/src/features/chat/presentation/screens/chat_screen.dart';
import 'package:tipsterino/src/features/friends/presentation/screens/friends_screen.dart';
import 'package:tipsterino/src/features/football_quiz/presentation/football_quiz_providers.dart';
import 'package:tipsterino/src/features/football_quiz/presentation/football_quiz_screen.dart';
import 'package:tipsterino/src/features/bets/presentation/screens/bet_slip_screen.dart';
import 'package:tipsterino/src/features/bets/presentation/screens/ticket_screen.dart';
import 'package:tipsterino/src/features/forum/presentation/screens/forum_screen.dart';
import 'package:tipsterino/src/features/gifts/presentation/screens/gifts_screen.dart';
import 'package:tipsterino/src/features/guest_info/presentation/screens/guest_info_screen.dart';
import 'package:tipsterino/src/features/invites/presentation/screens/invite_friends_screen.dart';
import 'package:tipsterino/src/features/invites/presentation/screens/invite_landing_screen.dart';
import 'package:tipsterino/src/features/leaderboard/presentation/screens/leaderboard_screen.dart';
import 'package:tipsterino/src/features/machine/presentation/screens/machine_screen.dart';
import 'package:tipsterino/src/features/machine/presentation/screens/new_machine_game_screen.dart';
import 'package:tipsterino/src/features/match_feed/presentation/screens/match_feed_screen.dart';
import 'package:tipsterino/src/features/matches/presentation/screens/league_screen.dart';
import 'package:tipsterino/src/features/matches/presentation/screens/match_screen.dart';
import 'package:tipsterino/src/features/membership/presentation/screens/membership_screen.dart';
import 'package:tipsterino/src/features/more_less/more_less.dart';
import 'package:tipsterino/src/features/penalty/penalty.dart';
import 'package:tipsterino/src/features/play/play.dart';
import 'package:tipsterino/src/features/play/presentation/quick_games.dart';
import 'package:tipsterino/src/features/play/presentation/screens/quick_games_screen.dart';
import 'package:tipsterino/src/features/profile/presentation/screens/user_profile_screen.dart';
import 'package:tipsterino/src/features/safety/presentation/blocked_users_screen.dart';
import 'package:tipsterino/src/features/settings/presentation/screens/settings_screen.dart';
import 'package:tipsterino/src/features/shirts/presentation/screens/shirt_screen.dart';
import 'package:tipsterino/src/features/shop/presentation/screens/shop_screen.dart';
import 'package:tipsterino/src/features/tasks/presentation/screens/tasks_screen.dart';
import 'package:tipsterino/src/features/teams/presentation/screens/team_chat_screen.dart';
import 'package:tipsterino/src/features/teams/presentation/screens/team_invite_screen.dart';
import 'package:tipsterino/src/features/teams/presentation/screens/team_members_screen.dart';
import 'package:tipsterino/src/features/teams/presentation/screens/team_opponents_screen.dart';
import 'package:tipsterino/src/features/teams/presentation/screens/team_screen.dart';
import 'package:tipsterino/src/features/teams/presentation/screens/team_tips_screen.dart';
import 'package:tipsterino/src/features/teams/presentation/widgets/teams_gate.dart';
import 'package:tipsterino/src/features/wallet/presentation/screens/coin_transactions_screen.dart';
import 'package:tipsterino/src/shared/widgets/content_width.dart';
import 'package:tipsterino/src/shared/widgets/feature_gate.dart';

GoRouter createAppRouter(Ref ref, {String initialLocation = '/home'}) {
  // Not watched: every event of the session, even a refreshed token, would make
  // a new router, which starts from the front page.
  final refreshNotifier = ref.read(authRefreshNotifierProvider);

  const guestAllowlist = [
    '/home',
    '/matches',
    '/matches/slip',
    '/bets',
    '/forum',
    '/guest-info',
    '/tickets',
    '/leaderboard',
    '/play',
  ];

  bool isGuestRoute(String path) =>
      guestAllowlist.contains(path) ||
      path.startsWith('/matches/league/') ||
      path.startsWith('/matches/match/') ||
      path.startsWith('/meghivo/') ||
      path.startsWith('/auth');

  /// Where signing in leads: back to [from] if it is a page of the app.
  String afterSignIn(String? from) =>
      from != null &&
          from.startsWith('/') &&
          !from.startsWith('//') &&
          !from.startsWith('/auth')
      ? from
      : '/home';

  // The pages of the menu are one page here, which keeps all of them alive. It
  // is there at once: sliding in, it would look like a page on top of the last
  // one. Opened on top of another page, one of them stands alone.
  final openedTabs = <String>{};
  Page<void> menuPage(BuildContext _, GoRouterState state) {
    final path = state.path!;
    final isOnTop = state.pageKey.value != path;
    return NoTransitionPage(
      key: isOnTop ? state.pageKey : const ValueKey('menu'),
      name: state.name,
      child: isOnTop
          ? ContentWidth(
              maxWidth: MenuPages.maxWidth(path),
              child: MenuPages.screens[path]!,
            )
          : MenuPages(path: path, opened: openedTabs),
    );
  }

  var wasSignedIn = false;

  return GoRouter(
    initialLocation: initialLocation,
    refreshListenable: refreshNotifier,
    // An address that does not exist, typed into a browser or from an old link.
    onException: (_, _, router) => router.go('/home'),
    debugLogDiagnostics: false,
    redirect: (context, state) {
      final authState = ref.read(authNotifierProvider);
      final currentPath = state.uri.path;

      if (authState.status == AuthStatus.unknown) {
        return null;
      }

      final isGuest =
          authState.status == AuthStatus.unauthenticated ||
          authState.status == AuthStatus.offline;
      final hasSignedOut = isGuest && wasSignedIn;
      wasSignedIn = authState.status == AuthStatus.authenticated;
      if (isGuest && !isGuestRoute(currentPath)) {
        // Whoever signs in after signing out starts from the front page: it may
        // be somebody else.
        if (hasSignedOut) return '/auth/login';
        return Uri(
          path: '/auth/login',
          queryParameters: {'from': state.uri.toString()},
        ).toString();
      }

      if (authState.status == AuthStatus.authenticated) {
        if (currentPath == '/guest-info') {
          return '/home';
        }
        if (currentPath == '/auth/login' || currentPath == '/auth/register') {
          return afterSignIn(state.uri.queryParameters['from']);
        }
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/auth/login',
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/auth/verify-pending',
        name: 'verifyPending',
        builder: (context, state) => VerifyEmailPendingScreen(
          email: state.uri.queryParameters['email'] ?? '',
        ),
      ),
      GoRoute(
        path: '/auth/callback',
        name: 'authCallback',
        builder: (context, state) => AuthCallbackScreen(uri: state.uri),
      ),
      GoRoute(
        path: '/auth/forgot-password',
        name: 'forgotPassword',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      // Target of the password reset email. Not nested under /auth/callback,
      // because that screen would use up the code of the link.
      GoRoute(
        path: '/auth/callback/reset',
        name: 'resetPassword',
        builder: (context, state) => ResetPasswordScreen(link: state.uri),
      ),
      GoRoute(
        path: '/auth/register',
        name: 'register',
        // Registration v2 single source: /auth/register always opens the wizard.
        builder: (context, state) => const SignUpWizardScreen(),
      ),
      GoRoute(
        path: '/tickets',
        name: 'ticketsRedirect',
        redirect: (context, state) => '/bets',
      ),
      // Page of an invite link, for guests too. The address is in links that
      // were sent, so it must not change.
      GoRoute(
        path: '/meghivo/:code',
        name: 'invite',
        builder: (context, state) =>
            InviteLandingScreen(code: state.pathParameters['code']!),
      ),
      ShellRoute(
        builder: (context, state, child) => AppShell(child: child),
        routes: [
          GoRoute(path: '/home', name: 'home', pageBuilder: menuPage),
          GoRoute(
            path: '/matches',
            name: 'matches',
            pageBuilder: menuPage,
            routes: [
              GoRoute(
                path: 'slip',
                name: 'betSlip',
                builder: (context, state) => const BetSlipScreen(),
              ),
              GoRoute(
                path: 'match/:fixtureId',
                name: 'match',
                redirect: (_, state) =>
                    int.tryParse(state.pathParameters['fixtureId']!) == null
                    ? '/matches'
                    : null,
                builder: (_, state) => FeatureGate(
                  setting: 'match_data_enabled',
                  fallback: '/matches',
                  child: MatchScreen(
                    fixtureId: int.parse(state.pathParameters['fixtureId']!),
                  ),
                ),
              ),
              GoRoute(
                path: 'league/:leagueId',
                name: 'league',
                redirect: (_, state) =>
                    int.tryParse(state.pathParameters['leagueId']!) == null
                    ? '/matches'
                    : null,
                builder: (_, state) => FeatureGate(
                  setting: 'match_data_enabled',
                  fallback: '/matches',
                  child: LeagueScreen(
                    leagueId: int.parse(state.pathParameters['leagueId']!),
                  ),
                ),
              ),
            ],
          ),
          GoRoute(
            path: '/bets',
            name: 'bets',
            pageBuilder: menuPage,
            routes: [
              // Auth-gated: not in the guest allowlist.
              GoRoute(
                path: ':ticketId',
                name: 'ticket',
                builder: (context, state) =>
                    TicketScreen(ticketId: state.pathParameters['ticketId']!),
              ),
            ],
          ),
          // Auth-gated: not in the guest allowlist.
          GoRoute(
            path: '/tasks',
            name: 'tasks',
            builder: (context, state) => const TasksScreen(),
          ),
          // Auth-gated: not in the guest allowlist.
          GoRoute(
            path: '/machine',
            name: 'machine',
            builder: (context, state) => const FeatureGate(
              setting: 'machine_enabled',
              fallback: '/home',
              child: MachineScreen(),
            ),
            routes: [
              GoRoute(
                path: 'new',
                name: 'newMachineGame',
                builder: (context, state) => FeatureGate(
                  setting: 'machine_games_enabled',
                  fallback: '/machine',
                  child: NewMachineGameScreen(
                    fromSlip: state.uri.queryParameters['from'] == 'slip',
                    fromTicketId: state.uri.queryParameters['ticket'],
                  ),
                ),
              ),
              GoRoute(
                path: 'games/:gameId',
                name: 'machineGame',
                builder: (context, state) => FeatureGate(
                  setting: 'machine_games_enabled',
                  fallback: '/machine',
                  child: MachineScreen(gameId: state.pathParameters['gameId']),
                ),
              ),
            ],
          ),
          // Auth-gated: not in the guest allowlist.
          GoRoute(
            path: '/penalty',
            name: 'penalty',
            builder: (context, state) => const FeatureGate(
              setting: penaltySetting,
              fallback: '/home',
              child: PenaltyOpponentsScreen(),
            ),
            routes: [
              GoRoute(
                path: 'send/:friendId',
                name: 'sendPenalty',
                builder: (context, state) => FeatureGate(
                  setting: penaltySetting,
                  fallback: '/home',
                  child: SendPenaltyScreen(
                    friendId: state.pathParameters['friendId']!,
                  ),
                ),
              ),
              GoRoute(
                path: ':duelId',
                name: 'penaltyDuel',
                builder: (context, state) => FeatureGate(
                  setting: penaltySetting,
                  fallback: '/home',
                  child: PenaltyDuelScreen(
                    key: ValueKey(state.pathParameters['duelId']),
                    duelId: state.pathParameters['duelId']!,
                  ),
                ),
              ),
            ],
          ),
          // Auth-gated: not in the guest allowlist.
          GoRoute(
            path: '/more-less',
            name: 'moreLess',
            builder: (context, state) => const FeatureGate(
              setting: moreLessSetting,
              fallback: '/home',
              child: MoreLessScreen(),
            ),
            routes: [
              GoRoute(
                path: ':gameId',
                name: 'moreLessGame',
                builder: (context, state) => FeatureGate(
                  setting: moreLessSetting,
                  fallback: '/home',
                  child: MoreLessGameScreen(
                    key: ValueKey(state.pathParameters['gameId']),
                    gameId: state.pathParameters['gameId']!,
                  ),
                ),
              ),
            ],
          ),
          // Auth-gated: not in the guest allowlist.
          GoRoute(
            path: '/football-quiz',
            name: 'footballQuiz',
            builder: (context, state) => const FeatureGate(
              setting: footballQuizSetting,
              fallback: '/home',
              child: FeatureGate(
                setting: footballQuizChallengesSetting,
                fallback: '/play',
                child: FootballQuizScreen(),
              ),
            ),
            routes: [
              GoRoute(
                path: ':gameId',
                name: 'footballQuizGame',
                builder: (_, state) => FeatureGate(
                  setting: footballQuizSetting,
                  fallback: '/play',
                  child: FeatureGate(
                    setting: footballQuizChallengesSetting,
                    fallback: '/play',
                    child: FootballQuizGameScreen(
                      key: ValueKey(state.pathParameters['gameId']),
                      gameId: state.pathParameters['gameId']!,
                    ),
                  ),
                ),
              ),
            ],
          ),
          GoRoute(
            path: '/card-battle',
            name: 'cardBattle',
            builder: (context, state) => const FeatureGate(
              setting: cardBattleSetting,
              fallback: '/home',
              child: CardBattleScreen(),
            ),
            routes: [
              GoRoute(
                path: ':battleId',
                name: 'cardBattleGame',
                builder: (context, state) => FeatureGate(
                  setting: cardBattleSetting,
                  fallback: '/home',
                  child: CardBattleGameScreen(
                    key: ValueKey(state.pathParameters['battleId']),
                    battleId: state.pathParameters['battleId']!,
                  ),
                ),
              ),
            ],
          ),
          // Auth-gated: not in the guest allowlist.
          GoRoute(
            path: '/cups',
            name: 'cups',
            builder: (context, state) => const FeatureGate(
              setting: 'cups_enabled',
              fallback: '/home',
              child: CupsScreen(),
            ),
            routes: [
              GoRoute(
                path: 'new',
                name: 'newCup',
                builder: (context, state) => const FeatureGate(
                  setting: 'cups_enabled',
                  fallback: '/home',
                  child: NewCupScreen(),
                ),
              ),
              GoRoute(
                path: ':cupId',
                name: 'cup',
                builder: (context, state) => FeatureGate(
                  setting: 'cups_enabled',
                  fallback: '/home',
                  child: CupScreen(cupId: state.pathParameters['cupId']!),
                ),
                routes: [
                  GoRoute(
                    path: 'invite',
                    name: 'cupInvite',
                    builder: (context, state) => FeatureGate(
                      setting: 'cups_enabled',
                      fallback: '/home',
                      child: CupInviteScreen(
                        cupId: state.pathParameters['cupId']!,
                      ),
                    ),
                  ),
                  GoRoute(
                    path: 'rounds/:roundId',
                    name: 'cupRound',
                    builder: (context, state) => FeatureGate(
                      setting: 'cups_enabled',
                      fallback: '/home',
                      child: CupRoundScreen(
                        cupId: state.pathParameters['cupId']!,
                        roundId: state.pathParameters['roundId']!,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          // Auth-gated: not in the guest allowlist.
          GoRoute(
            path: '/changing-room',
            name: 'changing-room',
            builder: (context, state) => const ChangingRoomScreen(),
          ),
          // Auth-gated: not in the guest allowlist.
          GoRoute(
            path: '/shirt',
            name: 'shirt',
            builder: (context, state) => const FeatureGate(
              setting: 'own_shirt_enabled',
              fallback: '/profile',
              child: ShirtScreen(),
            ),
          ),
          // Auth-gated: not in the guest allowlist.
          GoRoute(
            path: '/gifts',
            name: 'gifts',
            builder: (context, state) => const FeatureGate(
              setting: 'monthly_gifts_enabled',
              fallback: '/profile',
              child: GiftsScreen(),
            ),
          ),
          // Auth-gated: not in the guest allowlist. No gate: a member can cancel
          // after it was switched off, and the screen knows when it is off.
          GoRoute(
            path: '/membership',
            name: 'membership',
            builder: (context, state) => MembershipScreen(
              hasPaid: state.uri.queryParameters['paid'] == '1',
            ),
          ),
          // Auth-gated: not in the guest allowlist.
          GoRoute(
            path: '/shop',
            name: 'shop',
            builder: (context, state) => const FeatureGate(
              setting: 'shop_enabled',
              fallback: '/profile',
              child: ShopScreen(),
            ),
          ),
          // Auth-gated: not in the guest allowlist.
          GoRoute(
            path: '/friends-tips',
            name: 'matchFeed',
            builder: (context, state) => const FeatureGate(
              setting: 'feed_enabled',
              fallback: '/home',
              child: MatchFeedScreen(),
            ),
          ),
          GoRoute(
            path: '/play',
            routes: [
              GoRoute(
                path: 'quick-games',
                name: 'quickGames',
                builder: (_, _) => const FeatureGate(
                  setting: 'play_hub_enabled',
                  fallback: '/play',
                  child: FeatureGate(
                    setting: quickGamesCatalogSetting,
                    fallback: '/play',
                    child: QuickGamesScreen(),
                  ),
                ),
              ),
              GoRoute(
                path: 'closed',
                name: 'closedGames',
                builder: (_, _) => const FeatureGate(
                  setting: 'play_hub_enabled',
                  fallback: '/play',
                  child: ClosedGamesScreen(),
                ),
              ),
            ],
            name: 'play',
            pageBuilder: menuPage,
          ),
          GoRoute(
            path: '/leaderboard',
            name: 'leaderboard',
            builder: (context, state) => const LeaderboardScreen(),
          ),
          GoRoute(
            path: '/forum',
            name: 'forum',
            builder: (context, state) => const ForumScreen(),
          ),
          GoRoute(
            path: '/guest-info',
            name: 'guestInfo',
            builder: (context, state) => const GuestInfoScreen(),
          ),
          GoRoute(path: '/profile', name: 'profile', pageBuilder: menuPage),
          GoRoute(
            path: '/settings',
            name: 'settings',
            builder: (context, state) => const SettingsScreen(),
            routes: [
              GoRoute(
                path: 'blocked-users',
                name: 'blockedUsers',
                builder: (context, state) => const BlockedUsersScreen(),
              ),
              GoRoute(
                path: 'delete-account',
                name: 'deleteAccount',
                builder: (context, state) => const DeleteAccountScreen(),
              ),
            ],
          ),
          // Auth-gated, and leads users who are not on the staff to the front page.
          GoRoute(
            path: '/admin',
            name: 'admin',
            builder: (context, state) => const AdminScreen(),
            routes: [
              GoRoute(
                path: 'users/:userId',
                name: 'adminUser',
                builder: (context, state) =>
                    AdminUserScreen(userId: state.pathParameters['userId']!),
              ),
            ],
          ),
          GoRoute(
            path: '/events',
            name: 'events',
            builder: (context, state) => const EventsInboxScreen(),
          ),
          // TippCoin movements — auth-gated (not in guest allowlist). Inside the
          // shell, because a second shell cannot be pushed when a ticket opens.
          GoRoute(
            path: '/transactions',
            name: 'transactions',
            builder: (context, state) => const CoinTransactionsScreen(),
          ),
          // These open each other, so all of them are inside the shell: a second
          // shell cannot be pushed over the first.
          // Chat — 1:1 direct messaging (auth-gated via global redirect).
          // Not in the guest allowlist, so unauthenticated users are redirected to /auth/login.
          GoRoute(
            path: '/chat/:friendId',
            name: 'chat',
            builder: (context, state) {
              final friendId = state.pathParameters['friendId'] ?? '';
              return ChatScreen(friendId: friendId);
            },
          ),
          GoRoute(
            path: '/users/:userId',
            name: 'userProfile',
            builder: (context, state) =>
                UserProfileScreen(userId: state.pathParameters['userId']!),
          ),
          // Friends — auth-gated (not in guest allowlist, so redirect applies).
          GoRoute(
            path: '/friends',
            name: 'friends',
            builder: (context, state) => const FriendsScreen(),
          ),
          GoRoute(
            path: '/invite-friends',
            name: 'inviteFriends',
            builder: (context, state) => const InviteFriendsScreen(),
          ),
          // The user's team, auth-gated.
          GoRoute(
            path: '/team',
            name: 'team',
            builder: (context, state) => const TeamsGate(child: TeamScreen()),
            routes: [
              GoRoute(
                path: 'tips',
                name: 'teamTips',
                builder: (context, state) =>
                    const TeamsGate(child: TeamTipsScreen()),
              ),
              GoRoute(
                path: 'chat',
                name: 'teamChat',
                builder: (context, state) =>
                    const TeamsGate(child: TeamChatScreen()),
              ),
              GoRoute(
                path: 'members',
                name: 'teamMembers',
                builder: (context, state) =>
                    const TeamsGate(child: TeamMembersScreen()),
              ),
              GoRoute(
                path: 'opponents',
                name: 'teamOpponents',
                builder: (context, state) =>
                    const TeamsGate(child: TeamOpponentsScreen()),
              ),
              GoRoute(
                path: 'invite',
                name: 'teamInvite',
                builder: (context, state) =>
                    const TeamsGate(child: TeamInviteScreen()),
              ),
            ],
          ),
          // Challenges, auth-gated.
          GoRoute(
            path: '/challenges',
            name: 'challenges',
            builder: (context, state) => const ChallengesScreen(),
            routes: [
              GoRoute(
                path: 'new',
                name: 'newChallenge',
                builder: (context, state) => ChallengeFriendScreen(
                  fromSlip: state.uri.queryParameters['from'] == 'slip',
                  fromTicketId: state.uri.queryParameters['ticket'],
                ),
              ),
              GoRoute(
                path: 'new/:friendId',
                name: 'newChallengeFor',
                builder: (context, state) => NewChallengeScreen(
                  friendId: state.pathParameters['friendId']!,
                  fromSlip: state.uri.queryParameters['from'] == 'slip',
                  fromTicketId: state.uri.queryParameters['ticket'],
                ),
              ),
              GoRoute(
                path: ':challengeId',
                name: 'challenge',
                builder: (context, state) => ChallengeScreen(
                  challengeId: state.pathParameters['challengeId']!,
                ),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}

final goRouterProvider = Provider<GoRouter>((ref) => createAppRouter(ref));
