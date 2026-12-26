import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/rewards/application/daily_bonus_claim_provider.dart';
import 'package:tipsterino/src/features/rewards/domain/daily_bonus_grant_result.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';

class DailyBonusTile extends ConsumerWidget {
  const DailyBonusTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final state = ref.watch(dailyBonusClaimProvider);
    final notifier = ref.read(dailyBonusClaimProvider.notifier);
    final reason = state.lastResult?.reason;
    final isRunning = state.isRunning;
    final isClaimedNow = state.isClaimedNow;
    final hasError = state.lastError != null;
    final isSupabaseConfigured = ref.watch(supabaseConfigProvider).isConfigured;
    final showNotConfigured = !isSupabaseConfigured;
    final showOffline = hasError && isSupabaseConfigured;
    final isRateLimited = reason == DailyBonusReason.rateLimited;

    final amount = ref.watch(appSettingsProvider).valueOrNull?.dailyBonusAmount;
    final nextEligibleAt = state.cachedNextEligibleAt;
    final nextClaimTime = nextEligibleAt == null
        ? ''
        : MaterialLocalizations.of(context).formatTimeOfDay(
            TimeOfDay.fromDateTime(nextEligibleAt.toLocal()),
            alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
          );

    final bodyText = _bodyText(
      loc,
      amount,
      nextClaimTime,
      showNotConfigured,
      showOffline,
      isClaimedNow,
      reason,
    );
    final buttonLabel = isClaimedNow
        ? loc.daily_bonus_cta_claimed
        : ((showOffline || isRateLimited)
              ? loc.daily_bonus_cta_retry
              : loc.daily_bonus_cta_claim);
    final canClaim =
        !isRunning &&
        !isClaimedNow &&
        !showNotConfigured &&
        reason != DailyBonusReason.disabled &&
        reason != DailyBonusReason.notVerified &&
        reason != DailyBonusReason.profileIncomplete &&
        reason != DailyBonusReason.notConfigured;

    final theme = Theme.of(context);
    final palette = AppSkin.of(context).palette;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          spacing: 12,
          children: [
            Icon(Icons.redeem, size: 32, color: palette.link),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    loc.daily_bonus_title,
                    style: theme.textTheme.titleMedium,
                  ),
                  Text(bodyText, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
            if (isRunning)
              const SizedBox.square(
                dimension: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            FilledButton(
              style: canClaim
                  ? FilledButton.styleFrom(
                      backgroundColor: palette.accent,
                      foregroundColor: palette.onAccent,
                    )
                  : null,
              onPressed: canClaim ? () => _claim(context, notifier) : null,
              child: Text(buttonLabel),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _claim(
    BuildContext context,
    DailyBonusClaimNotifier notifier,
  ) async {
    final result = await notifier.claim();
    if (result == null || !result.granted || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          AppLocalizations.of(
            context,
          )!.daily_bonus_snackbar_granted(result.amount),
        ),
      ),
    );
  }

  String _bodyText(
    AppLocalizations loc,
    int? amount,
    String nextClaimTime,
    bool showNotConfigured,
    bool showOffline,
    bool isClaimedNow,
    DailyBonusReason? reason,
  ) {
    if (isClaimedNow) {
      return loc.daily_bonus_body_claimed(nextClaimTime);
    }

    switch (reason) {
      case DailyBonusReason.notConfigured:
        return loc.daily_bonus_body_not_configured;
      case DailyBonusReason.disabled:
        return loc.daily_bonus_body_disabled;
      case DailyBonusReason.notVerified:
        return loc.daily_bonus_body_not_verified;
      case DailyBonusReason.profileIncomplete:
        return loc.daily_bonus_body_profile_incomplete;
      case DailyBonusReason.rateLimited:
        return loc.daily_bonus_body_rate_limited;
      default:
        break;
    }

    if (showNotConfigured) {
      return loc.daily_bonus_body_not_configured;
    }

    if (showOffline) {
      return loc.daily_bonus_body_offline;
    }

    if (amount != null && amount > 0) {
      return loc.daily_bonus_body_available_amount(amount);
    }

    return loc.daily_bonus_body_available;
  }
}
