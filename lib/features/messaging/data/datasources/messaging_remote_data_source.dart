import '../../../../core/network/api_client.dart';
import '../../domain/entities/conversation.dart';

class MessagingRemoteDataSource {
  const MessagingRemoteDataSource(this._api);
  final ApiClient _api;

  Future<List<Conversation>> listConversations() async {
    final res = await _api.get<dynamic>('/merchant/conversations');
    final raw = res.data;
    final List<dynamic> list;
    if (raw is Map<String, dynamic> && raw['data'] is List) {
      list = raw['data'] as List<dynamic>;
    } else if (raw is List<dynamic>) {
      list = raw;
    } else {
      list = [];
    }
    return list
        .map((e) => Conversation.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<ChatMessage>> listMessages(String conversationId) async {
    final res = await _api.get<dynamic>(
      '/merchant/conversations/$conversationId/messages',
    );
    final raw = res.data;
    // Responses are enveloped as { success, data: {...}, meta } — the
    // actual ConversationMessageListEntity (with its `messages` key)
    // lives one level down at `data`, not at the top level.
    final body = raw is Map<String, dynamic> && raw['data'] is Map<String, dynamic>
        ? raw['data'] as Map<String, dynamic>
        : raw;
    List<dynamic> msgs;
    if (body is Map<String, dynamic>) {
      msgs = body['messages'] as List<dynamic>? ?? [];
    } else if (body is List<dynamic>) {
      msgs = body;
    } else {
      msgs = [];
    }
    return msgs
        .map((e) => ChatMessage.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<ChatMessage> sendMessage(
      String conversationId, String body) async {
    final res = await _api.post<Map<String, dynamic>>(
      '/merchant/conversations/$conversationId/messages',
      data: {'body': body, 'type': 'TEXT'},
    );
    final raw = res.data;
    if (raw == null) {
      throw StateError('Empty response when sending message');
    }
    // Responses are enveloped as { success, data: {...}, meta } —
    // unwrap if present, otherwise assume the flat SentMessageEntity shape.
    final data = raw['data'] is Map<String, dynamic>
        ? raw['data'] as Map<String, dynamic>
        : raw;
    return ChatMessage(
      messageId: data['messageId'] as String? ?? data['id'] as String? ?? '',
      conversationId:
          data['conversationId'] as String? ?? conversationId,
      body: data['body'] as String? ?? body,
      isOwnMessage: true,
      senderDisplayName: null,
      createdAt: DateTime.tryParse(data['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  Future<void> markRead(String messageId) async {
    await _api.post<void>('/merchant/messages/$messageId/read');
  }
}
