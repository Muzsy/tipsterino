import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/profile_avatar.dart';
import 'package:tipsterino/src/features/notifications/notifications.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';

import '../../domain/challenge.dart';
import '../challenge_labels.dart';

/// A challenge in a list. Tapping it opens the details.
class ChallengeTile extends ConsumerWidget {
  const ChallengeTile({super.key, required this.challenge, required this.now});

  final Challenge challenge;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final needsAnswer = challenge.needsAnswerAt(now);
    final isNew = ref.watch(
      newsProvider.select((news) => news.challengeIds.contains(challenge.id)),
    );
    final isFinished = challenge.status == ChallengeStatus.finished;
    final hasScore =
        isFinished ||
        challenge.status == ChallengeStatus.accepted &&
            !challenge.canTipAt(now);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: () => context.pushNamed(
          'challenge',
          pathParameters: {'challengeId': challenge.id},
        ),
        leading: Badge(
          isLabelVisible: isNew,
          child: ProfileAvatar(profile: challenge.opponent),
        ),
        title: Text(
          isFinished
              ? loc.challengeStatus(challenge, now)
              : loc.challenges_versus(challenge.opponent.nickname),
        ),
        subtitle: isFinished
            ? null
            : Text(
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
