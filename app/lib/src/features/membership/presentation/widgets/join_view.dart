import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/gifts/gifts.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/legal_links.dart';
import 'package:tipsterino/src/shared/widgets/load_error_card.dart';
import 'package:tipsterino/src/shared/widgets/scene.dart';
import 'package:tipsterino/src/shared/widgets/scene_card.dart';
import 'package:tipsterino/src/shared/widgets/section_title.dart';

import '../../domain/membership.dart';
import '../membership_labels.dart';
import '../state/membership_providers.dart';
import 'member_benefits.dart';
import 'price_pass.dart';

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
        const _Welcome(),
        const SizedBox(height: 8),
        SectionTitle(loc.membership_gives),
        const MemberBenefits(isMember: false),
        const SizedBox(height: 8),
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
                    child: PricePass(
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

/// Two players with the badge of the club between them.
class _Welcome extends StatelessWidget {
  const _Welcome();

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final colors = AppSkin.of(context).style.friendScene;
    return ScenePanel(
      colors: colors,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(
            height: 164,
            child: FriendScene(
              width: 232,
              middle: Padding(
                padding: EdgeInsets.only(bottom: 20),
                child: ClubBadge(1, height: 92),
              ),
            ),
          ),
          DecoratedBox(
            // The pattern fades out behind the text.
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [colors.ground.withValues(alpha: 0), colors.ground],
                stops: const [0, 0.12],
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Builder(
                // The colours of the text are those of the panel.
                builder: (context) => Column(
                  spacing: 4,
                  children: [
                    Text(
                      loc.membership_headline,
                      style: Theme.of(context).textTheme.headlineSmall,
                      textAlign: TextAlign.center,
                    ),
                    Text(loc.membership_intro, textAlign: TextAlign.center),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
