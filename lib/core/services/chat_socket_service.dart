import 'dart:async';

import 'package:socket_io_client/socket_io_client.dart' as io;

import '../../features/messaging/domain/entities/conversation.dart';

class ChatSocketService {
  ChatSocketService({
    required String wsBaseUrl,
    required String accessToken,
  })  : _wsBaseUrl = wsBaseUrl,
        _accessToken = accessToken;

  final String _wsBaseUrl;
  String _accessToken;

  io.Socket? _socket;

  final _messageController =
      StreamController<ChatMessage>.broadcast();
  final _conversationUpdatedController =
      StreamController<String>.broadcast();

  Stream<ChatMessage> get onMessageCreated => _messageController.stream;
  Stream<String> get onConversationUpdated =>
      _conversationUpdatedController.stream;

  bool get isConnected => _socket?.connected ?? false;

  void updateToken(String token) {
    _accessToken = token;
  }

  void connect() {
    if (_socket != null) return;

    _socket = io.io(
      '$_wsBaseUrl/messaging',
      io.OptionBuilder()
          .setTransports(['websocket'])
          .disableAutoConnect()
          .setAuth({'token': _accessToken})
          .setReconnectionAttempts(10)
          .setReconnectionDelay(3000)
          .build(),
    );

    _socket!
      ..on('message.created', _onMessageCreated)
      ..on('conversation.updated', _onConversationUpdated)
      ..onError((_) {})
      ..connect();
  }

  void joinConversation(String conversationId) {
    _socket?.emit('conversation.join', {'conversationId': conversationId});
  }

  void leaveConversation(String conversationId) {
    _socket?.emit('conversation.leave', {'conversationId': conversationId});
  }

  void _onMessageCreated(dynamic data) {
    if (data is! Map) return;
    try {
      final msg = ChatMessage.fromJson(Map<String, dynamic>.from(data));
      _messageController.add(msg);
    } catch (_) {}
  }

  void _onConversationUpdated(dynamic data) {
    if (data is! Map) return;
    final id = data['conversationId'] as String?;
    if (id != null) _conversationUpdatedController.add(id);
  }

  void dispose() {
    _socket?.dispose();
    _socket = null;
    _messageController.close();
    _conversationUpdatedController.close();
  }
}
