import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/auth/presentation/state/auth_provider.dart';
import 'package:tipsterino/src/shared/widgets/load_error_card.dart';

import '../../data/friends_repository.dart';
import '../../domain/friend_operation_exception.dart';
import '../../domain/friend_search_result.dart';
import '../../providers/friends_providers.dart';
import '../friend_error_text.dart';
import 'friend_search_result_item.dart';

/// Finds any player by username, and sends or answers friend requests from the
/// results.
class FriendSearch extends ConsumerStatefulWidget {
  const FriendSearch({super.key});

  @override
  ConsumerState<FriendSearch> createState() => _FriendSearchState();
}

class _FriendSearchState extends ConsumerState<FriendSearch> {
  final _controller = TextEditingController();
  Timer? _debounce;
  String _search = '';

  /// Users with a request on its way.
  final _busy = <String>{};

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      // The server gives nothing for a single character.
      final search = value.trim();
      setState(() => _search = search.length < 2 ? '' : search);
    });
  }

  void _clear() {
    _debounce?.cancel();
    _controller.clear();
    setState(() => _search = '');
  }

  Future<void> _run(
    String otherId,
    String successText,
    Future<void> Function(FriendsRepository repository, String userId) action,
  ) async {
    final loc = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) return;

    setState(() => _busy.add(otherId));
    String message;
    try {
      await action(ref.read(friendsRepositoryProvider), userId);
      message = successText;
    } catch (error) {
      debugPrint('Friend request failed: $error');
      message = loc.friendError(error);
    }
    if (!mounted) return;
    ref.invalidate(friendSearchResultsProvider);
    ref.invalidate(acceptedFriendsProvider);
    ref.invalidate(incomingFriendRequestsProvider);
    setState(() => _busy.remove(otherId));
    messenger
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _item(AppLocalizations loc, FriendSearchResult result) {
    final id = result.profile.id;
    return FriendSearchResultItem(
      key: ValueKey(id),
      result: result,
      isProcessing: _busy.contains(id),
      onSendRequest: () => _run(
        id,
        loc.friends_request_sent,
        (repository, userId) => repository.sendFriendRequest(
          currentUserId: userId,
          targetUserId: id,
        ),
      ),
      onAccept: () => _run(
        id,
        loc.friends_accept_success,
        (repository, userId) => repository.respondToFriendRequest(
          currentUserId: userId,
          requesterId: id,
          accept: true,
        ),
      ),
      onWithdraw: () => _run(
        id,
        loc.friends_withdraw_success,
        (repository, userId) => repository.removeFriendship(
          currentUserId: userId,
          friendUserId: id,
        ),
      ),
      onOpenProfile: () =>
          context.pushNamed('userProfile', pathParameters: {'userId': id}),
      onOpenChat: () =>
          context.pushNamed('chat', pathParameters: {'friendId': id}),
    );
  }

  Widget _results(AppLocalizations loc) {
    final state = ref.watch(friendSearchResultsProvider(_search));
    final error = state.error;
    return switch (state.valueOrNull) {
      _ when state.hasError && !state.isLoading => LoadErrorCard(
        text: error is FriendOperationException ? loc.friendError(error) : null,
        onRetry: () => ref.invalidate(friendSearchResultsProvider(_search)),
      ),
      null => const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      ),
      [] => Text(loc.friends_search_no_results),
      final results => Column(
        spacing: 8,
        children: [for (final result in results) _item(loc, result)],
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        TextField(
          controller: _controller,
          textInputAction: TextInputAction.search,
          autocorrect: false,
          onChanged: _onChanged,
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            labelText: loc.friends_search_placeholder,
            suffixIcon: _search.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.clear),
                    tooltip: loc.friends_search_clear,
                    onPressed: _clear,
                  ),
            border: const OutlineInputBorder(),
          ),
        ),
        if (_search.isNotEmpty) _results(loc),
      ],
    );
  }
}
