import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/providers.dart';
import '../../../../core/errors/error_mapper.dart';
import '../../../../core/services/chat_socket_service.dart';
import '../../data/datasources/messaging_remote_data_source.dart';
import '../../domain/entities/conversation.dart';

// ── Data source ───────────────────────────────────────────────────────────────

final _messagingDsProvider = Provider<MessagingRemoteDataSource>(
  (ref) => MessagingRemoteDataSource(ref.watch(apiClientProvider)),
);

// ── Socket (session-scoped, lazy-connects after token read) ───────────────────

final _chatSocketProvider =
    Provider.autoDispose<ChatSocketService>((ref) {
  final wsBaseUrl = ref.watch(wsBaseUrlProvider);
  final tokenStorage = ref.watch(tokenStorageProvider);

  final service = ChatSocketService(wsBaseUrl: wsBaseUrl, accessToken: '');

  // Connect once the access token is available
  tokenStorage.getAccessToken().then((token) {
    service.updateToken(token ?? '');
    service.connect();
  });

  ref.onDispose(service.dispose);
  return service;
});

// ── Conversation list ─────────────────────────────────────────────────────────

class ConversationListState {
  const ConversationListState({
    this.conversations = const [],
    this.isLoading = false,
    this.errorMessage,
  });
  final List<Conversation> conversations;
  final bool isLoading;
  final String? errorMessage;

  ConversationListState copyWith({
    List<Conversation>? conversations,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) =>
      ConversationListState(
        conversations: conversations ?? this.conversations,
        isLoading: isLoading ?? this.isLoading,
        errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      );
}

class ConversationListController
    extends StateNotifier<ConversationListState> {
  ConversationListController(this._ds, this._socket)
      : super(const ConversationListState()) {
    load();
    _convSub = _socket.onConversationUpdated.listen((_) => load());
  }

  final MessagingRemoteDataSource _ds;
  final ChatSocketService _socket;
  StreamSubscription<String>? _convSub;

  Future<void> load() async {
    state = state.copyWith(isLoading: true);
    try {
      final list = await _ds.listConversations();
      state = state.copyWith(
          isLoading: false, conversations: list, clearError: true);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: mapError(e).message,
      );
    }
  }

  /// Marks every unread conversation as read. The backend marks a whole
  /// conversation read up through whichever message ID is passed, so one
  /// call per conversation (targeting its last message) is sufficient.
  Future<void> markAllRead() async {
    final targets = state.conversations
        .where((c) => c.unreadCount > 0 && c.lastMessageId != null)
        .toList();
    if (targets.isEmpty) return;

    state = state.copyWith(
      conversations: state.conversations
          .map((c) => targets.any((t) => t.conversationId == c.conversationId)
              ? c.copyWithUnreadCount(0)
              : c)
          .toList(),
    );

    try {
      await Future.wait(targets.map(
        (c) => _ds.markRead(c.lastMessageId!).catchError((_) {}),
      ));
    } finally {
      await load();
    }
  }

  @override
  void dispose() {
    _convSub?.cancel();
    super.dispose();
  }
}

final conversationListProvider = StateNotifierProvider.autoDispose<
    ConversationListController, ConversationListState>((ref) {
  final ds = ref.watch(_messagingDsProvider);
  final socket = ref.watch(_chatSocketProvider);
  return ConversationListController(ds, socket);
});

// ── Chat state (single conversation) ─────────────────────────────────────────

class ChatState {
  const ChatState({
    this.messages = const [],
    this.isLoading = false,
    this.isSending = false,
    this.errorMessage,
  });
  final List<ChatMessage> messages;
  final bool isLoading;
  final bool isSending;
  final String? errorMessage;

  ChatState copyWith({
    List<ChatMessage>? messages,
    bool? isLoading,
    bool? isSending,
    String? errorMessage,
    bool clearError = false,
  }) =>
      ChatState(
        messages: messages ?? this.messages,
        isLoading: isLoading ?? this.isLoading,
        isSending: isSending ?? this.isSending,
        errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      );
}

class ChatController extends StateNotifier<ChatState> {
  ChatController(this._ds, this._socket, this._conversationId)
      : super(const ChatState()) {
    load();
    _socket.joinConversation(_conversationId);
    _msgSub = _socket.onMessageCreated.listen(_onSocketMessage);
    // 30-second polling fallback in case WebSocket drops
    _pollTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _silentPoll(),
    );
  }

  final MessagingRemoteDataSource _ds;
  final ChatSocketService _socket;
  final String _conversationId;

  StreamSubscription<ChatMessage>? _msgSub;
  Timer? _pollTimer;

  void _onSocketMessage(ChatMessage msg) {
    if (msg.conversationId != _conversationId) return;
    if (state.messages.any((m) => m.messageId == msg.messageId)) return;
    state = state.copyWith(messages: [...state.messages, msg]);
    if (!msg.isOwnMessage) {
      _ds.markRead(msg.messageId).ignore();
    }
  }

  Future<void> load() async {
    state = state.copyWith(isLoading: true);
    try {
      final msgs = await _ds.listMessages(_conversationId);
      final sorted = [...msgs]
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
      state = state.copyWith(
          isLoading: false, messages: sorted, clearError: true);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: mapError(e).message,
      );
    }
  }

  /// Marks the whole conversation read — the backend marks every message
  /// up through the given ID, so targeting the latest loaded message is
  /// enough to clear unread state for this conversation.
  Future<void> markAllRead() async {
    if (state.messages.isEmpty) return;
    final lastMessageId = state.messages.last.messageId;
    await _ds.markRead(lastMessageId).catchError((_) {});
  }

  Future<void> _silentPoll() async {
    try {
      final msgs = await _ds.listMessages(_conversationId);
      final sorted = [...msgs]
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
      if (sorted.length != state.messages.length) {
        state = state.copyWith(messages: sorted);
      }
    } catch (_) {}
  }

  Future<void> send(String body) async {
    if (body.trim().isEmpty) return;
    state = state.copyWith(isSending: true, clearError: true);
    try {
      final msg = await _ds.sendMessage(_conversationId, body.trim());
      if (!state.messages.any((m) => m.messageId == msg.messageId)) {
        state = state.copyWith(
          isSending: false,
          messages: [...state.messages, msg],
        );
      } else {
        state = state.copyWith(isSending: false);
      }
    } catch (e) {
      state = state.copyWith(
        isSending: false,
        errorMessage: mapError(e).message,
      );
    }
  }

  @override
  void dispose() {
    _msgSub?.cancel();
    _pollTimer?.cancel();
    _socket.leaveConversation(_conversationId);
    super.dispose();
  }
}

final chatControllerProvider = StateNotifierProvider.autoDispose
    .family<ChatController, ChatState, String>(
  (ref, conversationId) => ChatController(
    ref.watch(_messagingDsProvider),
    ref.watch(_chatSocketProvider),
    conversationId,
  ),
);
