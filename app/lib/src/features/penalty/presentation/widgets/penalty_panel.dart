import 'package:flutter/material.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';

import '../../domain/penalty_duel.dart';
import '../penalty_labels.dart';
import 'penalty_scene.dart';

/// Below the goal: the hint for the keeper, or what the shooter said.
class PenaltyPanel extends StatelessWidget {
  const PenaltyPanel({
    super.key,
    required this.duel,
    required this.turn,
    required this.isMine,
    required this.hint,
    required this.onHint,
    required this.onSkip,
    required this.onDecline,
  });

  final PenaltyDuel duel;
  final PenaltyTurn? turn;

  /// Whether the user shoots in what is on the screen.
  final bool isMine;

  /// What the user told the keeper.
  final PenaltyDirection? hint;

  /// Null while nothing can be told.
  final ValueChanged<PenaltyDirection?>? onHint;

  /// Only while it is watched again.
  final VoidCallback? onSkip;

  /// Only before the first kick of one that a friend sent.
  final VoidCallback? onDecline;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final name = loc.penaltyName(duel);
    final isSent = duel.mode == PenaltyMode.sent;
    final said = turn?.isMine == false ? turn?.hint : null;
    final (title, text) = onSkip != null
        ? (
            isMine ? loc.penalty_you_shoot : loc.penalty_they_shoot(name),
            loc.penalty_replay_text,
          )
        : isMine
        ? isSent
              ? (loc.penalty_shoot_title, loc.penalty_sent_text)
              : (loc.penalty_hint_title, loc.penalty_hint_text)
        : (
            loc.penalty_dive_title,
            switch ((said, duel.opponent)) {
              (final said?, null) => loc.penalty_hinted_machine(said.name),
              (final said?, _) => loc.penalty_hinted(said.name, name),
              (null, null) => loc.penalty_not_hinted_machine,
              (null, _) => loc.penalty_not_hinted(name),
            },
          );
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: PenaltyScene.maxWidth,
          // The page does not jump between shooting and diving.
          minHeight: 176,
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              Text(title, style: textTheme.titleLarge),
              Text(text),
              if (onSkip != null)
                OutlinedButton(onPressed: onSkip, child: Text(loc.penalty_skip))
              else if (isMine && !isSent)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 8,
                  children: [
                    for (final direction in PenaltyDirection.values)
                      Expanded(
                        child: _Hint(
                          text: loc.penalty_hint_say(direction.name),
                          isChosen: hint == direction,
                          onTap: switch (onHint) {
                            null => null,
                            final onHint => () => onHint(
                              hint == direction && duel.mode != PenaltyMode.live
                                  ? null
                                  : direction,
                            ),
                          },
                        ),
                      ),
                  ],
                ),
              if (onDecline != null)
                TextButton(
                  onPressed: onDecline,
                  child: Text(loc.penalty_decline),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint({
    required this.text,
    required this.isChosen,
    required this.onTap,
  });

  final String text;
  final bool isChosen;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppSkin.of(context).palette;
    return Semantics(
      selected: isChosen,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          backgroundColor: isChosen ? palette.primary : null,
          foregroundColor: isChosen ? palette.onPrimary : null,
          disabledBackgroundColor: isChosen ? palette.primary : null,
          disabledForegroundColor: isChosen ? palette.onPrimary : null,
        ),
        onPressed: onTap,
        child: FittedBox(fit: BoxFit.scaleDown, child: Text(text)),
      ),
    );
  }
}

/// The time left to choose in a live duel.
class PenaltyTimer extends StatefulWidget {
  const PenaltyTimer({
    super.key,
    required this.end,
    this.full = const Duration(seconds: 10),
  });

  /// Null while there is nothing to choose.
  final DateTime? end;

  /// How long a whole bar lasts.
  final Duration full;

  @override
  State<PenaltyTimer> createState() => _PenaltyTimerState();
}

class _PenaltyTimerState extends State<PenaltyTimer>
    with SingleTickerProviderStateMixin {
  // It tells the time, so it runs with animations switched off too.
  late final _left = AnimationController(
    vsync: this,
    duration: widget.full,
    animationBehavior: AnimationBehavior.preserve,
  );

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void didUpdateWidget(PenaltyTimer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.end != widget.end) _start();
  }

  void _start() {
    final end = widget.end;
    if (end == null) {
      _left.value = 0;
      return;
    }
    final left = end.difference(DateTime.now());
    _left.value = (left.inMilliseconds / widget.full.inMilliseconds).clamp(
      0,
      1,
    );
    if (left > Duration.zero) _left.animateTo(0, duration: left);
  }

  @override
  void dispose() {
    _left.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppSkin.of(context).palette;
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _left,
        builder: (context, _) => LinearProgressIndicator(
          value: _left.value,
          minHeight: 7,
          color: palette.accent,
          backgroundColor: palette.raised,
        ),
      ),
    );
  }
}
