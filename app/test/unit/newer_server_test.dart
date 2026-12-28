import 'package:flutter_test/flutter_test.dart';

import 'package:tipsterino/src/features/bets/domain/ticket.dart';
import 'package:tipsterino/src/features/events/domain/events_filter.dart';
import 'package:tipsterino/src/features/tasks/domain/task_board.dart';

import '../support/test_event.dart';

/// The server is released first, so a page that was left open may get values
/// that this version of the app does not know. They must not break the rest.
void main() {
  Map<String, dynamic> task(String period) => {
    'id': period,
    'period': period,
    'title_hu': 'Feladat',
    'title_en': 'Task',
    'progress': 0,
    'target': 1,
    'xp': 10,
    'completed': false,
    'ends_at': '2026-12-28T23:00:00+00:00',
  };

  test('a task of an unknown period is left out', () {
    expect(GameTask.tryParse(task('season')), isNull);
    expect(GameTask.tryParse(task('day'))?.id, 'day');
  });

  test('a tip of an unknown kind keeps its ticket', () {
    final tip = TicketTip.fromMap(const {
      'fixture_id': 1,
      'league_name': 'NB I',
      'home_team': 'A',
      'away_team': 'B',
      'kickoff_at': '2026-12-28T18:00:00+00:00',
      'outcome': 'over_2_5',
      'odds': 1.8,
      'status': 'open',
      'home_goals': null,
      'away_goals': null,
    });
    expect(tip.outcome, isNull);
    expect(tip.homeTeam, 'A');
  });

  test('events without a text are not shown', () {
    for (final (type, code, isKnown) in const [
      ('season_closed', 'gold', false),
      ('tippcoin_credit', 'level_reward', false),
      ('badge_earned', 'newest_badge', false),
      ('badge_earned', 'first_hit', true),
      ('tippcoin_credit', 'daily_bonus', true),
      ('challenge', 'rematch', true),
    ]) {
      expect(
        EventsFilter.all.matches(testEvent('e', type: type, code: code)),
        isKnown,
        reason: '$type:$code',
      );
    }
  });
}
