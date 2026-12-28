import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/core/time/clock_provider.dart';
import 'package:tipsterino/src/features/bets/bets.dart';
import 'package:tipsterino/src/features/matches/data/matches_filter_store.dart';
import 'package:tipsterino/src/features/matches/data/matches_repository.dart';
import 'package:tipsterino/src/features/matches/data/own_leagues_store.dart';
import 'package:tipsterino/src/features/matches/domain/league.dart';
import 'package:tipsterino/src/features/matches/domain/match.dart';
import 'package:tipsterino/src/features/matches/domain/matches_filter.dart';
import 'package:tipsterino/src/features/matches/presentation/screens/matches_screen.dart';
import 'package:tipsterino/src/features/matches/presentation/state/leagues_providers.dart';
import 'package:tipsterino/src/features/matches/presentation/state/matches_providers.dart';

import '../support/fake_leagues_repository.dart';

final _now = DateTime(2030, 1, 10, 12);

Match _match(
  int id,
  String home, {
  int leagueId = 39,
  Duration kickoffIn = const Duration(hours: 5),
  Duration? oddsExpireIn = const Duration(hours: 4),
}) {
  final kickoff = _now.add(kickoffIn);
  return Match(
    id: id,
    leagueId: leagueId,
    leagueName: 'League $leagueId',
    leagueSortOrder: leagueId,
    kickoffAt: kickoff,
    bettingClosesAt: kickoff.subtract(const Duration(minutes: 2)),
    homeTeam: home,
    awayTeam: 'Away',
    odds: oddsExpireIn == null
        ? null
        : MatchOdds(
            home: 1.5,
            draw: 3.4,
            away: 5,
            updatedAt: _now.subtract(const Duration(hours: 2)),
            expiresAt: _now.add(oddsExpireIn),
          ),
  );
}

class _FakeRepository implements MatchesRepository {
  _FakeRepository(this.matches);

  List<Match> matches;
  bool fails = false;

  @override
  Future<List<Match>> fetchUpcoming() async {
    if (fails) throw Exception('offline');
    return matches;
  }
}

class _MemoryFilterStore implements MatchesFilterStore {
  MatchesFilter filter = const MatchesFilter();

  @override
  Future<MatchesFilter> load() async => filter;

  @override
  Future<void> save(MatchesFilter filter) async => this.filter = filter;
}

void main() {
  late AppLocalizations loc;
  late _FakeRepository repository;
  late FakeLeaguesRepository leagues;
  late _MemoryFilterStore filterStore;
  late StateProvider<DateTime> clock;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    loc = await AppLocalizations.delegate.load(const Locale('hu'));
    repository = _FakeRepository([]);
    leagues = FakeLeaguesRepository();
    filterStore = _MemoryFilterStore();
    clock = StateProvider((_) => _now);
  });

  Future<ProviderContainer> pumpScreen(
    WidgetTester tester, {
    double width = 800,
  }) async {
    tester.view.physicalSize = Size(width * 3, 3000);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          matchesRepositoryProvider.overrideWithValue(repository),
          leaguesRepositoryProvider.overrideWithValue(leagues),
          matchesFilterStoreProvider.overrideWithValue(filterStore),
          appSettingsProvider.overrideWith(
            (_) async => const AppSettings({'ticket_max_tips': 2}),
          ),
          clockProvider.overrideWith((ref) => Stream.value(ref.watch(clock))),
        ],
        child: const MaterialApp(
          locale: Locale('hu'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MatchesScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(
      tester.element(find.byType(MatchesScreen)),
    );
  }

  bool isEnabled(WidgetTester tester, String price) => tester
      .widget<ButtonStyleButton>(
        find.ancestor(
          of: find.text(price),
          matching: find.bySubtype<ButtonStyleButton>(),
        ),
      )
      .enabled;

  testWidgets('groups by day and league, then sorts by kickoff', (
    tester,
  ) async {
    repository.matches = [
      _match(1, 'Tomorrow', kickoffIn: const Duration(days: 1)),
      _match(2, 'Second league', leagueId: 40),
      _match(3, 'Late', kickoffIn: const Duration(hours: 7)),
      _match(4, 'Early'),
    ];
    await pumpScreen(tester);

    final order = ['Early', 'Late', 'Second league', 'Tomorrow'];
    final tops = [
      for (final home in order) tester.getTopLeft(find.text(home)).dy,
    ];
    expect(tops, [...tops]..sort());
    expect(find.text('január 10., csütörtök'), findsOneWidget);
    expect(find.text('január 11., péntek'), findsOneWidget);
  });

  testWidgets('one pick per match: replace, then remove', (tester) async {
    repository.matches = [_match(1, 'Home')];
    final container = await pumpScreen(tester);

    await tester.tap(find.text('1,50'));
    await tester.pumpAndSettle();
    expect(find.text(loc.bet_slip_summary(1, '1,50')), findsOneWidget);

    await tester.tap(find.text('3,40'));
    await tester.pumpAndSettle();
    expect(
      container.read(betSlipProvider).picks.values.single.outcome,
      BetOutcome.draw,
    );

    await tester.tap(find.text('3,40'));
    await tester.pumpAndSettle();
    expect(container.read(betSlipProvider).picks, isEmpty);
    expect(find.text(loc.bet_slip_open), findsNothing);
  });

  testWidgets('a wide window has the slip beside the matches', (tester) async {
    repository.matches = [_match(1, 'First'), _match(2, 'Second')];
    await pumpScreen(tester, width: 1100);
    expect(find.text(loc.bet_slip_empty), findsOneWidget);

    await tester.tap(find.text('1,50').first);
    await tester.pumpAndSettle();
    expect(find.byType(BetSlipForm), findsOneWidget);
    expect(find.byType(BetSlipBar), findsNothing);
    expect(
      tester.getTopLeft(find.text('First')).dy,
      tester.getTopLeft(find.text('Second')).dy,
    );
  });

  testWidgets('the bar multiplies the odds of all picks', (tester) async {
    repository.matches = [_match(1, 'First'), _match(2, 'Second')];
    await pumpScreen(tester);

    await tester.tap(find.text('1,50').first);
    await tester.tap(find.text('3,40').last);
    await tester.pumpAndSettle();
    expect(find.text(loc.bet_slip_summary(2, '5,10')), findsOneWidget);
  });

  testWidgets('a pick over the limit is refused with the reason', (
    tester,
  ) async {
    repository.matches = [_match(1, 'A'), _match(2, 'B'), _match(3, 'C')];
    final container = await pumpScreen(tester);

    for (var i = 0; i < 3; i++) {
      await tester.tap(find.text('1,50').at(i));
      await tester.pumpAndSettle();
    }
    expect(container.read(betSlipProvider).picks.keys, [1, 2]);
    expect(find.text(loc.bet_slip_full(2)), findsOneWidget);

    // Replacing a pick does not make the slip longer.
    await tester.tap(find.text('3,40').first);
    await tester.pumpAndSettle();
    expect(container.read(betSlipProvider).picks[1]!.outcome, BetOutcome.draw);
  });

  testWidgets('missing and stale odds cannot be picked', (tester) async {
    repository.matches = [_match(1, 'None', oddsExpireIn: null)];
    await pumpScreen(tester);
    expect(find.text(loc.matches_no_odds), findsOneWidget);

    repository.matches = [_match(2, 'Stale', oddsExpireIn: Duration.zero)];
    await tester.tap(find.byTooltip(loc.matches_refresh));
    await tester.pumpAndSettle();
    expect(find.text(loc.matches_odds_stale), findsOneWidget);
    expect(isEnabled(tester, '1,50'), isFalse);
  });

  testWidgets('a match closes while the list is open', (tester) async {
    repository.matches = [
      _match(1, 'Home', kickoffIn: const Duration(minutes: 3)),
    ];
    final container = await pumpScreen(tester);
    expect(isEnabled(tester, '1,50'), isTrue);

    container.read(clock.notifier).state = _now.add(const Duration(minutes: 1));
    await tester.pumpAndSettle();
    expect(find.text(loc.matches_betting_closed), findsOneWidget);
    expect(isEnabled(tester, '1,50'), isFalse);
  });

  testWidgets('a filter without matches can be cleared', (tester) async {
    repository.matches = [_match(1, 'Home')];
    filterStore.filter = const MatchesFilter(leagueId: 77);
    await pumpScreen(tester);
    expect(find.text(loc.matches_empty_filtered), findsOneWidget);

    await tester.tap(
      find.widgetWithText(FilledButton, loc.matches_filter_clear),
    );
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsOneWidget);
    expect(filterStore.filter.isActive, isFalse);
  });

  group('own leagues', () {
    setUp(() {
      leagues.leagues = const [
        League(
          id: 39,
          name: 'Premier League',
          countryCode: 'GB-ENG',
          sortOrder: 30,
          isFeatured: true,
        ),
        League(
          id: 40,
          name: 'Championship',
          countryCode: 'GB-ENG',
          sortOrder: 1,
        ),
        League(id: 71, name: 'Série A', countryCode: 'BR', sortOrder: 90),
      ];
      repository.matches = [
        _match(1, 'One'),
        _match(2, 'Two', leagueId: 40, kickoffIn: const Duration(days: 1)),
      ];
    });

    Future<void> openPicker(WidgetTester tester) async {
      await tester.tap(
        find.widgetWithText(FilledButton, loc.matches_own_leagues),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('are open, the others open with a tap', (tester) async {
      await pumpScreen(tester);
      expect(find.text('One'), findsOneWidget);
      expect(find.text('Two'), findsNothing);
      expect(find.text(loc.matches_other_leagues), findsOneWidget);

      await tester.tap(find.textContaining('League 40'));
      await tester.pumpAndSettle();
      expect(find.text('Two'), findsOneWidget);

      await tester.tap(find.textContaining('League 39'));
      await tester.pumpAndSettle();
      expect(find.text('One'), findsNothing);
    });

    testWidgets('a star is remembered on the device', (tester) async {
      await pumpScreen(tester);
      await openPicker(tester);
      await tester.tap(find.byTooltip(loc.leagues_add('Championship')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(loc.common_done));
      await tester.pumpAndSettle();

      expect(find.text('Two'), findsOneWidget);
      expect(find.text(loc.matches_other_leagues), findsNothing);
      expect((await const OwnLeaguesStore().load()).ids, {39, 40});
    });

    testWidgets('one league can be shown alone, on any day', (tester) async {
      filterStore.filter = MatchesFilter(day: DateUtils.dateOnly(_now));
      await pumpScreen(tester);
      await openPicker(tester);
      await tester.tap(find.text('Championship'));
      await tester.pumpAndSettle();
      expect(find.text('One'), findsNothing);
      expect(find.text('Two'), findsOneWidget);
      expect(filterStore.filter, const MatchesFilter(leagueId: 40));

      await tester.tap(
        find.descendant(
          of: find.widgetWithText(InputChip, 'Championship'),
          matching: find.byTooltip(loc.matches_filter_clear),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('One'), findsOneWidget);
      expect(filterStore.filter.isActive, isFalse);
    });

    testWidgets('extra matches of a short day are open, without a star', (
      tester,
    ) async {
      leagues.leagues = [
        ...leagues.leagues,
        const League(
          id: 103,
          name: 'Eliteserien',
          countryCode: 'NO',
          sortOrder: 210,
          isReserve: true,
        ),
      ];
      repository.matches = [
        ...repository.matches,
        _match(3, 'Three', leagueId: 103),
      ];
      await pumpScreen(tester);
      expect(find.text(loc.matches_extra), findsOneWidget);
      expect(find.text('Three'), findsOneWidget);

      await openPicker(tester);
      expect(find.byTooltip(loc.leagues_add('Championship')), findsOneWidget);
      expect(find.byTooltip(loc.leagues_add('Eliteserien')), findsNothing);
      await tester.tap(find.text('Eliteserien'));
      await tester.pumpAndSettle();
      expect(find.text('One'), findsNothing);
      expect(find.text('Three'), findsOneWidget);
    });

    testWidgets('the search knows countries and needs no accents', (
      tester,
    ) async {
      await pumpScreen(tester);
      await openPicker(tester);
      expect(find.textContaining(loc.leagues_no_matches), findsOneWidget);

      for (final query in ['brazilia', 'serie']) {
        await tester.enterText(find.byType(TextField), query);
        await tester.pumpAndSettle();
        expect(find.text('Série A'), findsOneWidget);
        expect(find.text('Championship'), findsNothing);
      }
      await tester.enterText(find.byType(TextField), 'xyz');
      await tester.pumpAndSettle();
      expect(find.text(loc.leagues_search_empty), findsOneWidget);
    });

    testWidgets('without the leagues every match is open', (tester) async {
      leagues.fails = true;
      await pumpScreen(tester);
      expect(find.text('One'), findsOneWidget);
      expect(find.text('Two'), findsOneWidget);
    });
  });

  testWidgets('a failed load can be repeated', (tester) async {
    repository
      ..matches = [_match(1, 'Home')]
      ..fails = true;
    await pumpScreen(tester);
    expect(find.text(loc.matches_load_error), findsOneWidget);

    repository.fails = false;
    await tester.tap(find.text(loc.matches_retry));
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('a failed pull-to-refresh shows the error', (tester) async {
    repository.matches = [_match(1, 'Home')];
    await pumpScreen(tester);

    repository.fails = true;
    await tester.fling(find.text('Home'), const Offset(0, 500), 1000);
    await tester.pumpAndSettle();
    expect(find.text(loc.matches_load_error), findsOneWidget);
  });

  testWidgets('no matches at all', (tester) async {
    await pumpScreen(tester);
    expect(find.text(loc.matches_empty), findsOneWidget);
  });
}
