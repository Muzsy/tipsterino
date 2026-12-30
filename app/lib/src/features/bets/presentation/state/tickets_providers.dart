import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/core/clients/keep_between_pages.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/features/auth/auth.dart';

import '../../data/tickets_repository.dart';
import '../../domain/ticket.dart';

/// Null when Supabase is not configured or nobody is signed in. Rebuilt for
/// every user, so nothing of the previous user stays in memory.
final ticketsRepositoryProvider = Provider<TicketsRepository?>((ref) {
  final client = ref.watch(supabaseConfigProvider).client;
  final userId = ref.watch(currentUserIdProvider);
  if (client == null || userId == null) return null;
  return SupabaseTicketsRepository(client);
});

/// Null when the user has no such ticket.
final ticketProvider = FutureProvider.autoDispose.family<Ticket?, String>((
  ref,
  id,
) {
  final repository = ref.watch(ticketsRepositoryProvider);
  if (repository == null) throw StateError('Nobody is signed in');
  return repository.fetch(id);
});

class TicketListState {
  const TicketListState({
    this.items = const [],
    this.isLoading = false,
    this.hasMore = true,
    this.hasError = false,
  });

  final List<Ticket> items;
  final bool isLoading;
  final bool hasMore;
  final bool hasError;
}

class TicketListNotifier extends StateNotifier<TicketListState> {
  TicketListNotifier(this._repository, {required this.settled})
    : super(const TicketListState()) {
    refresh();
  }

  static const pageSize = 20;

  final TicketsRepository? _repository;
  final bool settled;

  /// Loads the first page and replaces the list.
  Future<void> refresh() => _load(replace: true);

  /// Loads the next page. Also used to retry after an error.
  Future<void> loadMore() async {
    if (state.hasMore) await _load(replace: false);
  }

  Future<void> _load({required bool replace}) async {
    final repository = _repository;
    if (repository == null || state.isLoading) return;

    final previous = state;
    state = TicketListState(
      items: previous.items,
      hasMore: previous.hasMore,
      isLoading: true,
    );
    try {
      final page = await repository.fetchPage(
        settled: settled,
        limit: pageSize,
        after: replace ? null : previous.items.lastOrNull,
      );
      if (!mounted) return;
      state = TicketListState(
        items: replace ? page : [...previous.items, ...page],
        hasMore: page.length == pageSize,
      );
    } catch (_) {
      if (!mounted) return;
      state = TicketListState(
        items: previous.items,
        hasMore: previous.hasMore,
        hasError: true,
      );
    }
  }
}

/// The user's tickets: settled ones for true, open ones for false.
final ticketListProvider = StateNotifierProvider.autoDispose
    .family<TicketListNotifier, TicketListState, bool>((ref, settled) {
      final notifier = TicketListNotifier(
        ref.watch(ticketsRepositoryProvider),
        settled: settled,
      );
      ref.keepBetweenPages(onReturn: notifier.refresh);
      return notifier;
    });
