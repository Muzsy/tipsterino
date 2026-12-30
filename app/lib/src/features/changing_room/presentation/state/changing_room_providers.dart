import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/first_players/first_players.dart';
import 'package:tipsterino/src/features/gifts/gifts.dart';
import 'package:tipsterino/src/features/hats/hats.dart';
import 'package:tipsterino/src/features/leaderboard/presentation/state/leaderboard_providers.dart';
import 'package:tipsterino/src/features/profile/presentation/state/level_looks_providers.dart';
import 'package:tipsterino/src/features/profile/presentation/state/profile_providers.dart';
import 'package:tipsterino/src/features/shirts/shirts.dart';
import 'package:tipsterino/src/features/shop/shop.dart';

import '../../domain/outfit.dart';

/// The things of the user. Without a profile it is an error; whatever else cannot
/// be loaded is only left out.
final wardrobeProvider = Provider.autoDispose<AsyncValue<Wardrobe>>((ref) {
  final profile = ref.watch(profileProvider(null));
  final rewards = ref.watch(levelRewardsProvider);
  final shirts = ref.watch(myShirtProvider);
  final hats = ref.watch(myHatsProvider);
  final gifts = ref.watch(myGiftsProvider);
  final user = profile.valueOrNull;
  if (user == null) {
    return profile.isLoading
        ? const AsyncLoading()
        : AsyncError(
            profile.error ?? StateError('no profile'),
            profile.stackTrace ?? StackTrace.empty,
          );
  }
  for (final state in [rewards, shirts, hats, gifts]) {
    if (state.isLoading && !state.hasValue && !state.hasError) {
      return const AsyncLoading();
    }
  }
  return AsyncData(
    Wardrobe(
      profile: user.profile,
      rewards: rewards.valueOrNull,
      shirts: shirts.valueOrNull,
      hats: hats.valueOrNull,
      gifts: [
        for (final gift in gifts.valueOrNull?.gifts ?? const <MonthlyGift>[])
          if (gift.isOwned && gift.gift.kind == GiftKind.avatar) gift.gift,
      ],
    ),
  );
});

/// [draft] is worn on the screen until the server has it too. [previous] is what
/// [OutfitNotifier.shuffle] replaced.
typedef OutfitState = ({Outfit? draft, Outfit? previous});

/// Saves every change at once, without a button. Kept, so a change is saved also
/// when the user leaves the page.
final outfitProvider = NotifierProvider<OutfitNotifier, OutfitState>(
  OutfitNotifier.new,
);

final shuffleRandomProvider = Provider<Random>((_) => Random());

class OutfitNotifier extends Notifier<OutfitState> {
  bool _isSaving = false;

  @override
  OutfitState build() {
    ref.watch(currentUserIdProvider);
    _isSaving = false;
    return (draft: null, previous: null);
  }

  /// [onError] is called when it could not be saved; the user has the old things
  /// on then.
  void wear(Wardrobe wardrobe, Outfit outfit, {required VoidCallback onError}) {
    state = (draft: outfit, previous: null);
    _save(wardrobe, onError);
  }

  void shuffle(Wardrobe wardrobe, {required VoidCallback onError}) {
    final current = state.draft ?? wardrobe.worn;
    state = (
      draft: wardrobe.shuffle(current, ref.read(shuffleRandomProvider)),
      previous: current,
    );
    _save(wardrobe, onError);
  }

  void undo(Wardrobe wardrobe, {required VoidCallback onError}) {
    if (state.previous case final previous?) {
      wear(wardrobe, previous, onError: onError);
    }
  }

  /// One call after the other. What the user changes meanwhile goes in the next
  /// round, and only the latest.
  Future<void> _save(Wardrobe wardrobe, VoidCallback onError) async {
    if (_isSaving) return;
    _isSaving = true;
    final userId = ref.read(currentUserIdProvider);
    bool isSameUser() => ref.read(currentUserIdProvider) == userId;
    final profiles = ref.read(profileRepositoryProvider);
    final shirts = ref.read(shirtsRepositoryProvider);
    final hats = ref.read(hatsRepositoryProvider);
    final looks = ref.read(levelLooksRepositoryProvider);
    var saved = wardrobe.worn;
    try {
      for (
        var draft = state.draft;
        draft != null && draft != saved;
        draft = state.draft
      ) {
        if (draft.avatarKey case final key? when key != saved.avatarKey) {
          await profiles!.setAvatar(key);
        }
        if (draft.shirt != saved.shirt) await shirts!.wear(draft.shirt);
        if (draft.hat != saved.hat) await hats!.wear(draft.hat);
        if (draft.look case final look? when !draft.hasSameLook(saved)) {
          await looks!.save(look);
        }
        if (!isSameUser()) return;
        saved = draft;
        if (state.draft == saved) await _refresh();
        if (!isSameUser()) return;
      }
    } catch (error) {
      debugPrint('Saving the outfit failed: $error');
      if (!isSameUser()) return;
      onError();
      // A part of it may be saved.
      await _refresh();
      if (!isSameUser()) return;
    }
    _isSaving = false;
    state = (draft: null, previous: state.previous);
  }

  /// Loads again whatever shows a piece of the outfit. Waits for those that the
  /// changing room shows, so nothing old appears for a moment.
  Future<void> _refresh() async {
    ref
      ..invalidate(profileProvider)
      ..invalidate(shirtLoaderProvider)
      ..invalidate(myShirtProvider)
      ..invalidate(hatLoaderProvider)
      ..invalidate(myHatsProvider)
      ..invalidate(lookLoaderProvider)
      ..invalidate(levelRewardsProvider)
      ..invalidate(myGiftsProvider)
      ..invalidate(shopProvider)
      ..invalidate(myFirstPlayerProvider)
      ..invalidate(leaderboardProvider);
    try {
      await Future.wait([
        ref.read(profileProvider(null).future),
        ref.read(myShirtProvider.future),
        ref.read(myHatsProvider.future),
        ref.read(levelRewardsProvider.future),
      ]);
    } catch (error) {
      debugPrint('Loading the outfit failed: $error');
    }
  }
}
