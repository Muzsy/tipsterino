import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/shared/l10n/date_labels.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/load_error_card.dart';

import '../../domain/badge.dart';
import '../state/badges_providers.dart';

/// The badges on a profile. Hidden while there is nothing to show.
class BadgesCard extends ConsumerWidget {
  const BadgesCard({super.key, this.userId});

  /// Null for the signed-in user, who also sees the missing badges.
  final String? userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final state = ref.watch(badgesProvider(userId));
    if (state.hasError && !state.isLoading) {
      return LoadErrorCard(
        text: loc.badges_load_error,
        onRetry: () => ref.invalidate(badgesProvider(userId)),
      );
    }
    final badges = state.valueOrNull ?? const [];
    if (badges.isEmpty) return const SizedBox.shrink();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Text(
              loc.badges_title,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            LayoutBuilder(
              builder: (context, constraints) {
                // Three in a row on a phone, more on a wide screen.
                final columns = (constraints.maxWidth / 112).floor().clamp(
                  2,
                  6,
                );
                final width = constraints.maxWidth / columns;
                return Wrap(
                  runSpacing: 12,
                  children: [
                    for (final badge in badges)
                      SizedBox(width: width, child: _BadgeTile(badge)),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _BadgeTile extends StatelessWidget {
  const _BadgeTile(this.badge);

  final UserBadge badge;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => showDialog<void>(
          context: context,
          builder: (_) => _BadgeDialog(badge),
        ),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Column(
            spacing: 4,
            children: [
              _BadgePicture(badge, radius: 28),
              Text(
                loc.badgeName(badge.code),
                textAlign: TextAlign.center,
                style: textTheme.bodySmall,
              ),
              if (!badge.isEarned)
                Text(
                  loc.badges_progress(badge.progress, badge.threshold),
                  style: textTheme.bodySmall,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BadgePicture extends StatelessWidget {
  const _BadgePicture(this.badge, {required this.radius});

  final UserBadge badge;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final palette = AppSkin.of(context).palette;
    final colors = Theme.of(context).colorScheme;
    return CircleAvatar(
      radius: radius,
      backgroundColor: badge.isEarned
          ? palette.primary
          : colors.surfaceContainerHighest,
      foregroundColor: badge.isEarned
          ? palette.onPrimary
          : colors.onSurfaceVariant,
      child: Icon(
        badge.isEarned ? _icon(badge.code) : Icons.lock_outline,
        size: radius,
      ),
    );
  }

  static IconData _icon(BadgeCode code) => switch (code) {
    BadgeCode.firstHit => Icons.flag,
    BadgeCode.hits25 => Icons.visibility,
    BadgeCode.hits100 => Icons.gps_fixed,
    BadgeCode.longOdds => Icons.bolt,
    BadgeCode.goalFeast => Icons.sports_soccer,
    BadgeCode.comeback => Icons.replay,
    BadgeCode.tasks10 => Icons.task_alt,
    BadgeCode.tasks50 => Icons.workspace_premium,
    BadgeCode.streak3 => Icons.local_fire_department_outlined,
    BadgeCode.streak7 => Icons.local_fire_department,
    BadgeCode.streak15 => Icons.whatshot,
    BadgeCode.challengeWins5 => Icons.emoji_events,
  };
}

class _BadgeDialog extends StatelessWidget {
  const _BadgeDialog(this.badge);

  final UserBadge badge;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return AlertDialog(
      icon: _BadgePicture(badge, radius: 36),
      title: Text(loc.badgeName(badge.code)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          Text(
            loc.badgeDescription(badge.code, badge.threshold),
            textAlign: TextAlign.center,
          ),
          Text(switch (badge.earnedAt) {
            final time? => loc.badges_earned_at(loc.dateTime(time)),
            null => loc.badges_progress(badge.progress, badge.threshold),
          }, textAlign: TextAlign.center),
          if (badge.xp > 0) Text(loc.badges_xp(badge.xp)),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(MaterialLocalizations.of(context).closeButtonLabel),
        ),
      ],
    );
  }
}

extension BadgeLabels on AppLocalizations {
  String badgeName(BadgeCode code) => switch (code) {
    BadgeCode.firstHit => badge_first_hit,
    BadgeCode.hits25 => badge_hits_25,
    BadgeCode.hits100 => badge_hits_100,
    BadgeCode.longOdds => badge_long_odds,
    BadgeCode.goalFeast => badge_goal_feast,
    BadgeCode.comeback => badge_comeback,
    BadgeCode.tasks10 => badge_tasks_10,
    BadgeCode.tasks50 => badge_tasks_50,
    BadgeCode.streak3 => badge_streak_3,
    BadgeCode.streak7 => badge_streak_7,
    BadgeCode.streak15 => badge_streak_15,
    BadgeCode.challengeWins5 => badge_challenge_wins_5,
  };

  String badgeDescription(BadgeCode code, int count) => switch (code) {
    BadgeCode.firstHit ||
    BadgeCode.hits25 ||
    BadgeCode.hits100 => badge_hits_description(count),
    BadgeCode.longOdds => badge_long_odds_description(count),
    BadgeCode.goalFeast => badge_goal_feast_description(count),
    BadgeCode.comeback => badge_comeback_description(count),
    BadgeCode.tasks10 || BadgeCode.tasks50 => badge_tasks_description(count),
    BadgeCode.streak3 ||
    BadgeCode.streak7 ||
    BadgeCode.streak15 => badge_streak_description(count),
    BadgeCode.challengeWins5 => badge_challenge_wins_description(count),
  };
}
