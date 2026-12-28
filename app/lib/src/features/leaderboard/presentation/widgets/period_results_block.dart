import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/bets/presentation/bet_labels.dart';
import 'package:tipsterino/src/features/profile/presentation/state/profile_providers.dart';

import '../../domain/period_result.dart';
import '../state/period_results_providers.dart';

/// How the last week and month ended, until the user closes the card.
class PeriodResultsBlock extends ConsumerWidget {
  const PeriodResultsBlock({super.key});

  Future<void> _hide(
    BuildContext context,
    WidgetRef ref,
    PeriodResult result,
  ) async {
    final loc = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(periodResultsRepositoryProvider)?.hide(result.id);
      if (context.mounted) ref.invalidate(periodResultsProvider);
    } catch (error) {
      debugPrint('Closing the result failed: $error');
      messenger.showSnackBar(
        SnackBar(content: Text(loc.unknown_error_try_again)),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final results = ref.watch(periodResultsProvider).valueOrNull ?? const [];
    if (results.isEmpty) return const SizedBox.shrink();
    final myId = ref.watch(profileProvider(null)).valueOrNull?.profile.id;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final result in results)
          _ResultCard(
            key: ValueKey(result.id),
            result: result,
            myId: myId,
            onClose: () => _hide(context, ref, result),
          ),
      ],
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({
    super.key,
    required this.result,
    required this.myId,
    required this.onClose,
  });

  final PeriodResult result;
  final String? myId;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final PeriodResult(:rank, :bestTip, :friendsWinner, :net) = result;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    result.isMonth ? loc.result_month : loc.result_week,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  onPressed: onClose,
                  tooltip: loc.result_close,
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            Text(
              rank == null
                  ? loc.result_no_place
                  : loc.result_place(loc.number(rank), result.players),
              style: theme.textTheme.titleLarge,
            ),
            Text(
              loc.result_summary(
                '${net > 0 ? '+' : ''}${loc.coins(net)}',
                result.won,
                result.won + result.lost,
              ),
            ),
            if (bestTip != null)
              Text(
                loc.result_best_tip(
                  '${bestTip.homeTeam} – ${bestTip.awayTeam}',
                  loc.outcome(bestTip.outcome),
                  loc.odds(bestTip.odds),
                ),
              ),
            if (friendsWinner != null)
              Text(
                friendsWinner.id == myId
                    ? loc.result_friends_me
                    : loc.result_friends(friendsWinner.nickname),
              ),
          ],
        ),
      ),
    );
  }
}
