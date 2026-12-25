import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/rewards/domain/daily_bonus_grant_result.dart';

typedef DailyBonusRpcCaller = Future<DailyBonusGrantResult> Function();
typedef DailyBonusRpcRawCaller = Future<Map<String, dynamic>?> Function();

final dailyBonusRpcRawCallerProvider = Provider<DailyBonusRpcRawCaller>((ref) {
  final config = ref.watch(supabaseConfigProvider);
  if (!config.isConfigured || config.client == null) {
    return () async => null;
  }

  final client = config.client!;
  return () async => client
      .rpc<Map<String, dynamic>>('grant_daily_bonus_if_eligible')
      .maybeSingle();
});

final dailyBonusRpcCallerProvider = Provider<DailyBonusRpcCaller>((ref) {
  final raw = ref.watch(dailyBonusRpcRawCallerProvider);
  return () async {
    final response = await raw();
    return DailyBonusGrantResult.fromJson(response);
  };
});

/// Returns when the next daily bonus can be claimed, or null when today's
/// bonus is still available.
typedef DailyBonusStatusLoader = Future<DateTime?> Function();

final dailyBonusStatusLoaderProvider = Provider<DailyBonusStatusLoader>((ref) {
  final client = ref.watch(supabaseConfigProvider).client;
  final userId = ref.watch(currentUserIdProvider);
  if (client == null || userId == null) {
    return () async => null;
  }

  return () async {
    final row = await client
        .from('reward_grants')
        .select('grant_day')
        .eq('code', 'daily_bonus')
        .order('grant_day', ascending: false)
        .limit(1)
        .maybeSingle();
    final grantDay = row?['grant_day'] as String?;
    if (grantDay == null) {
      return null;
    }
    // The bonus day changes at midnight UTC.
    final next = DateTime.parse('${grantDay}T00:00:00Z').add(
      const Duration(days: 1),
    );
    return next.isAfter(DateTime.now()) ? next : null;
  };
});
