import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/settings/display_settings.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/shared/theme/app_look.dart';

import '../../data/account_display_repository.dart';

/// Null when Supabase is not configured or nobody is signed in.
final accountDisplayRepositoryProvider = Provider<AccountDisplayRepository?>((
  ref,
) {
  final client = ref.watch(supabaseConfigProvider).client;
  final userId = ref.watch(currentUserIdProvider);
  if (client == null || userId == null) return null;
  return SupabaseAccountDisplayRepository(client, userId);
});

/// Keeps the look and the language of this device the same as on the account.
/// Kept alive by the app. Light or dark mode is not part of it.
final accountDisplayProvider = Provider<AccountDisplaySync>((ref) {
  final sync = AccountDisplaySync(
    ref,
    ref.watch(currentUserIdProvider),
    ref.watch(accountDisplayRepositoryProvider),
  );
  ref.listen(displaySettingsProvider, sync._onChanged);
  // Another device may have changed it while this one was in the background.
  final lifecycle = AppLifecycleListener(onShow: sync.load);
  ref.onDispose(() {
    lifecycle.dispose();
    sync._isDisposed = true;
  });
  unawaited(sync.load());
  return sync;
});

enum _Choice { look, locale }

class AccountDisplaySync {
  AccountDisplaySync(this._ref, this._userId, this._repository);

  final Ref _ref;
  final String? _userId;
  final AccountDisplayRepository? _repository;

  /// The user whose look and language this device shows. Kept after signing out,
  /// so that the next user does not inherit them.
  static const _ownerKey = 'display_account';

  /// Choices of that user which have not reached the server.
  static const _unsavedKey = 'display_unsaved';

  /// On the account: every device follows its own language.
  static const _systemLocale = 'system';

  final _unsaved = <_Choice>{};

  /// Chosen here since the running load began: its answer may be older.
  var _newer = <_Choice>{};

  bool _isLoading = false;
  bool _isSaving = false;
  bool _isApplying = false;
  bool _isDisposed = false;

  /// Takes over what is on the account. A failure changes nothing: the device
  /// keeps what it shows, and the next start tries again.
  Future<void> load() async {
    final repository = _repository;
    if (repository == null || _isLoading) return;
    _isLoading = true;
    _newer = {..._unsaved};
    try {
      final prefs = await SharedPreferences.getInstance();
      final owner = prefs.getString(_ownerKey);
      if (owner == _userId) {
        final names = prefs.getStringList(_unsavedKey) ?? const [];
        final choices = [
          for (final choice in _Choice.values)
            if (names.contains(choice.name)) choice,
        ];
        _unsaved.addAll(choices);
        _newer.addAll(choices);
      }
      final account = await repository.fetch();
      if (_isDisposed) return;

      final device = _ref.read(displaySettingsProvider);
      final isOfAnother = owner != null && owner != _userId;
      var look = isOfAnother ? AppLook.initial : device.look;
      var locale = isOfAnother ? null : device.locale;
      // Chosen before the account could keep it, or before signing up.
      if (owner == null) {
        if (account.look == null && look != AppLook.initial) {
          _unsaved.add(_Choice.look);
        }
        if (account.locale == null && locale != null) {
          _unsaved.add(_Choice.locale);
        }
      }
      // A value that only a newer app knows is skipped.
      look = AppLook.values.asNameMap()[account.look] ?? look;
      if (account.locale == _systemLocale) {
        locale = null;
      } else {
        for (final supported in AppLocalizations.supportedLocales) {
          if (supported.languageCode == account.locale) locale = supported;
        }
      }
      if (_newer.contains(_Choice.look)) look = device.look;
      if (_newer.contains(_Choice.locale)) locale = device.locale;

      _isApplying = true;
      final applied = _ref
          .read(displaySettingsProvider.notifier)
          .setLookAndLocale(look, locale);
      _isApplying = false;
      await applied;
      await prefs.setString(_ownerKey, _userId!);
      await _storeUnsaved();
      await _save();
    } catch (error) {
      debugPrint('Loading the look of the account failed: $error');
    } finally {
      _isLoading = false;
    }
  }

  Future<void> _onChanged(DisplaySettings? before, DisplaySettings now) async {
    if (_isApplying) return;
    final changed = {
      if (before?.look != now.look) _Choice.look,
      if (before?.locale != now.locale) _Choice.locale,
    };
    if (changed.isEmpty) return;
    if (_repository != null) {
      _unsaved.addAll(changed);
      _newer.addAll(changed);
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_repository == null) {
        // A guest chose it: whoever signs up next takes it along.
        await prefs.remove(_ownerKey);
        await prefs.remove(_unsavedKey);
        return;
      }
      if (!prefs.containsKey(_ownerKey)) {
        await prefs.setString(_ownerKey, _userId!);
      }
      await _storeUnsaved();
      await _save();
    } catch (error) {
      debugPrint('Keeping the look for the account failed: $error');
    }
  }

  Future<void> _save() async {
    if (_isSaving) return;
    _isSaving = true;
    try {
      while (_unsaved.isNotEmpty && !_isDisposed) {
        final sent = {..._unsaved};
        final DisplaySettings(:look, :locale) = _ref.read(
          displaySettingsProvider,
        );
        await _repository!.save(
          look: sent.contains(_Choice.look) ? look.name : null,
          locale: sent.contains(_Choice.locale)
              ? locale?.languageCode ?? _systemLocale
              : null,
        );
        if (_isDisposed) return;
        // Chosen again meanwhile: goes in the next round.
        final now = _ref.read(displaySettingsProvider);
        if (now.look == look && sent.contains(_Choice.look)) {
          _unsaved.remove(_Choice.look);
        }
        if (now.locale == locale && sent.contains(_Choice.locale)) {
          _unsaved.remove(_Choice.locale);
        }
        await _storeUnsaved();
      }
    } finally {
      _isSaving = false;
    }
  }

  Future<void> _storeUnsaved() async {
    if (_isDisposed) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_unsavedKey, [
      for (final choice in _unsaved) choice.name,
    ]);
  }
}
