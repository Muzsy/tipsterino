import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/core/clients/keep_between_pages.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/auth/auth.dart';

import '../../data/shop_repository.dart';
import '../../domain/shop.dart';
import '../../domain/ticket_rescue.dart';

/// Null when Supabase is not configured or nobody is signed in.
final shopRepositoryProvider = Provider<ShopRepository?>((ref) {
  final client = ref.watch(supabaseConfigProvider).client;
  final userId = ref.watch(currentUserIdProvider);
  if (client == null || userId == null) return null;
  return SupabaseShopRepository(client);
});

final shopEnabledProvider = Provider.autoDispose<bool>(
  (ref) => ref.watch(
    appSettingsProvider.select(
      (settings) => settings.valueOrNull?['shop_enabled'] == 1,
    ),
  ),
);

/// Null while the shop is switched off.
final shopProvider = FutureProvider.autoDispose<Shop?>((ref) async {
  ref.keepBetweenPages();
  final repository = ref.watch(shopRepositoryProvider);
  if (repository == null || !ref.watch(shopEnabledProvider)) return null;
  return repository.fetch();
});

/// The points a finished game brought, 0 while the shop is switched off.
final shopRewardProvider = FutureProvider.autoDispose
    .family<int, ({RewardedGame game, String id})>((ref, key) async {
      final repository = ref.watch(shopRepositoryProvider);
      if (repository == null || !ref.watch(shopEnabledProvider)) return 0;
      return repository.fetchReward(key.game, key.id);
    });

final ticketRescueEnabledProvider = Provider.autoDispose<bool>(
  (ref) =>
      ref.watch(shopEnabledProvider) &&
      ref.watch(
        appSettingsProvider.select(
          (settings) => settings.valueOrNull?['ticket_rescue_enabled'] == 1,
        ),
      ),
);

/// Null for a ticket that cannot be rescued, and while switched off.
final ticketRescueProvider = FutureProvider.autoDispose
    .family<TicketRescue?, String>((ref, ticketId) async {
      final repository = ref.watch(shopRepositoryProvider);
      if (repository == null || !ref.watch(ticketRescueEnabledProvider)) {
        return null;
      }
      return repository.fetchRescue(ticketId);
    });
