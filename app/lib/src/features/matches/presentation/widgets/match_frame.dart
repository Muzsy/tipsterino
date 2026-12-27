import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/look_picture.dart';

import '../state/league_table_providers.dart';

/// Card of a match: league, the two teams, and [child] below them.
class MatchFrame extends ConsumerWidget {
  const MatchFrame({
    super.key,
    required this.leagueName,
    required this.homeTeam,
    required this.awayTeam,
    required this.child,
    this.status,
    this.center,
    this.linkedFixtureId,
  });

  final String leagueName;
  final String homeTeam;
  final String awayTeam;
  final Widget child;

  /// Small text beside the league.
  final String? status;

  /// Kickoff or score between the teams.
  final String? center;

  /// A tap opens the page of this match, once the server has match pages.
  final int? linkedFixtureId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final status = this.status;
    final center = this.center;
    final linkedFixtureId = this.linkedFixtureId;
    final hasLink =
        linkedFixtureId != null && ref.watch(matchDataEnabledProvider);
    final content = Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: Text(
                  leagueName,
                  style: muted,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (status != null) Text(status, style: muted),
              if (hasLink)
                Icon(
                  Icons.chevron_right,
                  size: 20,
                  color: theme.colorScheme.onSurfaceVariant,
                  semanticLabel: AppLocalizations.of(context)!.match_open,
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              Expanded(child: _Team(homeTeam)),
              if (center != null)
                Text(center, style: theme.textTheme.titleLarge),
              Expanded(child: _Team(awayTeam)),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
    return Card(
      clipBehavior: hasLink ? Clip.antiAlias : null,
      child: hasLink
          ? InkWell(
              onTap: () => openMatch(context, linkedFixtureId),
              child: content,
            )
          : content,
    );
  }
}

void openMatch(BuildContext context, int fixtureId) =>
    context.pushNamed('match', pathParameters: {'fixtureId': '$fixtureId'});

class _Team extends StatelessWidget {
  const _Team(this.name);

  final String name;

  @override
  Widget build(BuildContext context) => Column(
    spacing: 6,
    children: [
      TeamPicture(name, height: AppSkin.of(context).style.teamHeight),
      Text(
        name,
        textAlign: TextAlign.center,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 18),
      ),
    ],
  );
}
