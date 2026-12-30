import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/friends_button.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/notifications/notifications.dart';
import 'package:tipsterino/src/shared/widgets/menu_page.dart';

import '../state/tickets_providers.dart';
import '../widgets/message_view.dart';
import '../widgets/ticket_card.dart';

/// The user's open and settled tickets.
class BetsScreen extends ConsumerWidget {
  const BetsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final isSignedIn =
        ref.watch(authNotifierProvider).status == AuthStatus.authenticated;

    if (!isSignedIn) {
      return Scaffold(
        appBar: AppBar(title: Text(loc.betsTab)),
        body: MessageView(
          scene: MessageScene.ticket,
          text: loc.tickets_guest_notice,
          actionLabel: loc.logInButton,
          onAction: () =>
              context.goNamed('login', queryParameters: {'from': '/bets'}),
        ),
      );
    }

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(loc.betsTab),
          actions: const [FriendsButton(), NotificationsBell()],
          bottom: TabBar(
            tabs: [
              Tab(text: loc.tickets_tab_open),
              Tab(text: loc.tickets_tab_settled),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            // At its outer side, the page of the menu beside this one comes.
            MenuSwipeArea(
              canStart: _isToRight,
              child: _TicketList(settled: false),
            ),
            MenuSwipeArea(
              canStart: _isToLeft,
              child: _TicketList(settled: true),
            ),
          ],
        ),
      ),
    );
  }
}

bool _isToRight(double dx) => dx > 0;
bool _isToLeft(double dx) => dx < 0;

class _TicketList extends ConsumerWidget {
  const _TicketList({required this.settled});

  final bool settled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(ticketListProvider(settled));
    final notifier = ref.read(ticketListProvider(settled).notifier);
    final now = ref.watchNow();

    return RefreshOnReturn(
      onReturn: notifier.refresh,
      child: RefreshIndicator(
        onRefresh: notifier.refresh,
        child: ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          itemCount: state.items.length + 1,
          itemBuilder: (context, index) => index < state.items.length
              ? TicketCard(
                  key: ValueKey(state.items[index].id),
                  ticket: state.items[index],
                  now: now,
                )
              : _Footer(settled: settled, state: state, notifier: notifier),
        ),
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({
    required this.settled,
    required this.state,
    required this.notifier,
  });

  final bool settled;
  final TicketListState state;
  final TicketListNotifier notifier;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    if (state.hasError) {
      return MessageView.error(
        text: loc.tickets_load_error,
        onRetry: notifier.loadMore,
      );
    }
    if (state.isLoading || state.items.isNotEmpty && state.hasMore) {
      // The footer is only built near the end of the list, so building it means
      // that the next page is needed. A running load ignores the call.
      if (!state.isLoading) {
        Future.microtask(() {
          if (notifier.mounted) notifier.loadMore();
        });
      }
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (state.items.isNotEmpty) return const SizedBox.shrink();
    return settled
        ? MessageView(
            scene: MessageScene.ticket,
            text: loc.tickets_empty_settled,
          )
        : MessageView(
            scene: MessageScene.ticket,
            text: loc.tickets_empty_open,
            hint: loc.tickets_empty_hint,
            actionLabel: loc.bet_slip_to_matches,
            onAction: () => context.go('/matches'),
          );
  }
}
