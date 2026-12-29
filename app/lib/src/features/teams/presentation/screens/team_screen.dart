import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/time/clock_provider.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/message_view.dart';
import 'package:tipsterino/src/features/events/presentation/widgets/reads_events.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/profile_avatar.dart';
import 'package:tipsterino/src/features/guide/guide.dart';
import 'package:tipsterino/src/features/shop/shop.dart';
import 'package:tipsterino/src/shared/l10n/date_labels.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/theme/result_colors.dart';
import 'package:tipsterino/src/shared/theme/team_colors.dart';
import 'package:tipsterino/src/shared/widgets/hero_box.dart';
import 'package:tipsterino/src/shared/widgets/load_error_card.dart';
import 'package:tipsterino/src/shared/widgets/scene_card.dart';
import 'package:tipsterino/src/shared/widgets/scoreboard.dart';
import 'package:tipsterino/src/shared/widgets/section_title.dart';

import '../../domain/team.dart';
import '../../domain/team_challenge.dart';
import '../../domain/team_match.dart';
import '../state/teams_providers.dart';
import '../team_labels.dart';
import '../widgets/ask_dialogs.dart';
import '../widgets/team_challenge_answer.dart';
import '../widgets/team_invitation_answer.dart';
import '../widgets/team_squad.dart';
import 'team_opponents_screen.dart';

/// The user's team with its weekly match, or how to get into one.
class TeamScreen extends ConsumerStatefulWidget {
  const TeamScreen({super.key});

  @override
  ConsumerState<TeamScreen> createState() => _TeamScreenState();
}

class _TeamScreenState extends ConsumerState<TeamScreen> {
  bool _isCreating = false;

  void _refresh() => ref
    ..invalidate(teamProvider)
    ..invalidate(teamMatchProvider)
    ..invalidate(teamChallengesProvider);

  Future<void> _create() async {
    final loc = AppLocalizations.of(context)!;
    final name = await askTeamName(context, action: loc.teams_create);
    if (name == null || !mounted) return;
    setState(() => _isCreating = true);
    String? message;
    try {
      final reason = await ref.read(teamsRepositoryProvider)!.create(name);
      message = reason == null ? null : loc.teamRefusal(reason);
    } catch (error) {
      debugPrint('Creating the team failed: $error');
      message = loc.unknown_error_try_again;
    }
    if (!mounted) return;
    _refresh();
    setState(() => _isCreating = false);
    if (message == null) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final state = ref.watch(teamProvider);
    final team = state.valueOrNull;
    return ReadsEvents(
      isShown: (event) => event.isTeam,
      child: Scaffold(
        appBar: AppBar(
          title: Text(team?.name ?? loc.teams_title),
          actions: [
            if (team != null)
              IconButton(
                icon: const Icon(Icons.manage_accounts_outlined),
                tooltip: loc.teams_members,
                onPressed: () => context.pushNamed('teamMembers'),
              ),
          ],
        ),
        body: team != null
            ? RefreshIndicator(
                onRefresh: () async {
                  _refresh();
                  try {
                    await ref.read(teamMatchProvider.future);
                  } catch (_) {
                    // The block shows its own error.
                  }
                },
                child: _TeamView(team: team),
              )
            : state.isLoading
            ? const Center(child: CircularProgressIndicator())
            : state.hasError
            ? MessageView(
                text: loc.teams_load_error,
                actionLabel: loc.common_retry,
                onAction: _refresh,
              )
            : _WithoutTeam(onCreate: _isCreating ? null : _create),
      ),
    );
  }
}

class _WithoutTeam extends StatelessWidget {
  const _WithoutTeam({required this.onCreate});

  final VoidCallback? onCreate;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const _Invitations(),
        GuideTarget(
          spot: GuideSpot.team,
          child: HeroBox(
            child: Builder(
              builder: (context) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 8,
                children: [
                  Text(
                    loc.teams_intro_title,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  Text(loc.teams_intro),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(onPressed: onCreate, child: Text(loc.teams_create)),
        const SizedBox(height: 16),
        Text(loc.teams_join_hint, textAlign: TextAlign.center),
      ],
    );
  }
}

/// The teams that wait for the user's answer.
class _Invitations extends ConsumerWidget {
  const _Invitations();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final invitations =
        ref.watch(teamInvitationsProvider).valueOrNull ?? const [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final invitation in invitations)
          Card(
            key: ValueKey(invitation.id),
            margin: const EdgeInsets.only(bottom: 16),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ListTile(
                  leading: ProfileAvatar(profile: invitation.inviter),
                  title: Text(
                    loc.teams_invitation(
                      invitation.inviter.nickname,
                      invitation.teamName,
                    ),
                  ),
                  subtitle: Text(
                    loc.teams_landing_size(
                      invitation.memberCount,
                      invitation.maxMembers,
                    ),
                  ),
                  onTap: () => context.pushNamed(
                    'userProfile',
                    pathParameters: {'userId': invitation.inviter.id},
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: TeamInvitationAnswer(invitation),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _TeamView extends ConsumerWidget {
  const _TeamView({required this.team});

  final Team team;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final unread = ref.watch(unreadTeamMessagesProvider).valueOrNull ?? 0;
    final state = ref.watch(teamMatchProvider);
    final match = state.valueOrNull;
    final now = ref.watch(clockProvider).valueOrNull ?? DateTime.now();
    final (:won, :draw, :lost) = team.record;
    final challenges = ref.watch(teamChallengesProvider).valueOrNull;
    final style = AppSkin.of(context).style;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        const _Invitations(),
        if (challenges != null)
          for (final (:id, team: rival) in challenges.received)
            TeamChallengeCard(
              key: ValueKey(id),
              id: id,
              team: rival,
              minMembers: challenges.minMembers,
            ),
        if (match != null) ...[
          _MatchHero(team: team, match: match, now: now),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () => context.pushNamed('teamTips'),
            child: Text(
              !match.canTipAt(now)
                  ? loc.teams_show_tips
                  : match.iTipped
                  ? loc.teams_change_tips
                  : loc.teams_tip,
            ),
          ),
          SectionTitle(
            match.isOpenAt(now) ? loc.teams_players_open : loc.teams_players,
          ),
          TeamSquad(match: match, now: now),
          if (match.tippers < match.minTippers)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                loc.teams_min_tippers(match.minTippers),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            )
          else if (!match.isOpenAt(now) && match.tippers < match.players.length)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                loc.teams_out_note,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
        ] else if (state.isLoading)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (state.hasError)
          LoadErrorCard(onRetry: () => ref.invalidate(teamMatchProvider))
        else
          HeroBox(child: Text(loc.teams_no_match)),
        if (challenges != null) _NextOpponent(challenges),
        if (won + draw + lost > 0) ...[
          SectionTitle(loc.teams_record_title),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  for (final result in team.latestResults) _ResultMark(result),
                  Text(loc.teams_record(won, draw, lost)),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 16),
        CardGrid(
          columns: 2,
          fillsLastRow: true,
          children: [
            SceneTile(
              colors: style.cupScene,
              art: _art('chat'),
              news: unread,
              title: loc.play_chat,
              onTap: () => context.pushNamed('teamChat'),
            ),
            if (team.freePlaces > 0)
              SceneTile(
                colors: style.machineScene,
                art: _art('invite'),
                title: loc.teams_invite,
                subtitle: loc.teams_invite_intro(team.freePlaces),
                onTap: () => context.pushNamed('teamInvite'),
              ),
          ],
        ),
      ],
    );
  }
}

Widget _art(String name) => Padding(
  padding: const EdgeInsets.only(bottom: 8),
  child: SvgPicture.asset('assets/play/$name.svg', height: 74),
);

/// Whom the team plays next, or how to choose somebody.
class _NextOpponent extends StatelessWidget {
  const _NextOpponent(this.challenges);

  final TeamChallenges challenges;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(loc.teams_rival_next),
        if (challenges.opponent case final opponent?) ...[
          RivalTile(opponent),
          const SizedBox(height: 4),
          Text(switch (challenges.opensAt) {
            final time? => loc.teams_rival_next_at(loc.dateTime(time)),
            null => loc.teams_rival_next_soon,
          }),
        ] else if (!challenges.isBigEnough)
          Text(loc.teams_rival_too_small(challenges.minMembers))
        else ...[
          Text(loc.teams_rival_none),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () => context.pushNamed('teamOpponents'),
            child: Text(loc.teams_rival_list),
          ),
        ],
      ],
    );
  }
}

class _MatchHero extends StatelessWidget {
  const _MatchHero({
    required this.team,
    required this.match,
    required this.now,
  });

  final Team team;
  final TeamMatch match;
  final DateTime now;

  static const _crestSize = 88.0;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final style = AppSkin.of(context).style;
    return ScoreboardPanel(
      colors: style.friendScene,
      isWon: match.result == TeamResult.won,
      picture: Builder(
        builder: (context) => ScoreboardSides(
          left: TeamCrest(team.crest, size: _crestSize),
          right: match.opponentKind == TeamOpponentKind.team
              ? TeamCrest(match.opponentCrest, size: _crestSize)
              // Not one team: a shirt of nobody.
              : Center(
                  child: SvgPicture.string(
                    style.teamSvg(TeamColors.nobody),
                    height: _crestSize * 0.8,
                    excludeFromSemantics: true,
                  ),
                ),
          score: match.isOpenAt(now) ? null : loc.teamScore(match),
        ),
      ),
      children: [
        Builder(
          // The colours of the text are those of the panel.
          builder: (context) {
            final textTheme = Theme.of(context).textTheme;
            return Column(
              spacing: 6,
              children: [
                _Names(team.name, loc.teamOpponent(match)),
                Text(loc.teams_match, style: textTheme.bodySmall),
                Text(
                  loc.teamStatus(match, now),
                  textAlign: TextAlign.center,
                  style: textTheme.titleMedium,
                ),
                Text(
                  loc.teams_average,
                  textAlign: TextAlign.center,
                  style: textTheme.bodySmall,
                ),
                if (match.result != null && match.iTipped)
                  GameReward(game: RewardedGame.teamMatch, id: match.roundId),
              ],
            );
          },
        ),
      ],
    );
  }
}

/// The two teams beside each other, in the same size. A long word makes both
/// smaller, because it would be broken in the middle otherwise.
class _Names extends StatelessWidget {
  const _Names(this.first, this.second);

  /// Below this a name is hard to read, so a longer word is broken after all.
  static const _smallest = 0.55;

  final String first;
  final String second;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.titleMedium!;
    final fontSize = style.fontSize!;
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 32.0;
        final width = (constraints.maxWidth - gap) / 2;
        final longest = '$first $second'
            .split(RegExp(r'\s+'))
            .map((word) => _widthOf(context, word, style))
            .reduce(max);
        final scale = (width / longest).clamp(_smallest, 1.0);
        Widget name(String text) => Expanded(
          child: Text(
            text,
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: style.copyWith(fontSize: fontSize * scale),
          ),
        );
        return Row(
          children: [
            name(first),
            const SizedBox(width: gap),
            name(second),
          ],
        );
      },
    );
  }

  static double _widthOf(BuildContext context, String word, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(
        text: word,
        style: DefaultTextStyle.of(context).style.merge(style),
      ),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    // Rounding must not break the word after all.
    final width = painter.width + 1;
    painter.dispose();
    return width;
  }
}

class _ResultMark extends StatelessWidget {
  const _ResultMark(this.result);

  final TeamResult result;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final skin = AppSkin.of(context);
    return Container(
      constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: switch (result) {
          TeamResult.won => ResultColors.won,
          TeamResult.draw => ResultColors.draw,
          TeamResult.lost => ResultColors.lost,
        },
        borderRadius: BorderRadius.circular(
          skin.style.controlRadius == 0 ? 0 : 18,
        ),
      ),
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: Text(
          loc.teamResultLetter(result),
          style: Theme.of(
            context,
          ).textTheme.titleSmall?.copyWith(color: ResultColors.text),
        ),
      ),
    );
  }
}
