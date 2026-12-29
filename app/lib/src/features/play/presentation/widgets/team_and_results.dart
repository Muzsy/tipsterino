import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/bets/presentation/bet_labels.dart';
import 'package:tipsterino/src/features/cups/cups.dart';
import 'package:tipsterino/src/features/cups/domain/cup.dart';
import 'package:tipsterino/src/features/cups/presentation/widgets/trophy_picture.dart';
import 'package:tipsterino/src/features/leaderboard/presentation/state/leaderboard_providers.dart';
import 'package:tipsterino/src/features/leaderboard/presentation/widgets/weekly_leaderboard_block.dart';
import 'package:tipsterino/src/features/notifications/notifications.dart';
import 'package:tipsterino/src/features/shop/domain/shop.dart';
import 'package:tipsterino/src/features/shop/presentation/widgets/team_crest.dart';
import 'package:tipsterino/src/features/teams/teams.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/theme/team_colors.dart';
import 'package:tipsterino/src/shared/widgets/scene_card.dart';
import 'package:tipsterino/src/shared/widgets/section_title.dart';

/// The team, the cups, the leaderboard and the finished games, one picture for
/// each.
class TeamAndResults extends ConsumerWidget {
  const TeamAndResults({super.key});

  /// From this width all of them are beside each other.
  static const _wideFrom = 600.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final style = AppSkin.of(context).style;
    final news = ref.watch(newsProvider);
    final team = ref.watch(teamProvider).valueOrNull;
    final place = ref
        .watch(leaderboardProvider(WeeklyLeaderboardBlock.query))
        .valueOrNull
        ?.me
        ?.rank;
    final cup = (ref.watch(cupsProvider).valueOrNull ?? const <Cup>[])
        .where((cup) => cup.hasJoined)
        .firstOrNull;
    final hasTeams = ref.watch(teamsEnabledProvider);
    final tiles = [
      if (hasTeams)
        SceneTile(
          colors: style.friendScene,
          art: _TeamArt(crest: team?.crest, hasTeam: team != null),
          // The messages have their own number.
          news: team == null ? news.team : news.team - news.teamMessages,
          title: loc.teams_title,
          subtitle: team?.name ?? loc.play_team_hint,
          onTap: () => context.pushNamed('team'),
          action: team == null
              ? null
              : TextButton.icon(
                  onPressed: () => context.pushNamed('teamChat'),
                  icon: const Icon(Icons.chat_bubble_outline),
                  label: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 8,
                    children: [
                      Flexible(child: Text(loc.play_chat)),
                      if (news.teamMessages > 0) NewsCount(news.teamMessages),
                    ],
                  ),
                ),
        ),
      if (ref.watch(cupsEnabledProvider))
        SceneTile(
          colors: style.cupScene,
          art: const _CupArt(),
          title: loc.cups_title,
          subtitle: cup?.name ?? loc.cups_new_hint,
          onTap: () => context.pushNamed('cups'),
        ),
      SceneTile(
        colors: style.machineScene,
        art: const _LeaderboardArt(),
        title: loc.leaderboardTab,
        subtitle: place == null
            ? loc.play_leaderboard_hint
            : loc.play_place(loc.number(place)),
        onTap: () => context.pushNamed('leaderboard'),
      ),
      SceneTile(
        colors: style.friendScene,
        art: SvgPicture.asset('assets/play/results.svg', height: 84),
        title: loc.play_closed,
        subtitle: loc.play_closed_hint,
        onTap: () => context.pushNamed('closedGames'),
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionTitle(
            hasTeams ? loc.play_team_and_results : loc.play_results_title,
          ),
          CardGrid(
            columns: constraints.maxWidth >= _wideFrom ? tiles.length : 2,
            fillsLastRow: true,
            children: tiles,
          ),
        ],
      ),
    );
  }
}

/// The crest of the user's team between two teams of the look.
class _TeamArt extends StatelessWidget {
  const _TeamArt({required this.crest, required this.hasTeam});

  final ShopProduct? crest;
  final bool hasTeam;

  static const _teams = [
    TeamColors(Color(0xFF111111), Color(0xFFFFFFFF), TeamPattern.stripes),
    TeamColors(Color(0xFFB3202C), Color(0xFFFFFFFF), TeamPattern.sleeves),
    TeamColors(Color(0xFF17683A), Color(0xFFFFFFFF), TeamPattern.hoops),
  ];

  @override
  Widget build(BuildContext context) {
    final style = AppSkin.of(context).style;
    Widget team(TeamColors colors, double height) =>
        SvgPicture.string(style.teamSvg(colors), height: height);
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        spacing: 4,
        children: [
          team(_teams[0], 42),
          if (hasTeam) TeamCrest(crest, size: 72) else team(_teams[2], 58),
          team(_teams[1], 42),
        ],
      ),
    );
  }
}

class _CupArt extends StatelessWidget {
  const _CupArt();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.only(bottom: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        TrophyPicture(CupTrophy.mug, height: 58),
        TrophyPicture(CupTrophy.classic, height: 80),
        TrophyPicture(CupTrophy.ball, height: 58),
      ],
    ),
  );
}

/// Three players of the look on the podium.
class _LeaderboardArt extends StatelessWidget {
  const _LeaderboardArt();

  @override
  Widget build(BuildContext context) {
    final skin = AppSkin.of(context);
    return SizedBox(
      width: 130,
      height: 90,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            bottom: 0,
            child: SvgPicture.asset('assets/play/podium.svg', width: 130),
          ),
          for (final (key, left, bottom) in [
            ('fox', 48.0, 53.0),
            ('owl', 5.0, 38.0),
            ('bear', 91.0, 29.0),
          ])
            Positioned(
              left: left,
              bottom: bottom,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(
                  skin.style.controlRadius.clamp(0, 17),
                ),
                child: SvgPicture.asset(
                  skin.look.avatarAsset(key),
                  width: 34,
                  height: 34,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
