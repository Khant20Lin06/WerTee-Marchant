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
    List<dynamic> msgs;
    if (raw is Map<String, dynamic>) {
      msgs = raw['messages'] as List<dynamic>? ?? [];
    } else if (raw is List<dynamic>) {
      msgs = raw;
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
    final data = res.data!;
    // SentMessageEntity has same fields — map to ChatMessage
    return ChatMessage(
      messageId: data['messageId'] as String,
      conversationId: data['conversationId'] as String,
      body: data['body'] as String? ?? body,
      isOwnMessage: true,
      senderDisplayName: null,
      createdAt: DateTime.parse(data['createdAt'] as String),
    );
  }

  Future<void> markRead(String messageId) async {
    await _api.post<void>('/merchant/messages/$messageId/read');
  }
}
