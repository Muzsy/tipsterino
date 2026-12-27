import 'package:flutter/material.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';

import '../../domain/daily_question.dart';

/// The possible answers of a question about a match.
class AnswerButtons extends StatelessWidget {
  const AnswerButtons({
    super.key,
    required this.options,
    required this.homeTeam,
    required this.awayTeam,
    required this.selected,
    required this.correct,
    required this.onSelected,
  });

  final List<QuestionAnswer> options;
  final String homeTeam;
  final String awayTeam;
  final QuestionAnswer? selected;

  /// Known only after the match.
  final QuestionAnswer? correct;

  /// Null when nothing can be changed. Not called for the selected answer.
  final ValueChanged<QuestionAnswer>? onSelected;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final onSelected = this.onSelected;
    final buttons = [
      for (final option in options)
        _AnswerButton(
          loc.answerLabel(option, homeTeam: homeTeam, awayTeam: awayTeam),
          isSelected: option == selected,
          isCorrect: option == correct,
          onPressed: onSelected == null || option == selected
              ? null
              : () => onSelected(option),
        ),
    ];
    // Names of teams need the whole width.
    return options.length > 2
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: buttons,
          )
        : Row(
            spacing: 8,
            children: [for (final button in buttons) Expanded(child: button)],
          );
  }
}

class _AnswerButton extends StatelessWidget {
  const _AnswerButton(
    this.label, {
    required this.isSelected,
    required this.isCorrect,
    required this.onPressed,
  });

  final String label;
  final bool isSelected;

  /// Known only after the match.
  final bool isCorrect;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = AppSkin.of(context).palette;
    final child = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 8,
      children: [
        if (isCorrect) Icon(Icons.check_circle, color: palette.success),
        Flexible(child: Text(label, textAlign: TextAlign.center)),
      ],
    );
    // The chosen answer keeps its colour when it cannot be changed any more.
    return Semantics(
      selected: isSelected,
      child: isSelected
          ? FilledButton(
              onPressed: onPressed,
              style: FilledButton.styleFrom(
                disabledBackgroundColor: palette.primary,
                disabledForegroundColor: palette.onPrimary,
              ),
              child: child,
            )
          : OutlinedButton(onPressed: onPressed, child: child),
    );
  }
}

extension QuestionLabels on AppLocalizations {
  String questionText(QuestionKind kind) => switch (kind) {
    QuestionKind.firstHalfGoal => question_first_half_goal,
    QuestionKind.bothScore => question_both_score,
    QuestionKind.threeGoals => question_three_goals,
    QuestionKind.moreShotsOn => question_more_shots_on,
    QuestionKind.moreCorners => question_more_corners,
    QuestionKind.tenCorners => question_ten_corners,
  };

  String answerLabel(
    QuestionAnswer answer, {
    required String homeTeam,
    required String awayTeam,
  }) => switch (answer) {
    QuestionAnswer.yes => question_yes,
    QuestionAnswer.no => question_no,
    QuestionAnswer.home => homeTeam,
    QuestionAnswer.draw => question_equal,
    QuestionAnswer.away => awayTeam,
  };
}
