import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/legal_links.dart';
import 'package:tipsterino/src/shared/widgets/load_error_card.dart';
import 'package:tipsterino/src/shared/widgets/section_title.dart';

import '../../domain/membership.dart';
import '../membership_labels.dart';
import '../state/membership_providers.dart';
import 'membership_hero.dart';

/// What the membership gives, what it costs, and the way to pay.
class JoinView extends ConsumerStatefulWidget {
  const JoinView({super.key, required this.canBuyAbroad});

  final bool canBuyAbroad;

  @override
  ConsumerState<JoinView> createState() => _JoinViewState();
}

class _JoinViewState extends ConsumerState<JoinView> {
  BillingMarket _market = BillingMarket.hu;
  BillingInterval _interval = BillingInterval.month;
  bool _hasAgreed = false;
  bool _isLeaving = false;

  Future<void> _pay(BillingInterval interval) async {
    final loc = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final open = ref.read(openPaymentPageProvider);
    setState(() => _isLeaving = true);
    try {
      await open(
        await ref
            .read(membershipRepositoryProvider)!
            .startPayment(
              market: _market,
              interval: interval,
              locale: loc.localeName,
            ),
      );
    } catch (error) {
      debugPrint('Opening the payment page failed: $error');
      messenger
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(loc.membershipError(error))));
      if (error is MembershipRefused) ref.invalidate(membershipProvider);
    }
    if (mounted) setState(() => _isLeaving = false);
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final state = ref.watch(membershipPricesProvider);
    final prices = state.valueOrNull?[_market] ?? const [];
    final price = prices.isEmpty
        ? null
        : prices.firstWhere(
            (price) => price.interval == _interval,
            orElse: () => prices.first,
          );
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        MembershipHero(
          title: loc.membership_headline,
          lines: [loc.membership_intro],
        ),
        const SizedBox(height: 8),
        const _Benefits(),
        SectionTitle(loc.membership_price),
        if (widget.canBuyAbroad)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: SegmentedButton<BillingMarket>(
              segments: [
                for (final market in BillingMarket.values)
                  ButtonSegment(
                    value: market,
                    label: Text(loc.membership_market(market.name)),
                  ),
              ],
              selected: {_market},
              onSelectionChanged: (selected) =>
                  setState(() => _market = selected.single),
            ),
          ),
        if (state.isLoading)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (state.hasError)
          LoadErrorCard(onRetry: () => ref.invalidate(membershipPricesProvider))
        else if (price == null)
          Text(loc.membership_unavailable)
        else ...[
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                for (final one in prices)
                  Expanded(
                    child: _PriceCard(
                      one,
                      isSelected: one == price,
                      onTap: () => setState(() => _interval = one.interval),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(loc.membership_renews(price.interval.name)),
          if (!widget.canBuyAbroad)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(loc.membership_only_hungary),
            ),
          const SizedBox(height: 8),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(loc.membership_consent, style: textTheme.bodyMedium),
            value: _hasAgreed,
            onChanged: (value) => setState(() => _hasAgreed = value!),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: _hasAgreed && !_isLeaving
                ? () => _pay(price.interval)
                : null,
            child: Text(loc.membership_pay, textAlign: TextAlign.center),
          ),
          const SizedBox(height: 8),
          Text(
            loc.membership_stripe,
            style: textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
          const LegalLinks(),
        ],
      ],
    );
  }
}

/// Only what is switched on, next to what is free.
class _Benefits extends ConsumerWidget {
  const _Benefits();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final settings = ref.watch(appSettingsProvider).valueOrNull;
    bool isOn(String key) => settings?[key] == 1;
    String? limit(String key, String Function(int, int) text) =>
        switch ((settings?['member_$key'], settings?[key])) {
          (final member?, final free?) when member > free => text(member, free),
          _ => null,
        };
    return Column(
      children: [
        for (final (icon, text) in [
          if (isOn('machine_enabled') && isOn('machine_games_enabled'))
            (
              Icons.smart_toy_outlined,
              limit('machine_games_per_day', loc.membership_machine),
            ),
          (
            Icons.sports_kabaddi,
            limit('challenges_per_day', loc.membership_challenges),
          ),
          if (isOn('cups_enabled'))
            (Icons.emoji_events_outlined, loc.membership_cups),
          if (isOn('own_shirt_enabled'))
            (Icons.checkroom, loc.membership_shirt),
          if (isOn('monthly_gifts_enabled'))
            (Icons.card_giftcard, loc.membership_gifts),
          if (isOn('tip_helper_enabled'))
            (Icons.assignment_outlined, loc.membership_past),
        ])
          if (text != null)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: Icon(icon),
              title: Text(text, style: Theme.of(context).textTheme.bodyLarge),
            ),
        Text(loc.membership_fair),
      ],
    );
  }
}

class _PriceCard extends StatelessWidget {
  const _PriceCard(this.price, {required this.isSelected, required this.onTap});

  final MembershipPrice price;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final palette = AppSkin.of(context).palette;
    final isYear = price.interval == BillingInterval.year;
    // Rounded up, so that it never looks cheaper than it is.
    final perMonth = price.currency == 'HUF'
        ? (price.amount / 12).ceil()
        : (price.amount * 100 / 12).ceil() / 100;
    return Semantics(
      selected: isSelected,
      button: true,
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        color: isSelected ? palette.tint : null,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              spacing: 4,
              children: [
                Icon(
                  isSelected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                ),
                Text(loc.membership_interval(price.interval.name)),
                FittedBox(
                  child: Text(
                    loc.money(price.amount, price.currency),
                    style: textTheme.titleLarge,
                  ),
                ),
                if (isYear)
                  Text(
                    loc.membership_per_month(
                      loc.money(perMonth, price.currency),
                    ),
                    style: textTheme.bodySmall,
                    textAlign: TextAlign.center,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
