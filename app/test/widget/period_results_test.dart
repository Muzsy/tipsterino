import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/l10n/app_localizations_en.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/profile_avatar.dart';
import 'package:tipsterino/src/features/leaderboard/data/period_results_repository.dart';
import 'package:tipsterino/src/features/leaderboard/domain/period_result.dart';
import 'package:tipsterino/src/features/leaderboard/presentation/state/period_results_providers.dart';
import 'package:tipsterino/src/features/leaderboard/presentation/widgets/medals_card.dart';
import 'package:tipsterino/src/features/leaderboard/presentation/widgets/period_results_block.dart';
import 'package:tipsterino/src/features/leaderboard/presentation/widgets/place_mark.dart';

/// A row of the answer of `get_period_results`.
Map<String, dynamic> _row({String period = 'week', int? rank = 2}) => {
  'id': 7,
  'period': period,
  'players': 12,
  'rank': rank,
  'net': 90,
  'won': 3,
  'lost': 1,
  'best_tip': {
    'home_team': 'Home',
    'away_team': 'Away',
    'outcome': 'home',
    'odds': 2.5,
  },
  'friends_winner': {'id': 'f', 'nickname': 'zsofi', 'avatar_key': 'fox'},
};

class _FakeRepository implements PeriodResultsRepository {
  List<Map<String, dynamic>> rows = [_row()];

  @override
  Future<List<PeriodResult>> fetchResults() async => [
    for (final row in rows) ?PeriodResult.tryParse(row),
  ];

  @override
  Future<void> hide(int id) async => rows.removeWhere((row) => row['id'] == id);

  @override
  Future<List<Medal>?> fetchMedals(String? userId) async => [
    (isMonth: true, place: 1, count: 2),
  ];

  @override
  Future<Map<String, int>> fetchMonthWinners() async => {'f': 1};
}

void main() {
  final loc = AppLocalizationsEn();
  late _FakeRepository repository;

  setUp(() => repository = _FakeRepository());

  Future<void> open(WidgetTester tester, {int isOn = 1}) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          supabaseConfigProvider.overrideWithValue(
            const SupabaseConfiguration(isConfigured: false),
          ),
          appSettingsProvider.overrideWith(
            (_) async => AppSettings({'period_results_enabled': isOn}),
          ),
          periodResultsRepositoryProvider.overrideWithValue(repository),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ListView(
              children: const [
                PeriodResultsBlock(),
                MedalsCard(),
                ProfileAvatar(
                  profile: FriendProfile(id: 'f', nickname: 'f'),
                ),
                ProfileAvatar(
                  profile: FriendProfile(id: 'g', nickname: 'g'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('the result of the week is shown until it is closed', (
    tester,
  ) async {
    await open(tester);
    expect(find.text(loc.result_place('2', 12)), findsOneWidget);
    expect(find.text(loc.result_friends('zsofi')), findsOneWidget);
    expect(find.textContaining('Home – Away'), findsOneWidget);

    await tester.tap(find.byTooltip(loc.result_close));
    await tester.pumpAndSettle();
    expect(find.text(loc.result_week), findsNothing);
  });

  testWidgets('without a place it says so, and skips what it does not know', (
    tester,
  ) async {
    repository.rows = [
      _row(period: 'season'),
      _row(period: 'month', rank: null),
    ];
    await open(tester);
    expect(find.text(loc.result_month), findsOneWidget);
    expect(find.text(loc.result_no_place), findsOneWidget);
    expect(find.text(loc.result_week), findsNothing);
  });

  testWidgets('winners of the month have medals and a mark', (tester) async {
    await open(tester);
    expect(find.text(loc.medals_month(1)), findsOneWidget);
    // In the list of medals, and on one of the two avatars.
    expect(find.byType(PlaceMark), findsNWidgets(2));
  });

  testWidgets('nothing is shown while switched off', (tester) async {
    await open(tester, isOn: 0);
    expect(find.byType(Card), findsNothing);
    expect(find.byType(PlaceMark), findsNothing);
  });
}
