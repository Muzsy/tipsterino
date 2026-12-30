import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/membership/membership.dart';
import 'package:tipsterino/src/shared/widgets/small_label.dart';

/// The words of a button that starts a cup. It tells beforehand when that takes
/// a membership.
class StartCupLabel extends ConsumerWidget {
  const StartCupLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(canJoinProvider)) return Text(text);
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 4,
      children: [
        Text(text),
        SmallLabel(AppLocalizations.of(context)!.membership_for_members),
      ],
    );
  }
}
