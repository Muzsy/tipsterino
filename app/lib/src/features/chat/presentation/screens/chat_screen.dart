import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:go_router/go_router.dart';
import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/shared/widgets/home_button.dart';
import 'package:tipsterino/src/features/auth/presentation/state/auth_provider.dart';
import 'package:tipsterino/src/features/chat/data/chat_repository.dart';
import 'package:tipsterino/src/features/chat/domain/chat_exception.dart';
import 'package:tipsterino/src/features/chat/domain/chat_message.dart';
import 'package:tipsterino/src/features/chat/providers/chat_providers.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/profile_avatar.dart';
import 'package:tipsterino/src/features/friends/providers/friends_providers.dart';
import 'package:tipsterino/src/features/safety/data/safety_repository.dart';
import 'package:tipsterino/src/features/safety/presentation/safety_actions.dart';

/// 1:1 direct messaging screen.
///
/// Accessible at `/chat/:friendId` for authenticated users.
/// Realtime message stream via [chatMessagesProvider].
/// Send via [ChatRepository.sendMessage].
class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key, required this.friendId});

  final String friendId;

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isSending = false;
  bool _friendshipEnded = false;
  bool _userIsAtBottom = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _markRead());
  }

  void _markRead() {
    if (!mounted) return;
    final authState = ref.read(authNotifierProvider);
    final currentUserId = authState.session?.user.id;
    if (currentUserId == null || currentUserId.isEmpty) return;
    final repository = ref.read(chatRepositoryProvider);
    repository.markConversationAsRead(
      currentUserId: currentUserId,
      friendId: widget.friendId,
    );
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage() async {
    if (_isSending) return;

    final text = _textController.text.trim();
    if (text.isEmpty) return;

    final authState = ref.read(authNotifierProvider);
    final senderId = authState.session?.user.id;
    if (senderId == null || senderId.isEmpty) return;

    setState(() => _isSending = true);

    try {
      final repository = ref.read(chatRepositoryProvider);
      await repository.sendMessage(
        senderId: senderId,
        receiverId: widget.friendId,
        content: text,
      );
      _textController.clear();
      _scrollToBottom();
    } on ChatException catch (e) {
      if (!mounted) return;
      if (e.code == 'not_friends') {
        // The text stays in the field, so it can still be copied.
        setState(() => _friendshipEnded = true);
        ref.invalidate(acceptedFriendsProvider);
        return;
      }
      final loc = AppLocalizations.of(context)!;
      final message = switch (e.localizedKey) {
        'chat_error_empty' => loc.chat_error_empty,
        'chat_error_too_long' => loc.chat_error_too_long,
        _ => loc.chat_error_generic,
      };
      _showError(message, canRetry: e.localizedKey == 'chat_error_generic');
    } catch (_) {
      if (!mounted) return;
      _showError(
        AppLocalizations.of(context)!.chat_error_generic,
        canRetry: true,
      );
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  void _showError(String message, {required bool canRetry}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        action: canRetry
            ? SnackBarAction(
                label: AppLocalizations.of(context)!.common_retry,
                onPressed: _sendMessage,
              )
            : null,
      ),
    );
  }

  Future<void> _block(FriendProfile profile) async {
    final blocked = await confirmAndBlockUser(context, ref, profile);
    if (!blocked || !mounted) return;
    if (context.canPop()) {
      context.pop();
    } else {
      context.goNamed('friends');
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final messagesAsync = ref.watch(chatMessagesProvider(widget.friendId));
    final profile = ref
        .watch(publicProfileProvider(widget.friendId))
        .valueOrNull;
    final friends = ref.watch(acceptedFriendsProvider).valueOrNull;
    final areFriends =
        !_friendshipEnded &&
        (friends == null ||
            friends.any((friend) => friend.otherUserId == widget.friendId));
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    // Listen for realtime message updates and auto-scroll if user is at bottom.
    ref.listen<AsyncValue<List<ChatMessage>>>(
      chatMessagesProvider(widget.friendId),
      (previous, next) {
        final hasUnread = next.valueOrNull?.any(
          (message) =>
              message.senderId == widget.friendId && message.readAt == null,
        );
        if (hasUnread ?? false) _markRead();
        if (previous?.valueOrNull != null &&
            next.hasValue &&
            next.value!.length > previous!.value!.length &&
            _userIsAtBottom) {
          _scrollToBottom();
        }
      },
    );

    return Scaffold(
      appBar: AppBar(
        leading: homeButtonWithoutBack(context),
        title: profile == null
            ? Text(loc.chat_title)
            : InkWell(
                onTap: () => context.pushNamed(
                  'userProfile',
                  pathParameters: {'userId': profile.id},
                ),
                child: Row(
                  children: [
                    ProfileAvatar(profile: profile, radius: 18),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        profile.nickname,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
        actions: [
          if (profile != null)
            PopupMenuButton<VoidCallback>(
              tooltip: loc.safety_menu,
              onSelected: (action) => action(),
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: () => reportContent(
                    this.context,
                    target: ReportTarget.profile,
                    targetId: profile.id,
                  ),
                  child: Text(loc.safety_report_profile),
                ),
                PopupMenuItem(
                  value: () => _block(profile),
                  child: Text(loc.safety_block),
                ),
              ],
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: messagesAsync.when(
                data: (messages) {
                  if (messages.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          loc.chat_empty_state,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    );
                  }
                  return NotificationListener<ScrollNotification>(
                    onNotification: (notification) {
                      if (!_scrollController.hasClients) return false;
                      final atBottom =
                          _scrollController.position.pixels >=
                          _scrollController.position.maxScrollExtent - 50;
                      _userIsAtBottom = atBottom;
                      return false;
                    },
                    child: ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      itemCount: messages.length,
                      itemBuilder: (context, index) {
                        final message = messages[index];
                        final isMine = message.senderId != widget.friendId;
                        return _MessageBubble(
                          message: message,
                          isMine: isMine,
                          onReport: isMine
                              ? null
                              : () => reportContent(
                                  this.context,
                                  target: ReportTarget.message,
                                  targetId: message.id,
                                ),
                        );
                      },
                    ),
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      loc.chat_error_generic,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: colorScheme.error,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
            ),
            if (!areFriends)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  loc.chat_error_not_friends,
                  style: TextStyle(color: colorScheme.error),
                ),
              ),
            _MessageInputBar(
              controller: _textController,
              isEnabled: areFriends && !_isSending,
              isSending: _isSending,
              onSend: _sendMessage,
            ),
          ],
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.isMine,
    this.onReport,
  });

  final ChatMessage message;
  final bool isMine;
  final VoidCallback? onReport;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        onLongPress: onReport,
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.75,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: isMine
                ? colorScheme.primaryContainer
                : colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(16),
              topRight: const Radius.circular(16),
              bottomLeft: isMine ? const Radius.circular(16) : Radius.zero,
              bottomRight: isMine ? Radius.zero : const Radius.circular(16),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                message.content,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: isMine
                      ? colorScheme.onPrimaryContainer
                      : colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _formatTime(message.createdAt),
                style: theme.textTheme.labelSmall?.copyWith(
                  color:
                      (isMine
                              ? colorScheme.onPrimaryContainer
                              : colorScheme.onSurfaceVariant)
                          .withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final local = dt.toLocal();
    return '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
  }
}

class _MessageInputBar extends StatelessWidget {
  const _MessageInputBar({
    required this.controller,
    required this.isEnabled,
    required this.isSending,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool isEnabled;
  final bool isSending;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        border: Border(top: BorderSide(color: colorScheme.outlineVariant)),
      ),
      padding: EdgeInsets.only(
        left: 16,
        right: 8,
        top: 8,
        bottom: MediaQuery.of(context).viewInsets.bottom + 8,
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              enabled: isEnabled,
              maxLines: 4,
              minLines: 1,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => onSend(),
              decoration: InputDecoration(
                hintText: loc.chat_message_hint,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: colorScheme.surfaceContainerHighest,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (context, value, _) {
              final canSend = isEnabled && value.text.trim().isNotEmpty;
              return IconButton.filled(
                onPressed: canSend ? onSend : null,
                icon: !isSending
                    ? const Icon(Icons.send)
                    : const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
              );
            },
          ),
        ],
      ),
    );
  }
}
