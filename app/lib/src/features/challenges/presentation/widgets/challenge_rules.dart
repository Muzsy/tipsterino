import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';

class ChallengeRules extends ConsumerWidget {
  const ChallengeRules({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final xp = ref.watch(appSettingsProvider).valueOrNull?['challenge_win_xp'];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        [
          loc.challenges_rules,
          if (xp != null && xp > 0) loc.challenges_rules_xp(xp),
        ].join(' '),
        style: Theme.of(context).textTheme.bodySmall,
      ),
    );
  }
}
