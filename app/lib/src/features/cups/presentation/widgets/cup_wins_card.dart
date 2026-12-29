import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';

import '../state/cups_providers.dart';
import 'trophy_picture.dart';

/// The trophies on a profile. Hidden while there is none.
class CupWinsCard extends ConsumerWidget {
  const CupWinsCard({super.key, this.userId});

  /// Null for the signed-in user.
  final String? userId;

  /// The others are only counted.
  static const _shown = 8;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final wins = ref.watch(cupWinsProvider(userId)).valueOrNull ?? const [];
    if (wins.isEmpty) return const SizedBox.shrink();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Text(
              loc.cups_wins(wins.length),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final trophy in wins.take(_shown))
                  TrophyPicture(trophy, height: 64),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
