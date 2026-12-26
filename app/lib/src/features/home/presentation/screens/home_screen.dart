import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/time/clock_provider.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/bets/bets.dart';
import 'package:tipsterino/src/features/bets/domain/ticket.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/ticket_card.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/profile_avatar.dart';
import 'package:tipsterino/src/features/matches/presentation/state/matches_providers.dart';
import 'package:tipsterino/src/features/matches/presentation/widgets/match_card.dart';
import 'package:tipsterino/src/features/profile/presentation/state/profile_providers.dart';
import 'package:tipsterino/src/features/rewards/rewards.dart';
import 'package:tipsterino/src/features/wallet/wallet.dart';
import 'package:tipsterino/src/shared/widgets/legal_links.dart';
import 'package:tipsterino/src/shared/widgets/load_error_card.dart';

import '../state/home_providers.dart';

/// What happened to the user's tickets, and what can be bet on today.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final status = ref.watch(authNotifierProvider).status;
    final isGuest =
        status == AuthStatus.offline || status == AuthStatus.unauthenticated;

    return Scaffold(
      appBar: isGuest
          ? AppBar(title: Text(loc.homeTab))
          : AppBar(title: const _Header(), actions: const [_Bell()]),
      bottomNavigationBar: const BetSlipBar(),
      body: RefreshIndicator(
        onRefresh: () async {
          ref
            ..invalidate(profileProvider(null))
            ..invalidate(walletBalanceProvider)
            ..invalidate(unreadEventCountProvider)
            ..invalidate(homeOpenTicketsProvider)
            ..invalidate(homeLastSettledProvider);
          // A failed block shows its own error.
          await ref
              .refresh(upcomingMatchesProvider.future)
              .then((_) {}, onError: (_) {});
        },
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 8),
          children: [
            if (isGuest)
              const _GuestIntro()
            else ...[
              const _Inset(BalanceCard()),
              if (!ref.watch(
                dailyBonusClaimProvider.select((state) => state.isClaimedNow),
              ))
                const _Inset(DailyBonusTile()),
              const _OpenTickets(),
              const _LastResult(),
            ],
            const _TodayMatches(),
            if (isGuest) const LegalLinks(),
          ],
        ),
      ),
    );
  }
}

class _Inset extends StatelessWidget {
  const _Inset(this.child);

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: child);
}

class _Header extends ConsumerWidget {
  const _Header();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider(null)).valueOrNull?.profile;
    if (profile == null) return Text(AppLocalizations.of(context)!.homeTab);
    return InkWell(
      onTap: () => context.go('/profile'),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 12,
        children: [
          ProfileAvatar(profile: profile, radius: 18),
          Flexible(
            child: Text(profile.nickname, overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }
}

class _Bell extends ConsumerWidget {
  const _Bell();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final count = ref.watch(unreadEventCountProvider).valueOrNull ?? 0;
    return IconButton(
      icon: Badge.count(
        count: count,
        isLabelVisible: count > 0,
        child: const Icon(Icons.notifications_outlined),
      ),
      tooltip: count > 0 ? loc.home_unread_events(count) : loc.eventsInboxTitle,
      onPressed: () async {
        await context.pushNamed('events');
        if (context.mounted) ref.invalidate(unreadEventCountProvider);
      },
    );
  }
}

class _GuestIntro extends StatelessWidget {
  const _GuestIntro();

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Text(
            loc.home_guest_intro,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          ElevatedButton(
            onPressed: () => context.go('/auth/login'),
            child: Text(loc.homeGuestLoginCta),
          ),
          OutlinedButton(
            onPressed: () => context.go('/auth/register'),
            child: Text(loc.homeGuestRegisterCta),
          ),
        ],
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
    child: Text(text, style: Theme.of(context).textTheme.titleMedium),
  );
}

/// Shows tickets under a title, nothing while there are none.
class _TicketBlock extends ConsumerWidget {
  const _TicketBlock({
    required this.title,
    required this.tickets,
    required this.onRetry,
  });

  final String title;
  final AsyncValue<List<Ticket>> tickets;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasError = tickets.hasError && !tickets.isLoading;
    final items = tickets.valueOrNull ?? const [];
    if (!hasError && items.isEmpty) return const SizedBox.shrink();
    final now = ref.watch(clockProvider).valueOrNull ?? DateTime.now();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Title(title),
        if (hasError)
          _Inset(LoadErrorCard(onRetry: onRetry))
        else
          for (final ticket in items) TicketCard(ticket: ticket, now: now),
      ],
    );
  }
}

class _OpenTickets extends ConsumerWidget {
  const _OpenTickets();

  @override
  Widget build(BuildContext context, WidgetRef ref) => _TicketBlock(
    title: AppLocalizations.of(context)!.home_open_tickets,
    tickets: ref.watch(homeOpenTicketsProvider),
    onRetry: () => ref.invalidate(homeOpenTicketsProvider),
  );
}

class _LastResult extends ConsumerWidget {
  const _LastResult();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(clockProvider).valueOrNull ?? DateTime.now();
    return _TicketBlock(
      title: AppLocalizations.of(context)!.home_last_result,
      tickets: ref
          .watch(homeLastSettledProvider)
          .whenData(
            (ticket) => [
              if (ticket != null && isRecentResult(ticket, now)) ticket,
            ],
          ),
      onRetry: () => ref.invalidate(homeLastSettledProvider),
    );
  }
}

class _TodayMatches extends ConsumerWidget {
  const _TodayMatches();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final matches = ref.watch(upcomingMatchesProvider);
    final now = ref.watch(clockProvider).valueOrNull ?? DateTime.now();
    final today = nextMatchesToday(matches.valueOrNull ?? const [], now);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Title(loc.home_today_matches),
        if (matches.hasError && !matches.isLoading)
          _Inset(
            LoadErrorCard(
              onRetry: () => ref.invalidate(upcomingMatchesProvider),
            ),
          )
        else if (!matches.hasValue)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (today.isEmpty)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(loc.home_no_matches_today),
          )
        else
          for (final match in today)
            MatchCard(key: ValueKey(match.id), match: match, now: now),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () => context.go('/matches'),
            child: Text(loc.home_all_matches),
          ),
        ),
      ],
    );
  }
}
