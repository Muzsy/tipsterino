import 'package:flutter/material.dart' show DateUtils;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tipsterino/src/features/matches/domain/matches_filter.dart';
import 'package:tipsterino/src/features/matches/presentation/state/matches_providers.dart';

Future<MatchesFilter> _loadInNewSession() {
  final container = ProviderContainer();
  addTearDown(container.dispose);
  return container.read(matchesFilterProvider.future);
}

Future<void> _save(MatchesFilter filter) async {
  final container = ProviderContainer();
  addTearDown(container.dispose);
  await container.read(matchesFilterProvider.future);
  await container.read(matchesFilterProvider.notifier).set(filter);
}

void main() {
  final today = DateUtils.dateOnly(DateTime.now());

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('the filter survives a restart and can be cleared', () async {
    final filter = MatchesFilter(day: today, leagueId: 39);
    await _save(filter);
    expect(await _loadInNewSession(), filter);

    await _save(const MatchesFilter());
    expect((await _loadInNewSession()).isActive, isFalse);
  });

  test('a past day is dropped, the league stays', () async {
    await _save(
      MatchesFilter(day: DateUtils.addDaysToDate(today, -1), leagueId: 39),
    );
    expect(await _loadInNewSession(), const MatchesFilter(leagueId: 39));
  });
}
