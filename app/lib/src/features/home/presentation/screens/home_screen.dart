import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/friends_button.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/bets/bets.dart';
import 'package:tipsterino/src/features/bets/domain/ticket.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/ticket_card.dart';
import 'package:tipsterino/src/features/challenges/presentation/state/challenges_providers.dart';
import 'package:tipsterino/src/features/challenges/presentation/widgets/challenges_block.dart';
import 'package:tipsterino/src/features/cups/presentation/state/cups_providers.dart';
import 'package:tipsterino/src/features/daily_question/presentation/state/daily_question_providers.dart';
import 'package:tipsterino/src/features/daily_question/presentation/widgets/daily_question_block.dart';
import 'package:tipsterino/src/features/events/application/user_events_provider.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/profile_avatar.dart';
import 'package:tipsterino/src/features/first_players/first_players.dart';
import 'package:tipsterino/src/features/gifts/gifts.dart';
import 'package:tipsterino/src/features/guide/guide.dart';
import 'package:tipsterino/src/features/leaderboard/presentation/state/leaderboard_providers.dart';
import 'package:tipsterino/src/features/leaderboard/presentation/state/period_results_providers.dart';
import 'package:tipsterino/src/features/leaderboard/presentation/widgets/period_results_block.dart';
import 'package:tipsterino/src/features/leaderboard/presentation/widgets/weekly_leaderboard_block.dart';
import 'package:tipsterino/src/features/machine/presentation/state/machine_providers.dart';
import 'package:tipsterino/src/features/machine/presentation/widgets/machine_block.dart';
import 'package:tipsterino/src/features/match_feed/presentation/state/match_feed_providers.dart';
import 'package:tipsterino/src/features/match_feed/presentation/widgets/match_feed_block.dart';
import 'package:tipsterino/src/features/matches/domain/match.dart';
import 'package:tipsterino/src/features/matches/presentation/state/leagues_providers.dart';
import 'package:tipsterino/src/features/matches/presentation/state/matches_providers.dart';
import 'package:tipsterino/src/features/matches/presentation/widgets/match_rows.dart';
import 'package:tipsterino/src/features/notifications/notifications.dart';
import 'package:tipsterino/src/features/play/play.dart';
import 'package:tipsterino/src/features/play/presentation/widgets/home_games.dart';
import 'package:tipsterino/src/features/profile/presentation/state/profile_providers.dart';
import 'package:tipsterino/src/features/rewards/rewards.dart';
import 'package:tipsterino/src/features/surprises/surprises.dart';
import 'package:tipsterino/src/features/tasks/presentation/state/tasks_providers.dart';
import 'package:tipsterino/src/features/tasks/presentation/widgets/first_steps_block.dart';
import 'package:tipsterino/src/features/tasks/presentation/widgets/tasks_block.dart';
import 'package:tipsterino/src/features/teams/teams.dart';
import 'package:tipsterino/src/features/tip_helper/presentation/state/tip_helper_providers.dart';
import 'package:tipsterino/src/features/wallet/wallet.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/app_logo.dart';
import 'package:tipsterino/src/shared/widgets/gap_below.dart';
import 'package:tipsterino/src/shared/widgets/legal_links.dart';
import 'package:tipsterino/src/shared/widgets/load_error_card.dart';
import 'package:tipsterino/src/shared/widgets/look_picture.dart';
import 'package:tipsterino/src/shared/widgets/menu_page.dart';
import 'package:tipsterino/src/shared/widgets/section_title.dart';

import '../state/home_highlights_providers.dart';
import '../state/home_providers.dart';
import '../widgets/fresh_results.dart';
import '../widgets/profile_header.dart';

/// What happened to the user's tickets, and what can be bet on today.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  /// From this width the user's own things are beside the matches.
  static const _twoColumnWidth = 900.0;

  /// From this window width the logo is in the side menu.
  static const _sideMenuWidth = 840.0;

  static void _reload(WidgetRef ref) => ref
    ..invalidate(profileProvider(null))
    ..invalidate(homeHighlightsProvider)
    ..invalidate(walletBalanceProvider)
    ..invalidate(unreadEventsProvider)
    ..invalidate(homeOpenTicketsProvider)
    ..invalidate(homeLastSettledProvider)
    ..invalidate(teamMatchProvider)
    ..invalidate(matchFeedProvider)
    ..invalidate(dailyQuestionProvider)
    ..invalidate(machineRoundProvider)
    ..invalidate(machineGamesProvider)
    ..invalidate(challengesProvider)
    ..invalidate(cupsProvider)
    ..invalidate(taskBoardProvider)
    ..invalidate(leaderboardProvider)
    ..invalidate(periodResultsProvider)
    ..invalidate(myGiftsProvider)
    ..invalidate(myFirstPlayerProvider)
    ..invalidate(tipHintsProvider)
    ..invalidate(upcomingMatchesProvider);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final status = ref.watch(authNotifierProvider).status;
    final isGuest =
        status == AuthStatus.offline || status == AuthStatus.unauthenticated;
    final hasCard = !isGuest && ref.watch(homeCardEnabledProvider);
    final hasHub = ref.watch(playHubEnabledProvider);
    final top = [
      if (!hasCard) const BalanceCard(),
      if (!isGuest &&
          !ref.watch(
            dailyBonusClaimProvider.select((state) => state.isClaimedNow),
          ))
        const DailyBonusTile(),
      if (!isGuest) ...const [FirstPlayerSurprise(), NewGiftCard()],
    ];
    // What can be played, then the results, then what is only to look at.
    List<Widget> account({required bool hasMatches}) => hasHub
        ? [
            ...top,
            const HomeWaitingGames(),
            const DailyQuestionBlock(show: QuestionShow.waiting),
            const FirstStepsBlock(),
            const HomeGameOffer(),
            const TasksBlock(),
            if (hasMatches) const _TodayMatches(),
            const FreshResults(),
            const _OpenTickets(),
            const DailyQuestionBlock(show: QuestionShow.done),
            const MatchFeedBlock(),
            const WeeklyLeaderboardBlock(),
          ]
        : [
            ...top,
            const PeriodResultsBlock(),
            const FirstStepsBlock(),
            const TeamBlock(),
            const MatchFeedBlock(),
            const DailyQuestionBlock(),
            const MachineBlock(),
            const ChallengesBlock(),
            const TasksBlock(),
            const _OpenTickets(),
            const _LastResult(),
            const WeeklyLeaderboardBlock(),
            if (hasMatches) const _TodayMatches(),
          ];

    final page = Scaffold(
      appBar: AppBar(
        title: !isGuest && !hasCard
            ? const _Header()
            : MediaQuery.sizeOf(context).width < _sideMenuWidth
            ? AppLogo(height: 36, color: AppSkin.of(context).palette.onBar)
            : Text(loc.homeTab),
        actions: const [FriendsButton(), NotificationsBell()],
      ),
      bottomNavigationBar: const BetSlipBar(),
      body: RefreshIndicator(
        onRefresh: () async {
          _reload(ref);
          // A failed block shows its own error.
          await ref
              .refresh(upcomingMatchesProvider.future)
              .then((_) {}, onError: (_) {});
        },
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= _twoColumnWidth;
            return ListView(
              children: [
                if (hasCard)
                  ProfileHeader(isWide: isWide)
                else
                  LookBanner(height: isWide ? 220 : 128),
                if (!isGuest) const DayNote(),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: isWide
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 24,
                          children: [
                            const Expanded(child: _TodayMatches()),
                            SizedBox(
                              width: 340,
                              child: _Column([
                                if (isGuest)
                                  const _GuestIntro()
                                else
                                  ...account(hasMatches: false),
                              ]),
                            ),
                          ],
                        )
                      : _Column([
                          if (isGuest) ...const [
                            _GuestIntro(),
                            _TodayMatches(),
                          ] else
                            ...account(hasMatches: true),
                        ]),
                ),
                if (isGuest) const LegalLinks(),
              ],
            );
          },
        ),
      ),
    );
    return RefreshOnReturn(
      onReturn: () => _reload(ref),
      child: _GuideStarter(child: page),
    );
  }
}

/// Starts the guide for a new user. Only while this page is on the screen, so
/// it does not interrupt an invitation or a game.
class _GuideStarter extends ConsumerWidget {
  const _GuideStarter({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (MenuPage.maybeOf(context)?.isCurrent ?? true) {
      ref.listen(guideDueProvider, (_, isDue) {
        if (isDue.valueOrNull ?? false) {
          ref.read(guideProvider.notifier).startIfNew();
        }
      });
    }
    return child;
  }
}

class _Column extends StatelessWidget {
  const _Column(this.children);

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [for (final child in children) GapBelow(child: child)],
  );
}

class _Header extends ConsumerWidget {
  const _Header();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider(null)).valueOrNull?.profile;
    if (profile == null) return Text(AppLocalizations.of(context)!.homeTab);
    return InkWell(
      onTap: () => context.go('/profile'),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 12,
        children: [
          ProfileAvatar(profile: profile, radius: 18),
          Flexible(
            child: Text(profile.nickname, overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }
}

class _GuestIntro extends StatelessWidget {
  const _GuestIntro();

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Text(
          loc.home_guest_intro,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        ElevatedButton(
          onPressed: () => context.go('/auth/login'),
          child: Text(loc.homeGuestLoginCta),
        ),
        OutlinedButton(
          onPressed: () => context.go('/auth/register'),
          child: Text(loc.homeGuestRegisterCta),
        ),
      ],
    );
  }
}

/// Shows tickets under a title, nothing while there are none.
class _TicketBlock extends ConsumerWidget {
  const _TicketBlock({
    required this.title,
    required this.tickets,
    required this.onRetry,
  });

  final String title;
  final AsyncValue<List<Ticket>> tickets;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasError = tickets.hasError && !tickets.isLoading;
    final items = tickets.valueOrNull ?? const [];
    if (!hasError && items.isEmpty) return const SizedBox.shrink();
    final now = ref.watchNow();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(title),
        if (hasError)
          LoadErrorCard(onRetry: onRetry)
        else
          for (final ticket in items) TicketCard(ticket: ticket, now: now),
      ],
    );
  }
}

class _OpenTickets extends ConsumerWidget {
  const _OpenTickets();

  @override
  Widget build(BuildContext context, WidgetRef ref) => _TicketBlock(
    title: AppLocalizations.of(context)!.home_open_tickets,
    tickets: ref.watch(homeOpenTicketsProvider),
    onRetry: () => ref.invalidate(homeOpenTicketsProvider),
  );
}

class _LastResult extends ConsumerWidget {
  const _LastResult();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watchNow();
    return _TicketBlock(
      title: AppLocalizations.of(context)!.home_last_result,
      tickets: ref
          .watch(homeLastSettledProvider)
          .whenData(
            (ticket) => [
              if (ticket != null && isRecentResult(ticket, now)) ticket,
            ],
          ),
      onRetry: () => ref.invalidate(homeLastSettledProvider),
    );
  }
}

class _TodayMatches extends ConsumerWidget {
  const _TodayMatches();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final matches = ref.watch(upcomingMatchesProvider);
    final now = ref.watchNow();
    final split = ref.watch(leagueSplitProvider);
    final today = split == null
        ? const <Match>[]
        : nextMatchesToday(matches.valueOrNull ?? const [], now, split);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(
          loc.home_today_matches,
          actionLabel: loc.home_all_matches,
          onAction: () => context.go('/matches'),
        ),
        if (matches.hasError && !matches.isLoading)
          LoadErrorCard(onRetry: () => ref.invalidate(upcomingMatchesProvider))
        else if (!matches.hasValue || split == null)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (today.isEmpty)
          Text(loc.home_no_matches_today)
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = MatchRow.columnsFor(constraints.maxWidth);
              return Column(
                children: [
                  for (final row in MatchRow.split(today, columns))
                    MatchRow(matches: row, columns: columns, now: now),
                ],
              );
            },
          ),
      ],
    );
  }
}
