import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/time/clock_provider.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/load_error_card.dart';
import 'package:tipsterino/src/shared/widgets/section_title.dart';

import '../state/teams_providers.dart';
import '../team_labels.dart';

/// The weekly team match for the home screen. Hidden without one.
class TeamBlock extends ConsumerWidget {
  const TeamBlock({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(teamsEnabledProvider)) return const SizedBox.shrink();
    final state = ref.watch(teamMatchProvider);
    final match = state.valueOrNull;
    final hasError = state.hasError && !state.isLoading;
    if (match == null && !hasError) return const SizedBox.shrink();
    final loc = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final now = ref.watch(clockProvider).valueOrNull ?? DateTime.now();
    final needsTips = match != null && match.canTipAt(now) && !match.iTipped;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(loc.teams_match),
        if (hasError || match == null)
          LoadErrorCard(onRetry: () => ref.invalidate(teamMatchProvider))
        else
          Card(
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              leading: const Icon(Icons.groups),
              title: Text(loc.teams_versus(loc.teamOpponent(match))),
              subtitle: Text(
                loc.teamStatus(match, now),
                style: needsTips
                    ? textTheme.titleSmall?.copyWith(
                        color: AppSkin.of(context).palette.link,
                      )
                    : null,
              ),
              trailing: match.isOpenAt(now)
                  ? const Icon(Icons.chevron_right)
                  : Text(loc.teamScore(match), style: textTheme.titleMedium),
              onTap: () => context.pushNamed('team'),
            ),
          ),
      ],
    );
  }
}
