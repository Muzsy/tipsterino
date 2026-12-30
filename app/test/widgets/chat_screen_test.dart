import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:tipsterino/src/app/app.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/features/auth/presentation/state/auth_provider.dart';
import 'package:tipsterino/src/features/chat/providers/chat_providers.dart';
import 'package:tipsterino/src/features/chat/data/chat_repository.dart';
import 'package:tipsterino/src/features/chat/domain/chat_message.dart';
import 'package:tipsterino/src/features/chat/domain/chat_exception.dart';
import 'package:tipsterino/l10n/app_localizations_en.dart';
import 'package:tipsterino/src/features/friends/domain/friendship.dart';
import 'package:tipsterino/src/features/friends/providers/friends_providers.dart';
import 'package:tipsterino/src/features/safety/presentation/safety_providers.dart';
import 'package:tipsterino/src/features/shop/shop.dart';
import 'package:tipsterino/l10n/app_localizations.dart';

import '../support/fake_safety_repository.dart';
import '../support/fake_shop_repository.dart';

Session _buildTestSession(String userId) {
  return Session.fromJson({
    'access_token': 'test-token',
    'refresh_token': 'test-refresh',
    'token_type': 'bearer',
    'aud': 'authenticated',
    'user': {
      'id': userId,
      'app_metadata': <String, dynamic>{},
      'aud': 'authenticated',
      'created_at': '2024-01-01T00:00:00Z',
    },
  })!;
}

/// Configurable fake repository for testing chat screen behaviour.
class FakeChatRepository implements ChatRepository {
  FakeChatRepository({
    this.initialMessages = const [],
    this.sendError,
    this.sendGate,
    this.loadError,
  });

  final _messagesController = StreamController<List<ChatMessage>>.broadcast();
  final List<ChatMessage> initialMessages;
  final Object? sendError;

  /// When set, the conversation cannot be loaded.
  Object? loadError;

  void loseConnection() => _messagesController.addError(Exception('offline'));

  /// When set, [sendMessage] stays in flight until this future completes.
  final Future<void>? sendGate;

  final List<SendCall> _sentMessages = [];
  List<SendCall> get sentMessages => List.unmodifiable(_sentMessages);

  void receive(List<ChatMessage> messages) => _messagesController.add(messages);

  int readCalls = 0;
  bool markConversationAsReadCalled = false;
  String? lastCurrentUserId;
  String? lastFriendId;

  @override
  Future<Map<String, DateTime>> fetchLatestReceived(
    String currentUserId,
  ) async => const {};

  @override
  Stream<Map<String, int>> watchUnreadCounts(String currentUserId) =>
      Stream.value(const {});

  @override
  Future<void> markConversationAsRead({
    required String currentUserId,
    required String friendId,
  }) async {
    readCalls++;
    markConversationAsReadCalled = true;
    lastCurrentUserId = currentUserId;
    lastFriendId = friendId;
  }

  @override
  Stream<List<ChatMessage>> watchConversation({
    required String currentUserId,
    required String otherUserId,
  }) async* {
    if (loadError case final error?) throw error;
    yield initialMessages;
    yield* _messagesController.stream;
  }

  @override
  Future<void> sendMessage({
    required String senderId,
    required String receiverId,
    required String content,
  }) async {
    _sentMessages.add(SendCall(senderId, receiverId, content));
    await sendGate;
    if (sendError != null) throw sendError!;

    // Simulate new message appearing in stream
    _messagesController.add([
      ChatMessage(
        id: 'msg-${_sentMessages.length}',
        senderId: senderId,
        receiverId: receiverId,
        content: content,
        createdAt: DateTime.now(),
      ),
    ]);
  }

  void dispose() {
    _messagesController.close();
  }
}

class SendCall {
  SendCall(this.senderId, this.receiverId, this.content);
  final String senderId;
  final String receiverId;
  final String content;
}

Widget _buildChatScreen({
  required String friendId,
  FakeChatRepository? repository,
  FakeSafetyRepository? safety,
  bool areFriends = true,
  bool hasShop = false,
  String userId = 'current-user-123',
}) {
  final session = _buildTestSession(userId);
  final friend = FriendProfile(id: friendId, nickname: 'best_friend');
  return ProviderScope(
    overrides: [
      authNotifierProvider.overrideWith(
        (ref) => AuthNotifier(
          ref,
          initialState: AuthViewState(
            status: AuthStatus.authenticated,
            session: session,
          ),
          autoListen: false,
        ),
      ),
      shopEnabledProvider.overrideWithValue(hasShop),
      if (hasShop)
        shopRepositoryProvider.overrideWithValue(
          FakeShopRepository()..owned.add('emoji_joy'),
        ),
      if (repository != null)
        chatRepositoryProvider.overrideWithValue(repository),
      acceptedFriendsProvider.overrideWith(
        (ref) => Stream.value([
          if (areFriends)
            Friendship(
              userId: userId,
              friendId: friendId,
              status: FriendStatus.accepted,
              createdAt: DateTime.utc(2026),
              profile: friend,
              isRequester: true,
            ),
        ]),
      ),
      if (safety != null) ...[
        publicProfileProvider(friendId).overrideWith((ref) async => friend),
        safetyRepositoryProvider.overrideWithValue(safety),
      ],
      supabaseConfigProvider.overrideWithValue(
        const SupabaseConfiguration(isConfigured: false),
      ),
    ],
    child: const TipsterinoApp(),
  );
}

final _loc = AppLocalizationsEn();

Future<void> _openChat(WidgetTester tester) async {
  await tester.pumpAndSettle();
  GoRouter.of(
    tester.element(find.byType(Scaffold).first),
  ).go('/chat/friend-123');
  await tester.pumpAndSettle();
}

void main() {
  group('ChatScreen: emoji', () {
    testWidgets('an own one is sent, the text stays', (tester) async {
      final repository = FakeChatRepository();
      await tester.pumpWidget(
        _buildChatScreen(
          friendId: 'friend-123',
          repository: repository,
          hasShop: true,
        ),
      );
      await _openChat(tester);
      await tester.enterText(find.byType(TextField), 'half a sentence');
      await tester.tap(find.byTooltip(_loc.emoji_send));
      await tester.pumpAndSettle();
      expect(find.byTooltip(_loc.emoji_cry), findsNothing);
      expect(find.text(_loc.emoji_more), findsOneWidget);
      await tester.tap(find.byTooltip(_loc.emoji_laugh));
      await tester.pumpAndSettle();
      expect(repository.sentMessages.single.content, ':joy_1:');
      expect(find.byType(EmojiPicture), findsOneWidget);
      expect(find.text('half a sentence'), findsOneWidget);
    });

    testWidgets('without a shop it is seen but cannot be sent', (tester) async {
      await tester.pumpWidget(
        _buildChatScreen(
          friendId: 'friend-123',
          repository: FakeChatRepository(
            initialMessages: [
              ChatMessage(
                id: 'm',
                senderId: 'friend-123',
                receiverId: 'current-user-123',
                content: ':match_6:',
                createdAt: DateTime.utc(2026),
              ),
            ],
          ),
        ),
      );
      await _openChat(tester);
      expect(find.bySemanticsLabel(_loc.emoji_on_fire), findsOneWidget);
      expect(find.byTooltip(_loc.emoji_send), findsNothing);
    });
  });

  group('ChatScreen: blocking and reporting', () {
    late FakeSafetyRepository safety;
    setUp(() => safety = FakeSafetyRepository());

    testWidgets('someone who is not a friend cannot be written to', (
      tester,
    ) async {
      await tester.pumpWidget(
        _buildChatScreen(
          friendId: 'friend-123',
          repository: FakeChatRepository(),
          areFriends: false,
        ),
      );
      await _openChat(tester);
      expect(find.text(_loc.chat_error_not_friends), findsOneWidget);
      expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);
    });

    testWidgets('the friend can be blocked after a confirmation', (
      tester,
    ) async {
      await tester.pumpWidget(
        _buildChatScreen(
          friendId: 'friend-123',
          repository: FakeChatRepository(),
          safety: safety,
        ),
      );
      await _openChat(tester);
      expect(find.text('best_friend'), findsOneWidget);

      for (final answer in [_loc.common_cancel, _loc.safety_block]) {
        expect(safety.blocked, isEmpty);
        await tester.tap(find.byTooltip(_loc.safety_menu));
        await tester.pumpAndSettle();
        await tester.tap(find.text(_loc.safety_block));
        await tester.pumpAndSettle();
        await tester.tap(find.text(answer));
        await tester.pumpAndSettle();
      }
      expect(safety.blocked, ['friend-123']);
      expect(find.byType(TextField).hitTestable(), findsOneWidget);
      expect(find.text(_loc.friends_title), findsWidgets);
    });

    testWidgets('only a received message can be reported', (tester) async {
      ChatMessage message(String id, String from, String to) => ChatMessage(
        id: id,
        senderId: from,
        receiverId: to,
        content: id,
        createdAt: DateTime.utc(2026),
      );
      await tester.pumpWidget(
        _buildChatScreen(
          friendId: 'friend-123',
          repository: FakeChatRepository(
            initialMessages: [
              message('mine', 'current-user-123', 'friend-123'),
              message('theirs', 'friend-123', 'current-user-123'),
            ],
          ),
          safety: safety,
        ),
      );
      await _openChat(tester);

      await tester.longPress(find.text('mine'));
      await tester.pumpAndSettle();
      expect(find.text(_loc.safety_report_message), findsNothing);

      await tester.longPress(find.text('theirs'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(_loc.safety_report_reason_other));
      await tester.pump();
      await tester.tap(find.text(_loc.safety_report_send));
      await tester.pumpAndSettle();
      expect(find.text(_loc.safety_report_note_required), findsOneWidget);
      expect(safety.reports, isEmpty);

      await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextField),
        ),
        'threat',
      );
      await tester.tap(find.text(_loc.safety_report_send));
      await tester.pumpAndSettle();
      expect(safety.reports, ['message theirs other threat']);
      expect(find.text(_loc.safety_report_done), findsOneWidget);
    });
  });

  group('ChatScreen — rendering', () {
    testWidgets('renders empty state when no messages', (tester) async {
      await tester.pumpWidget(_buildChatScreen(friendId: 'friend-123'));
      await tester.pumpAndSettle();

      final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
      router.go('/chat/friend-123');
      await tester.pumpAndSettle();

      expect(find.text('Chat'), findsOneWidget);
    });

    testWidgets('shows send button', (tester) async {
      await tester.pumpWidget(_buildChatScreen(friendId: 'friend-123'));
      await tester.pumpAndSettle();

      final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
      router.go('/chat/friend-123');
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.send), findsOneWidget);
    });

    testWidgets('input field is present', (tester) async {
      await tester.pumpWidget(_buildChatScreen(friendId: 'friend-123'));
      await tester.pumpAndSettle();

      final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
      router.go('/chat/friend-123');
      await tester.pumpAndSettle();

      final loc = await AppLocalizations.delegate.load(const Locale('en'));
      expect(find.text(loc.chat_message_hint), findsOneWidget);
    });

    testWidgets('calls markConversationAsRead on screen mount', (tester) async {
      final fakeRepo = FakeChatRepository();

      await tester.pumpWidget(
        _buildChatScreen(friendId: 'friend-123', repository: fakeRepo),
      );
      await tester.pumpAndSettle();

      final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
      router.go('/chat/friend-123');
      await tester.pumpAndSettle();
      await tester.pumpAndSettle();

      expect(fakeRepo.markConversationAsReadCalled, isTrue);
      expect(fakeRepo.lastFriendId, equals('friend-123'));
    });
  });

  group('ChatScreen: loading', () {
    final message = ChatMessage(
      id: 'm',
      senderId: 'current-user-123',
      receiverId: 'friend-123',
      content: 'Hello!',
      createdAt: DateTime.utc(2026),
    );

    testWidgets('a lost connection leaves the messages there', (tester) async {
      final repository = FakeChatRepository(initialMessages: [message]);
      await tester.pumpWidget(
        _buildChatScreen(friendId: 'friend-123', repository: repository),
      );
      await _openChat(tester);
      repository.loseConnection();
      await tester.pumpAndSettle();
      expect(find.text('Hello!'), findsOneWidget);
      expect(find.text(_loc.chat_error_generic), findsNothing);
      expect(find.text(_loc.teams_chat_load_error), findsNothing);
    });

    testWidgets('a failed load is not called a failed message', (tester) async {
      final repository = FakeChatRepository(
        initialMessages: [message],
        loadError: Exception('offline'),
      );
      await tester.pumpWidget(
        _buildChatScreen(friendId: 'friend-123', repository: repository),
      );
      await _openChat(tester);
      expect(find.text(_loc.teams_chat_load_error), findsOneWidget);
      expect(find.text(_loc.chat_error_generic), findsNothing);

      repository.loadError = null;
      await tester.tap(find.text(_loc.common_retry));
      await tester.pumpAndSettle();
      expect(find.text('Hello!'), findsOneWidget);
    });
  });

  group('ChatScreen: read or not', () {
    ChatMessage message({required bool isMine, DateTime? readAt}) =>
        ChatMessage(
          id: isMine ? 'mine' : 'theirs',
          senderId: isMine ? 'current-user-123' : 'friend-123',
          receiverId: isMine ? 'friend-123' : 'current-user-123',
          content: 'Hello!',
          createdAt: DateTime.utc(2026),
          readAt: readAt,
        );

    testWidgets('an own message has one tick, two once it is read', (
      tester,
    ) async {
      final repository = FakeChatRepository(
        initialMessages: [message(isMine: true)],
      );
      await tester.pumpWidget(
        _buildChatScreen(friendId: 'friend-123', repository: repository),
      );
      await _openChat(tester);
      expect(find.byIcon(Icons.done), findsOneWidget);
      expect(find.byTooltip(_loc.chat_sent), findsOneWidget);

      repository.receive([message(isMine: true, readAt: DateTime.utc(2026))]);
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.done), findsNothing);
      expect(find.byIcon(Icons.done_all), findsOneWidget);
      expect(find.byTooltip(_loc.chat_read), findsOneWidget);

      // Nobody has to be told whether they read it themselves.
      repository.receive([message(isMine: false, readAt: DateTime.utc(2026))]);
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.done_all), findsNothing);
    });

    testWidgets('only what the user can see counts as read', (tester) async {
      final repository = FakeChatRepository();
      await tester.pumpWidget(
        _buildChatScreen(friendId: 'friend-123', repository: repository),
      );
      await _openChat(tester);
      expect(repository.readCalls, 1);

      // Another page over the chat.
      final router = GoRouter.of(tester.element(find.byType(TextField)));
      unawaited(router.push('/users/friend-123'));
      await tester.pumpAndSettle();
      repository.receive([message(isMine: false)]);
      await tester.pumpAndSettle();
      expect(repository.readCalls, 1);
      router.pop();
      await tester.pumpAndSettle();
      expect(repository.readCalls, 2);

      // Another browser tab.
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      repository.receive([message(isMine: false)]);
      await tester.pump(const Duration(seconds: 1));
      expect(repository.readCalls, 2);
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(repository.readCalls, 3);
    });
  });

  group('ChatScreen — multiple messages', () {
    testWidgets('renders multiple messages from both participants', (
      tester,
    ) async {
      final now = DateTime.now();
      final messages = [
        ChatMessage(
          id: '1',
          senderId: 'current-user-123',
          receiverId: 'friend-456',
          content: 'Hello!',
          createdAt: now.subtract(const Duration(minutes: 2)),
        ),
        ChatMessage(
          id: '2',
          senderId: 'friend-456',
          receiverId: 'current-user-123',
          content: 'Hi there!',
          createdAt: now.subtract(const Duration(minutes: 1)),
        ),
        ChatMessage(
          id: '3',
          senderId: 'current-user-123',
          receiverId: 'friend-456',
          content: 'How are you?',
          createdAt: now,
        ),
      ];
      final fakeRepo = FakeChatRepository(initialMessages: messages);

      await tester.pumpWidget(
        _buildChatScreen(friendId: 'friend-456', repository: fakeRepo),
      );
      await tester.pumpAndSettle();

      final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
      router.go('/chat/friend-456');
      await tester.pumpAndSettle();

      expect(find.text('Hello!'), findsOneWidget);
      expect(find.text('Hi there!'), findsOneWidget);
      expect(find.text('How are you?'), findsOneWidget);
    });
  });

  group('ChatScreen — send interaction', () {
    testWidgets('send button is disabled when input is empty', (tester) async {
      final fakeRepo = FakeChatRepository();

      await tester.pumpWidget(
        _buildChatScreen(friendId: 'friend-123', repository: fakeRepo),
      );
      await tester.pumpAndSettle();

      final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
      router.go('/chat/friend-123');
      await tester.pumpAndSettle();

      // Find the send IconButton
      final sendButton = find.byIcon(Icons.send);
      expect(sendButton, findsOneWidget);

      // The button should be disabled (onPressed: null) when text is empty
      final iconButton = tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, Icons.send),
      );
      expect(iconButton.onPressed, isNull);
    });

    testWidgets('send button is enabled when input has text', (tester) async {
      final fakeRepo = FakeChatRepository();

      await tester.pumpWidget(
        _buildChatScreen(friendId: 'friend-123', repository: fakeRepo),
      );
      await tester.pumpAndSettle();

      final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
      router.go('/chat/friend-123');
      await tester.pumpAndSettle();

      // Type some text
      final textField = find.byType(TextField);
      await tester.enterText(textField, 'Hello friend!');
      await tester.pumpAndSettle();

      // Now the button should be enabled
      final iconButton = tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, Icons.send),
      );
      expect(iconButton.onPressed, isNotNull);
    });

    testWidgets('tapping send calls repository.sendMessage', (tester) async {
      final fakeRepo = FakeChatRepository();

      await tester.pumpWidget(
        _buildChatScreen(friendId: 'friend-123', repository: fakeRepo),
      );
      await tester.pumpAndSettle();

      final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
      router.go('/chat/friend-123');
      await tester.pumpAndSettle();

      // Type and send
      final textField = find.byType(TextField);
      await tester.enterText(textField, 'Test message');
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.send));
      await tester.pumpAndSettle();

      expect(fakeRepo.sentMessages.length, equals(1));
      expect(fakeRepo.sentMessages[0].senderId, equals('current-user-123'));
      expect(fakeRepo.sentMessages[0].receiverId, equals('friend-123'));
      expect(fakeRepo.sentMessages[0].content, equals('Test message'));
    });

    testWidgets('send button shows loading indicator while sending', (
      tester,
    ) async {
      final sendGate = Completer<void>();
      final fakeRepo = FakeChatRepository(sendGate: sendGate.future);

      await tester.pumpWidget(
        _buildChatScreen(friendId: 'friend-123', repository: fakeRepo),
      );
      await tester.pumpAndSettle();

      final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
      router.go('/chat/friend-123');
      await tester.pumpAndSettle();

      // Type text
      final textField = find.byType(TextField);
      await tester.enterText(textField, 'Loading test');
      await tester.pumpAndSettle();

      // Start send (blocked)
      await tester.tap(find.byIcon(Icons.send));
      await tester.pump(); // immediately after tap

      // Should show CircularProgressIndicator instead of send icon
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // Wait for send to complete
      sendGate.complete();
      await tester.pumpAndSettle();

      // Send icon should be back
      expect(find.byIcon(Icons.send), findsOneWidget);
    });

    testWidgets('shows error snackbar when sendMessage throws ChatException', (
      tester,
    ) async {
      final fakeRepo = FakeChatRepository(
        sendError: const ChatException('too_long'),
      );

      await tester.pumpWidget(
        _buildChatScreen(friendId: 'friend-123', repository: fakeRepo),
      );
      await tester.pumpAndSettle();

      final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
      router.go('/chat/friend-123');
      await tester.pumpAndSettle();

      // Type and send
      final textField = find.byType(TextField);
      await tester.enterText(textField, 'x' * 2001);
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.send));
      await tester.pumpAndSettle();

      // Should show error snackbar
      expect(find.byType(SnackBar), findsOneWidget);
      final loc = await AppLocalizations.delegate.load(const Locale('en'));
      expect(find.text(loc.chat_error_too_long), findsOneWidget);
    });

    testWidgets('locks the field when the friendship has ended', (
      tester,
    ) async {
      final fakeRepo = FakeChatRepository(
        sendError: const ChatException('not_friends'),
      );

      await tester.pumpWidget(
        _buildChatScreen(friendId: 'friend-123', repository: fakeRepo),
      );
      await tester.pumpAndSettle();

      final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
      router.go('/chat/friend-123');
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Hello');
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.send));
      await tester.pumpAndSettle();

      final loc = await AppLocalizations.delegate.load(const Locale('en'));
      expect(find.text(loc.chat_error_not_friends), findsOneWidget);
      // The unsent text can still be read.
      expect(find.text('Hello'), findsOneWidget);
      expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);
    });

    testWidgets('a failed message can be sent again', (tester) async {
      final fakeRepo = FakeChatRepository(sendError: Exception('offline'));
      await tester.pumpWidget(
        _buildChatScreen(friendId: 'friend-123', repository: fakeRepo),
      );
      await _openChat(tester);

      await tester.enterText(find.byType(TextField), 'Hello');
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.send));
      await tester.pumpAndSettle();
      await tester.tap(find.text(_loc.common_retry));
      await tester.pumpAndSettle();

      expect(fakeRepo.sentMessages.map((m) => m.content), ['Hello', 'Hello']);
    });

    testWidgets('shows generic error snackbar on unknown exception', (
      tester,
    ) async {
      final fakeRepo = FakeChatRepository(
        sendError: Exception('network failure'),
      );

      await tester.pumpWidget(
        _buildChatScreen(friendId: 'friend-123', repository: fakeRepo),
      );
      await tester.pumpAndSettle();

      final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
      router.go('/chat/friend-123');
      await tester.pumpAndSettle();

      final textField = find.byType(TextField);
      await tester.enterText(textField, 'Test');
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.send));
      await tester.pumpAndSettle();

      expect(find.byType(SnackBar), findsOneWidget);
      final loc = await AppLocalizations.delegate.load(const Locale('en'));
      expect(find.text(loc.chat_error_generic), findsOneWidget);
    });
  });
}
