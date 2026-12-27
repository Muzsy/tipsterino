import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/look_picture.dart';
import 'package:tipsterino/src/shared/widgets/section_title.dart';

import '../../domain/match_details.dart';

/// The parts of the match page that have something to show.
List<Widget> matchSections(AppLocalizations loc, MatchDetails match) {
  final MatchDetails(
    :places,
    :absences,
    :events,
    :lineups,
    :statistics,
    :venue,
    :referee,
  ) = match;
  return [
    if (events.isNotEmpty) _Section(loc.match_events, [_Events(events)]),
    if (statistics != null)
      _Section(loc.match_statistics, [_Statistics(statistics)]),
    if (places.home != null || places.away != null)
      Builder(
        builder: (context) => _Section(
          loc.match_places,
          [
            for (final (team, place) in [
              (match.homeTeam, places.home),
              (match.awayTeam, places.away),
            ])
              if (place != null) _Place(team, place),
          ],
          actionLabel: loc.league_table,
          onAction: () => context.pushNamed(
            'league',
            pathParameters: {'leagueId': '${match.leagueId}'},
          ),
        ),
      ),
    if (absences.home.isNotEmpty || absences.away.isNotEmpty)
      _Section(loc.match_absences, [
        _SideBySide(
          home: _Absences(match.homeTeam, absences.home),
          away: _Absences(match.awayTeam, absences.away),
        ),
      ]),
    if (lineups != null)
      _Section(loc.match_lineups, [
        _SideBySide(
          home: _Lineup(match.homeTeam, lineups.home),
          away: _Lineup(match.awayTeam, lineups.away),
        ),
      ])
    else if (match.phase == MatchPhase.scheduled)
      _Note(loc.match_lineups_later),
    if (venue.isNotEmpty) _Note(loc.match_venue(venue)),
    if (referee != null) _Note(loc.match_referee(referee)),
  ];
}

class _Section extends StatelessWidget {
  const _Section(this.title, this.children, {this.actionLabel, this.onAction});

  final String title;
  final List<Widget> children;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionTitle(title, actionLabel: actionLabel, onAction: onAction),
          ...children,
        ],
      ),
    ),
  );
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
    child: Text(text, style: Theme.of(context).textTheme.bodySmall),
  );
}

class _SideBySide extends StatelessWidget {
  const _SideBySide({required this.home, required this.away});

  final Widget home;
  final Widget away;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 16,
    children: [
      Expanded(child: home),
      Expanded(child: away),
    ],
  );
}

/// Home events on the left, away events on the right, the minute between them.
class _Events extends StatelessWidget {
  const _Events(this.events);

  final List<MatchEvent> events;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      children: [
        for (final event in events)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                Expanded(
                  child: event.isHome ? _Event(event) : const SizedBox(),
                ),
                SizedBox(
                  width: 56,
                  child: Text(
                    event.extraMinute == null
                        ? "${event.minute}'"
                        : "${event.minute}+${event.extraMinute}'",
                    textAlign: TextAlign.center,
                    style: textTheme.titleSmall,
                  ),
                ),
                Expanded(
                  child: event.isHome ? const SizedBox() : _Event(event),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Event extends StatelessWidget {
  const _Event(this.event);

  final MatchEvent event;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final palette = AppSkin.of(context).palette;
    final MatchEvent(:type, :isHome, :player, :otherPlayer) = event;
    final align = isHome ? TextAlign.end : TextAlign.start;

    final label = switch (type) {
      MatchEventType.goal => loc.match_event_goal,
      MatchEventType.ownGoal => loc.match_event_own_goal,
      MatchEventType.penalty => loc.match_event_penalty,
      MatchEventType.missedPenalty => loc.match_event_missed_penalty,
      MatchEventType.yellowCard => loc.match_event_yellow,
      MatchEventType.redCard => loc.match_event_red,
      MatchEventType.substitution => loc.match_event_substitution,
    };
    final icon = switch (type) {
      MatchEventType.goal || MatchEventType.penalty => Icon(
        Icons.sports_soccer,
        size: 18,
        color: palette.ink,
      ),
      MatchEventType.ownGoal || MatchEventType.missedPenalty => Icon(
        Icons.sports_soccer,
        size: 18,
        color: palette.error,
      ),
      // The colours of the real cards, the same in every look.
      MatchEventType.yellowCard => const _CardIcon(Color(0xFFF2C200)),
      MatchEventType.redCard => const _CardIcon(Color(0xFFD32F2F)),
      MatchEventType.substitution => Icon(
        Icons.swap_vert,
        size: 18,
        color: palette.muted,
      ),
    };
    final detail = switch (type) {
      MatchEventType.goal when otherPlayer != null => loc.match_event_assist(
        otherPlayer,
      ),
      // The source is not consistent about which of the two goes off.
      MatchEventType.substitution when otherPlayer != null => otherPlayer,
      MatchEventType.goal ||
      MatchEventType.yellowCard ||
      MatchEventType.redCard ||
      MatchEventType.substitution => null,
      _ => label,
    };

    final parts = [
      Semantics(label: label, child: icon),
      Flexible(
        child: Column(
          crossAxisAlignment: isHome
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            Text(
              player ?? label,
              textAlign: align,
              style: textTheme.bodyMedium,
            ),
            if (detail != null)
              Text(detail, textAlign: align, style: textTheme.bodySmall),
          ],
        ),
      ),
    ];
    return Row(
      mainAxisAlignment: isHome
          ? MainAxisAlignment.end
          : MainAxisAlignment.start,
      spacing: 8,
      children: isHome ? parts.reversed.toList() : parts,
    );
  }
}

class _CardIcon extends StatelessWidget {
  const _CardIcon(this.color);

  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 12,
    height: 16,
    margin: const EdgeInsets.symmetric(horizontal: 3),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(2),
    ),
  );
}

class _Statistics extends StatelessWidget {
  const _Statistics(this.statistics);

  final BothTeams<Map<String, num>> statistics;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final palette = AppSkin.of(context).palette;
    final format = NumberFormat.decimalPattern(loc.localeName);

    Widget bar(num value, num total, {required bool isHome}) => Expanded(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(3),
        child: RotatedBox(
          quarterTurns: isHome ? 2 : 0,
          child: LinearProgressIndicator(
            value: total == 0 ? 0 : value / total,
            minHeight: 6,
            color: isHome ? palette.primary : palette.accent,
            backgroundColor: palette.raised,
          ),
        ),
      ),
    );

    return Column(
      children: [
        for (final (name, label) in [
          ('possession', loc.match_stat_possession),
          ('expected_goals', loc.match_stat_expected_goals),
          ('shots', loc.match_stat_shots),
          ('shots_on', loc.match_stat_shots_on),
          ('corners', loc.match_stat_corners),
          ('fouls', loc.match_stat_fouls),
          ('offsides', loc.match_stat_offsides),
          ('saves', loc.match_stat_saves),
        ])
          if ((statistics.home[name], statistics.away[name]) case (
            final num home,
            final num away,
          ))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                spacing: 4,
                children: [
                  Row(
                    children: [
                      for (final (value, align) in [
                        (home, TextAlign.start),
                        (null, TextAlign.center),
                        (away, TextAlign.end),
                      ])
                        Expanded(
                          flex: value == null ? 3 : 1,
                          child: Text(
                            value == null
                                ? label
                                : name == 'possession'
                                ? '${format.format(value)}%'
                                : format.format(value),
                            textAlign: align,
                            style: value == null
                                ? textTheme.bodySmall
                                : textTheme.titleSmall,
                          ),
                        ),
                    ],
                  ),
                  ExcludeSemantics(
                    child: Row(
                      spacing: 4,
                      children: [
                        bar(home, home + away, isHome: true),
                        bar(away, home + away, isHome: false),
                      ],
                    ),
                  ),
                ],
              ),
            ),
      ],
    );
  }
}

class _Place extends StatelessWidget {
  const _Place(this.team, this.place);

  final String team;
  final TeamPlace place;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final palette = AppSkin.of(context).palette;
    final results = place.form.split('');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        spacing: 12,
        children: [
          TeamPicture(team, height: 28),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(team, style: textTheme.titleSmall),
                Text(
                  loc.match_place(place.rank, place.points),
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Row(
            spacing: 6,
            children: [
              for (final result in results.skip(
                results.length > 5 ? results.length - 5 : 0,
              ))
                if (switch (result) {
                      'W' => (loc.league_won, palette.success),
                      'D' => (loc.league_drawn, palette.muted),
                      'L' => (loc.league_lost, palette.error),
                      _ => null,
                    }
                    case (final letter, final color))
                  Text(
                    letter,
                    style: textTheme.titleSmall?.copyWith(color: color),
                  ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Absences extends StatelessWidget {
  const _Absences(this.team, this.absences);

  final String team;
  final List<Absence> absences;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        Text(team, style: textTheme.titleSmall),
        if (absences.isEmpty)
          Text(loc.match_absences_none, style: textTheme.bodySmall),
        for (final absence in absences)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(absence.player, style: textTheme.bodyMedium),
              Text(
                absence.isSuspended
                    ? loc.match_absence_suspended
                    : absence.isDoubtful
                    ? loc.match_absence_doubtful
                    : loc.match_absence_out,
                style: textTheme.bodySmall,
              ),
            ],
          ),
      ],
    );
  }
}

class _Lineup extends StatelessWidget {
  const _Lineup(this.team, this.lineup);

  final String team;
  final Lineup lineup;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final Lineup(:formation, :coach) = lineup;

    Widget player(LineupPlayer player) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        SizedBox(
          width: 22,
          child: Text(
            player.number?.toString() ?? '',
            textAlign: TextAlign.end,
            style: textTheme.bodySmall,
          ),
        ),
        Expanded(child: Text(player.name, style: textTheme.bodyMedium)),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        Text(team, style: textTheme.titleSmall),
        if (formation != null) Text(formation, style: textTheme.bodySmall),
        ...lineup.starters.map(player),
        if (lineup.substitutes.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(loc.match_substitutes, style: textTheme.titleSmall),
          ...lineup.substitutes.map(player),
        ],
        if (coach != null)
          Text(loc.match_coach(coach), style: textTheme.bodySmall),
      ],
    );
  }
}
