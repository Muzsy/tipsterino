import 'package:flutter/material.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/bets/bets.dart';
import 'package:tipsterino/src/features/bets/presentation/bet_labels.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/label_value_row.dart';

import '../../domain/challenge.dart';

/// What one side tipped on a match, and what it was worth.
class ChallengeTipRow extends StatelessWidget {
  const ChallengeTipRow({
    super.key,
    required this.name,
    required this.match,
    required this.outcome,
    required this.missingText,
  });

  final String name;
  final ChallengeMatch match;
  final BetOutcome? outcome;
  final String missingText;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final outcome = this.outcome;
    return LabelValueRow(
      name,
      outcome == null
          ? missingText
          : match.isDecided
          ? loc.challenges_points(
              loc.outcome(outcome),
              loc.odds(match.pointsFor(outcome)),
            )
          : '${loc.outcome(outcome)} (${loc.odds(match.odds[outcome]!)})',
      isStrong: outcome != null && outcome == match.result,
    );
  }
}
