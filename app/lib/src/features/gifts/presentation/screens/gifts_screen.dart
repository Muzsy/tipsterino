import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/message_view.dart';
import 'package:tipsterino/src/features/membership/membership.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/section_title.dart';

import '../../domain/gift.dart';
import '../gift_labels.dart';
import '../state/gifts_providers.dart';
import '../widgets/club_badge.dart';
import '../widgets/gift_picture.dart';
import '../widgets/gift_sheet.dart';

/// The gifts of the user, and the ones that come this year.
class GiftsScreen extends ConsumerWidget {
  const GiftsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final state = ref.watch(myGiftsProvider);
    final mine = state.valueOrNull;
    if (mine == null) {
      return Scaffold(
        appBar: AppBar(title: Text(loc.gifts_title)),
        body: state.hasError && !state.isLoading
            ? MessageView(
                text: loc.gifts_load_error,
                actionLabel: loc.common_retry,
                onAction: () => ref.invalidate(myGiftsProvider),
              )
            : const Center(child: CircularProgressIndicator()),
      );
    }
    final years = {for (final gift in mine.gifts) gift.month.year};
    return Scaffold(
      appBar: AppBar(title: Text(loc.gifts_title)),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(myGiftsProvider.future),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (mine.isMember) _Membership(mine),
            Text(loc.gifts_intro),
            const MembershipButton(),
            for (final year in years) ...[
              const SizedBox(height: 16),
              SectionTitle('$year'),
              GridView.extent(
                // Two columns on a phone: the names are long words.
                maxCrossAxisExtent: 200,
                childAspectRatio: 0.95,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  for (final gift in mine.gifts)
                    if (gift.month.year == year) _GiftTile(gift),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _GiftTile extends StatelessWidget {
  const _GiftTile(this.gift);

  final MonthlyGift gift;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final palette = AppSkin.of(context).palette;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      color: gift.isUsed ? palette.tint : null,
      child: InkWell(
        onTap: () => showGift(context, gift),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            spacing: 4,
            children: [
              Expanded(
                child: Center(
                  child: FittedBox(
                    // What the user does not have is paler.
                    child: Opacity(
                      opacity: gift.isOwned ? 1 : 0.45,
                      child: GiftPicture(
                        gift.gift,
                        width: gift.gift.kind == GiftKind.avatar ? 72 : 96,
                      ),
                    ),
                  ),
                ),
              ),
              Text(
                loc.giftName(gift.gift),
                style: textTheme.labelLarge,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                gift.isUsed ? loc.gifts_used : loc.giftMonth(gift.month),
                style: textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The badge with its months, and whether others see it.
class _Membership extends ConsumerStatefulWidget {
  const _Membership(this.mine);

  final MyGifts mine;

  @override
  ConsumerState<_Membership> createState() => _MembershipState();
}

class _MembershipState extends ConsumerState<_Membership> {
  bool _isSaving = false;

  Future<void> _show(bool isShown) async {
    final loc = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _isSaving = true);
    try {
      await ref.read(giftsRepositoryProvider)!.hideBadge(isHidden: !isShown);
    } catch (error) {
      debugPrint('Hiding the badge failed: $error');
      messenger.showSnackBar(SnackBar(content: Text(loc.settings_save_error)));
    }
    if (!mounted) return;
    ref
      ..invalidate(myGiftsProvider)
      ..invalidate(clubMonthsProvider(ref.read(currentUserIdProvider) ?? ''));
    setState(() => _isSaving = false);
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final MyGifts(:clubMonths, :isBadgeHidden) = widget.mine;
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          ListTile(
            leading: ClubBadge(clubMonths, height: 48),
            title: Text(loc.gifts_club_grade(ClubGrade.of(clubMonths).name)),
            subtitle: Text(loc.gifts_club_months(clubMonths)),
          ),
          SwitchListTile(
            title: Text(loc.gifts_club_show),
            value: !isBadgeHidden,
            onChanged: _isSaving ? null : _show,
          ),
        ],
      ),
    );
  }
}
