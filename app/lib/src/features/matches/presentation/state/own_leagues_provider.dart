import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/features/auth/auth.dart';

import '../../data/own_leagues_repository.dart';
import '../../data/own_leagues_store.dart';

final ownLeaguesStoreProvider = Provider<OwnLeaguesStore>(
  (_) => const OwnLeaguesStore(),
);

/// Null when Supabase is not configured or nobody is signed in.
final ownLeaguesRepositoryProvider = Provider<OwnLeaguesRepository?>((ref) {
  final client = ref.watch(supabaseConfigProvider).client;
  final userId = ref.watch(currentUserIdProvider);
  if (client == null || userId == null) return null;
  return SupabaseOwnLeaguesRepository(client, userId);
});

/// What the user chose, null until then. Belongs to the account; the copy on the
/// device is for guests, and for a start without waiting or connection.
class OwnLeaguesNotifier extends AsyncNotifier<Set<int>?> {
  var _device = const StoredOwnLeagues();
  String? _userId;
  OwnLeaguesRepository? _repository;

  /// Replaced when another user comes: what an older one still awaits is void.
  var _session = Object();

  /// Counts the choices, to notice one made while the account was asked.
  var _choices = 0;
  Object? _uploading;

  @override
  Future<Set<int>?> build() async {
    final session = _session = Object();
    _userId = ref.watch(currentUserIdProvider);
    _repository = ref.watch(ownLeaguesRepositoryProvider);
    // Another device may have changed it while this one was in the background.
    final lifecycle = AppLifecycleListener(onShow: _refresh);
    ref.onDispose(lifecycle.dispose);

    final choices = _choices;
    try {
      final stored = await ref.watch(ownLeaguesStoreProvider).load();
      if (session == _session && choices == _choices) _device = stored;
    } catch (error) {
      debugPrint('Loading the own leagues failed: $error');
    }
    if (session != _session || _repository == null) return _device.ids;
    if (_device.owner == _userId) {
      unawaited(_refresh());
      return _device.ids;
    }
    try {
      await _takeFromAccount();
    } catch (error) {
      debugPrint('Loading the own leagues of the account failed: $error');
      if (_device.owner != null && _device.owner != _userId) return null;
    }
    return _device.ids;
  }

  Future<void> choose(Set<int> leagueIds) async {
    _choices++;
    final isSignedIn = _repository != null;
    _device = StoredOwnLeagues(
      ids: leagueIds,
      // What a guest chose is taken along by whoever signs in next.
      owner: isSignedIn ? _userId : null,
      isUnsaved: isSignedIn,
    );
    state = AsyncData(leagueIds);
    await _store();
    await _upload();
  }

  Future<void> _refresh() async {
    final session = _session;
    try {
      await future;
      if (session != _session || _repository == null) return;
      await _takeFromAccount();
      if (session == _session) state = AsyncData(_device.ids);
    } catch (error) {
      debugPrint('Refreshing the own leagues failed: $error');
    }
  }

  Future<void> _takeFromAccount() async {
    final (session, choices) = (_session, _choices);
    final account = await _repository!.fetch();
    if (session != _session) return;
    final StoredOwnLeagues(:ids, :owner, :isUnsaved) = _device;
    final isMine = owner == _userId;
    if (choices == _choices && !(isMine && isUnsaved)) {
      if (account != null) {
        _device = StoredOwnLeagues(ids: account, owner: _userId);
      } else if (owner == null && ids != null) {
        _device = StoredOwnLeagues(ids: ids, owner: _userId, isUnsaved: true);
      } else if (!isMine) {
        _device = StoredOwnLeagues(owner: _userId);
      }
      await _store();
    }
    unawaited(_upload());
  }

  /// A failure is made up for at the next start or return to the app.
  Future<void> _upload() async {
    final session = _session;
    if (_uploading == session) return;
    _uploading = session;
    try {
      while (session == _session && _device.isUnsaved) {
        final sent = _device;
        await _repository!.save(sent.ids!);
        if (session != _session) return;
        // Chosen again meanwhile: goes in the next round.
        if (!identical(sent, _device)) continue;
        _device = StoredOwnLeagues(ids: sent.ids, owner: sent.owner);
        await _store();
      }
    } catch (error) {
      debugPrint('Saving the own leagues to the account failed: $error');
    } finally {
      if (_uploading == session) _uploading = null;
    }
  }

  Future<void> _store() async {
    try {
      await ref.read(ownLeaguesStoreProvider).save(_device);
    } catch (error) {
      debugPrint('Saving the own leagues failed: $error');
    }
  }
}

final ownLeaguesProvider = AsyncNotifierProvider<OwnLeaguesNotifier, Set<int>?>(
  OwnLeaguesNotifier.new,
);
