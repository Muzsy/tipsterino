import 'package:flutter/material.dart';

import 'package:tipsterino/l10n/app_localizations.dart';

/// The level of a user, below the name.
class LevelChip extends StatelessWidget {
  const LevelChip(this.level, {super.key});

  final int level;

  @override
  Widget build(BuildContext context) => Chip(
    avatar: const Icon(Icons.star, size: 18),
    label: Text(AppLocalizations.of(context)!.tasks_level(level)),
  );
}
