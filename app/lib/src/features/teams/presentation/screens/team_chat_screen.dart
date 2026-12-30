import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/message_view.dart';
import 'package:tipsterino/src/features/chat/presentation/widgets/message_footer.dart';
import 'package:tipsterino/src/features/chat/presentation/widgets/message_input_bar.dart';
import 'package:tipsterino/src/features/chat/presentation/widgets/reads_messages.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/profile_avatar.dart';
import 'package:tipsterino/src/features/safety/data/safety_repository.dart';
import 'package:tipsterino/src/features/safety/presentation/safety_actions.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/features/shop/shop.dart';

import '../../domain/team_message.dart';
import '../state/teams_providers.dart';
import '../team_labels.dart';
import '../widgets/ask_dialogs.dart';

/// What the members write to each other, and the news of the team between them.
class TeamChatScreen extends ConsumerStatefulWidget {
  const TeamChatScreen({super.key});

  @override
  ConsumerState<TeamChatScreen> createState() => _TeamChatScreenState();
}

class _TeamChatScreenState extends ConsumerState<TeamChatScreen>
    with ReadsMessages {
  final _text = TextEditingController();
  final _scroll = ScrollController();

  /// Entries that were loaded by scrolling back, and the ones that have slipped
  /// out of the latest page since. Newest first.
  List<TeamChatEntry> _older = const [];
  List<TeamChatEntry> _latest = const [];
  bool _isLoadingOlder = false;
  bool _hasOlder = true;
  bool _isSending = false;

  /// Why the message was not sent. Above the field, because a message at the
  /// bottom would cover it.
  String? _error;
  int _readSeq = 0;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.extentAfter < 200) _loadOlder();
    });
    ref.listenManual(teamChatProvider, (_, next) {
      if (next case AsyncData(:final value, isLoading: false)) _show(value);
    }, fireImmediately: true);
  }

  @override
  void dispose() {
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _show(List<TeamChatEntry> latest) {
    if (latest.isEmpty) return;
    final oldest = latest.last.seq;
    final known = [..._latest, ..._older];
    setState(() {
      if (known.isNotEmpty && known.first.seq < oldest) {
        // So much is new that something may be missing in between.
        _older = const [];
        _hasOlder = true;
      } else {
        _older = [...known.where((entry) => entry.seq < oldest)];
      }
      _latest = latest;
    });
    readMessages();
  }

  @override
  Future<void> readMessages() async {
    final seq = _latest.firstOrNull?.seq ?? 0;
    if (!isSeen || seq <= _readSeq) return;
    _readSeq = seq;
    try {
      await ref.read(teamChatRepositoryProvider)?.markRead(seq);
    } catch (error) {
      // They stay unread until the next message or visit.
      debugPrint('Marking the team chat as read failed: $error');
    }
    if (mounted) ref.invalidate(unreadTeamMessagesProvider);
  }

  Future<void> _loadOlder() async {
    final last = _older.lastOrNull ?? _latest.lastOrNull;
    if (_isLoadingOlder || !_hasOlder || last == null) return;
    _isLoadingOlder = true;
    try {
      final entries = await ref
          .read(teamChatRepositoryProvider)!
          .fetchBefore(last.seq);
      if (!mounted) return;
      setState(() {
        _hasOlder = entries.isNotEmpty;
        // The list may have started again in the meantime.
        if ((_older.lastOrNull ?? _latest.last).seq == last.seq) {
          _older = [..._older, ...entries];
        }
      });
    } catch (error) {
      // Scrolling again tries it again.
      debugPrint('Loading older messages failed: $error');
    } finally {
      _isLoadingOlder = false;
    }
  }

  Future<void> _send([ShopEmoji? emoji]) async {
    final content = emoji?.message ?? _text.text.trim();
    if (_isSending || content.isEmpty) return;
    final loc = AppLocalizations.of(context)!;
    setState(() => _isSending = true);
    String? message;
    try {
      message = switch (await ref
          .read(teamChatRepositoryProvider)!
          .send(content)) {
        null => null,
        'invalid' => loc.chat_error_too_long,
        'rate_limited' => loc.teams_error_rate_limited,
        _ => loc.chat_error_generic,
      };
    } catch (error) {
      debugPrint('Sending the team message failed: $error');
      message = loc.chat_error_generic;
    }
    if (!mounted) return;
    setState(() {
      _isSending = false;
      _error = message;
    });
    // A refused text stays in the field.
    if (message != null) return;
    if (emoji == null) _text.clear();
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  Future<void> _delete(TeamMessage message) async {
    final loc = AppLocalizations.of(context)!;
    final isSure = await askToConfirm(
      context,
      question: loc.teams_chat_delete_question,
      action: loc.teams_chat_delete,
    );
    if (!isSure || !mounted) return;
    try {
      await ref.read(teamChatRepositoryProvider)!.delete(message.id);
    } catch (error) {
      debugPrint('Deleting the team message failed: $error');
      if (mounted) setState(() => _error = loc.unknown_error_try_again);
      return;
    }
    if (!mounted) return;
    // An older message is not loaded again.
    setState(() {
      _older = [
        for (final entry in _older)
          entry.seq != message.seq
              ? entry
              : TeamMessage(
                  seq: message.seq,
                  createdAt: message.createdAt,
                  id: message.id,
                  sender: message.sender,
                  isMine: message.isMine,
                  content: null,
                ),
      ];
    });
  }

  Future<void> _openMenu(TeamMessage message, {required bool canDelete}) async {
    final loc = AppLocalizations.of(context)!;
    final action = await showModalBottomSheet<VoidCallback>(
      context: context,
      useRootNavigator: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!message.isMine)
              ListTile(
                leading: const Icon(Icons.flag_outlined),
                title: Text(loc.safety_report_message),
                onTap: () => Navigator.of(context).pop(
                  () => reportContent(
                    this.context,
                    target: ReportTarget.teamMessage,
                    targetId: message.id,
                  ),
                ),
              ),
            if (canDelete)
              ListTile(
                leading: const Icon(Icons.delete_outline),
                title: Text(loc.teams_chat_delete),
                onTap: () => Navigator.of(context).pop(() => _delete(message)),
              ),
          ],
        ),
      ),
    );
    if (mounted) action?.call();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final team = ref.watch(teamProvider);
    final chat = ref.watch(teamChatProvider);
    final entries = [..._latest, ..._older];
    final isCaptain = team.valueOrNull?.isCaptain ?? false;
    final Widget body;
    if (team.valueOrNull == null && !team.isLoading) {
      body = team.hasError
          ? MessageView.error(
              text: loc.teams_load_error,
              onRetry: () => ref.invalidate(teamProvider),
            )
          : MessageView(scene: MessageScene.friends, text: loc.teams_join_hint);
    } else if (entries.isNotEmpty) {
      body = ListView.builder(
        controller: _scroll,
        reverse: true,
        padding: const EdgeInsets.all(16),
        itemCount: entries.length,
        itemBuilder: (context, index) => switch (entries[index]) {
          final TeamMessage message => _Bubble(
            key: ValueKey(message.seq),
            message: message,
            onLongPress:
                message.content == null || (message.isMine && !isCaptain)
                ? null
                : () => _openMenu(message, canDelete: isCaptain),
          ),
          final news => _News(loc.teamNews(news), key: ValueKey(news.seq)),
        },
      );
    } else if (chat.hasError && !chat.isLoading) {
      body = MessageView.error(
        text: loc.teams_chat_load_error,
        onRetry: () => ref.invalidate(teamChatProvider),
      );
    } else if (!chat.hasValue) {
      body = const Center(child: CircularProgressIndicator());
    } else {
      body = MessageView(scene: MessageScene.chat, text: loc.teams_chat_empty);
    }
    return Scaffold(
      appBar: AppBar(title: Text(loc.teams_chat)),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(child: body),
            if (_error case final error?)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  error,
                  style: TextStyle(color: AppSkin.of(context).palette.error),
                ),
              ),
            MessageInputBar(
              controller: _text,
              isEnabled: team.valueOrNull != null && !_isSending,
              isSending: _isSending,
              onSend: _send,
              onEmoji: _send,
            ),
          ],
        ),
      ),
    );
  }
}

class _News extends StatelessWidget {
  const _News(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final skin = AppSkin.of(context);
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: skin.palette.card,
        border: Border.all(color: skin.palette.cardBorder, width: 2),
        borderRadius: skin.controlRadius,
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodySmall,
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({super.key, required this.message, required this.onLongPress});

  final TeamMessage message;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final skin = AppSkin.of(context);
    final textTheme = Theme.of(context).textTheme;
    final content = message.content;
    final sender = message.sender;
    final small = textTheme.bodySmall?.copyWith(color: skin.palette.muted);
    final bubble = Material(
      color: message.isMine ? skin.palette.tint : skin.palette.raised,
      borderRadius: skin.controlRadius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Column(
            crossAxisAlignment: message.isMine
                ? CrossAxisAlignment.end
                : CrossAxisAlignment.start,
            children: [
              if (!message.isMine)
                Text(sender?.nickname ?? loc.teams_hidden_member, style: small),
              if (ShopEmoji.ofMessage(content) case final emoji?)
                EmojiPicture(emoji, size: 96)
              else
                Text(
                  content ?? loc.teams_chat_deleted,
                  style: content == null ? small : textTheme.bodyMedium,
                ),
              if (message.readBy case final readBy?)
                MessageFooter.toTeam(
                  sentAt: message.createdAt,
                  color: textTheme.bodyMedium?.color ?? skin.palette.muted,
                  readBy: readBy,
                )
              else
                MessageFooter(
                  sentAt: message.createdAt,
                  color: skin.palette.muted,
                ),
            ],
          ),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: message.isMine
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        spacing: 8,
        children: [
          if (message.isMine)
            const SizedBox(width: 48)
          else
            InkWell(
              customBorder: const CircleBorder(),
              onTap: sender == null || sender.id.isEmpty
                  ? null
                  : () => context.pushNamed(
                      'userProfile',
                      pathParameters: {'userId': sender.id},
                    ),
              child: ProfileAvatar(
                profile: sender ?? const FriendProfile(id: '', nickname: ''),
              ),
            ),
          Flexible(child: bubble),
          if (!message.isMine) const SizedBox(width: 24),
        ],
      ),
    );
  }
}
