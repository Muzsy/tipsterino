import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/profile_avatar.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';

import '../../domain/challenge.dart';
import '../challenge_labels.dart';

/// A challenge in a list. Tapping it opens the details.
class ChallengeTile extends StatelessWidget {
  const ChallengeTile({super.key, required this.challenge, required this.now});

  final Challenge challenge;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final needsAnswer = challenge.needsAnswerAt(now);
    final hasScore =
        challenge.status == ChallengeStatus.finished ||
        challenge.status == ChallengeStatus.accepted &&
            !challenge.canTipAt(now);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: () => context.pushNamed(
          'challenge',
          pathParameters: {'challengeId': challenge.id},
        ),
        leading: ProfileAvatar(profile: challenge.opponent),
        title: Text(loc.challenges_versus(challenge.opponent.nickname)),
        subtitle: Text(
          loc.challengeStatus(challenge, now),
          style: needsAnswer
              ? textTheme.titleSmall?.copyWith(
                  color: AppSkin.of(context).palette.link,
                )
              : null,
        ),
        trailing: hasScore
            ? Text(loc.challengeScore(challenge), style: textTheme.titleMedium)
            : const Icon(Icons.chevron_right),
      ),
    );
  }
}
