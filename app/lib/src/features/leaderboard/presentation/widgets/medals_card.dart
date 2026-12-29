import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:tipsterino/l10n/app_localizations.dart';

import '../state/period_results_providers.dart';

/// The medals on a profile, the months first. Hidden while there is none.
class MedalsCard extends ConsumerWidget {
  const MedalsCard({super.key, this.userId});

  /// Null for the signed-in user.
  final String? userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final medals = ref.watch(medalsProvider(userId)).valueOrNull ?? const [];
    if (medals.isEmpty) return const SizedBox.shrink();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Text(
              loc.medals_title,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            for (final medal in medals)
              Row(
                spacing: 12,
                children: [
                  SvgPicture.asset(
                    'assets/play/medal_${medal.place}.svg',
                    height: 56,
                    excludeFromSemantics: true,
                  ),
                  Expanded(
                    child: Text(
                      medal.isMonth
                          ? loc.medals_month(medal.place)
                          : loc.medals_week(medal.place),
                    ),
                  ),
                  Text(loc.medals_count(medal.count)),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
