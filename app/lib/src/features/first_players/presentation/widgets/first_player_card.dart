import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';

import '../state/first_players_providers.dart';
import 'first_player_badge.dart';
import 'first_player_sheet.dart';

/// The badge on a profile, nothing for those who have not got it. Its owner can
/// put the shirt on and take it off from here.
class FirstPlayerCard extends ConsumerWidget {
  const FirstPlayerCard({super.key, required this.userId, this.isOwn = false});

  final String userId;
  final bool isOwn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasBadge = ref.watch(isFirstPlayerProvider(userId)).valueOrNull;
    if (hasBadge != true) return const SizedBox.shrink();
    final loc = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: isOwn
            ? () => showFirstPlayer(context, userId: userId, isNew: false)
            : null,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            spacing: 16,
            children: [
              const ExcludeSemantics(child: FirstPlayerBadge(height: 96)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Text(loc.og_name, style: textTheme.titleMedium),
                    Text(loc.og_badge_hint),
                  ],
                ),
              ),
              if (isOwn) const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}
