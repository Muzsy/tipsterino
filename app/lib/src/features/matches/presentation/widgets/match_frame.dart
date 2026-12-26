import 'package:flutter/material.dart';

import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/look_picture.dart';

/// Card of a match: league, the two teams, and [child] below them.
class MatchFrame extends StatelessWidget {
  const MatchFrame({
    super.key,
    required this.leagueName,
    required this.homeTeam,
    required this.awayTeam,
    required this.child,
    this.status,
    this.center,
  });

  final String leagueName;
  final String homeTeam;
  final String awayTeam;
  final Widget child;

  /// Small text beside the league.
  final String? status;

  /// Kickoff or score between the teams.
  final String? center;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final status = this.status;
    final center = this.center;
    return Card(
      child: Padding(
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
      ),
    );
  }
}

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
