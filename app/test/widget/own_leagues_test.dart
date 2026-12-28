import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/matches/data/own_leagues_repository.dart';
import 'package:tipsterino/src/features/matches/presentation/state/own_leagues_provider.dart';

/// The account on the server, shared by the devices of a test.
class _Account implements OwnLeaguesRepository {
  _Account([this.leagues]);

  Set<int>? leagues;
  bool isOffline = false;

  /// Awaited before a fetch answers with what it had read.
  Future<void>? fetchDelay;

  @override
  Future<Set<int>?> fetch() async {
    if (isOffline) throw StateError('offline');
    final answer = leagues;
    await fetchDelay;
    return answer;
  }

  @override
  Future<void> save(Set<int> leagueIds) async {
    if (isOffline) throw StateError('offline');
    leagues = leagueIds;
  }
}

void main() {
  /// Starts the app on the device whose storage is set, null for a guest.
  Future<ProviderContainer> start(
    WidgetTester tester,
    String? userId,
    _Account? account,
  ) async {
    final device = ProviderContainer(
      overrides: [
        currentUserIdProvider.overrideWithValue(userId),
        ownLeaguesRepositoryProvider.overrideWithValue(account),
      ],
    );
    addTearDown(device.dispose);
    device.listen(ownLeaguesProvider, (_, _) {});
    await tester.pump();
    return device;
  }

  void newDevice([Map<String, Object> stored = const {}]) =>
      SharedPreferences.setMockInitialValues(stored);

  Set<int>? shown(ProviderContainer device) =>
      device.read(ownLeaguesProvider).requireValue;

  Future<void> choose(
    WidgetTester tester,
    ProviderContainer device,
    Set<int> leagues,
  ) async {
    await device.read(ownLeaguesProvider.notifier).choose(leagues);
    await tester.pump();
  }

  setUp(newDevice);

  testWidgets('a choice shows on another device of the user', (tester) async {
    final account = _Account();
    final phone = await start(tester, 'anna', account);
    expect(shown(phone), isNull);
    await choose(tester, phone, {1, 2});
    expect(account.leagues, {1, 2});

    newDevice();
    expect(shown(await start(tester, 'anna', account)), {1, 2});
  });

  testWidgets('a change made elsewhere arrives when the app is shown again', (
    tester,
  ) async {
    final account = _Account({1});
    final phone = await start(tester, 'anna', account);
    account.leagues = {3};
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();
    expect(shown(phone), {3});
  });

  testWidgets('what could not be saved goes up at the next start', (
    tester,
  ) async {
    final account = _Account({1});
    final phone = await start(tester, 'anna', account);
    account.isOffline = true;
    await choose(tester, phone, {2});
    expect(shown(phone), {2});
    // Still without connection: the device knows it.
    expect(shown(await start(tester, 'anna', account)), {2});

    account.isOffline = false;
    final later = await start(tester, 'anna', account);
    expect(shown(later), {2});
    expect(account.leagues, {2});
  });

  testWidgets('taking off every star is a choice too', (tester) async {
    final account = _Account({1});
    await choose(tester, await start(tester, 'anna', account), {});
    expect(account.leagues, isEmpty);
    expect(shown(await start(tester, 'anna', account)), isEmpty);
  });

  testWidgets('the choice of a guest goes to an account that has none', (
    tester,
  ) async {
    // As a version that kept them only on the device stored them.
    newDevice({
      'own_leagues': ['5'],
    });
    expect(shown(await start(tester, null, null)), {5});

    final chosen = _Account({1});
    expect(shown(await start(tester, 'bela', chosen)), {1});
    expect(chosen.leagues, {1});

    newDevice({
      'own_leagues': ['5'],
    });
    final empty = _Account();
    expect(shown(await start(tester, 'anna', empty)), {5});
    await tester.pump();
    expect(empty.leagues, {5});
  });

  testWidgets('the next user of the device does not inherit them', (
    tester,
  ) async {
    await choose(tester, await start(tester, 'anna', _Account()), {1});

    final account = _Account();
    expect(shown(await start(tester, 'bela', account)), isNull);
    await tester.pump();
    expect(account.leagues, isNull);
  });

  testWidgets('a slow answer does not undo a newer choice', (tester) async {
    final account = _Account({1});
    await start(tester, 'anna', account);
    final answer = Completer<void>();
    account.fetchDelay = answer.future;
    final phone = await start(tester, 'anna', account);
    await choose(tester, phone, {2});
    answer.complete();
    await tester.pump();
    expect(shown(phone), {2});
    expect(account.leagues, {2});
  });
}
