class Conversation {
  const Conversation({
    required this.conversationId,
    required this.orderId,
    required this.orderCode,
    required this.type,
    this.title,
    this.preview,
    required this.unreadCount,
    this.lastMessageId,
    this.lastMessageAt,
    required this.updatedAt,
  });

  final String conversationId;
  final String orderId;
  final String orderCode;
  final String type;
  final String? title;
  final String? preview;
  final int unreadCount;
  final String? lastMessageId;
  final DateTime? lastMessageAt;
  final DateTime updatedAt;

  String get displayTitle => title ?? 'Order $orderCode';

  Conversation copyWithUnreadCount(int unreadCount) => Conversation(
        conversationId: conversationId,
        orderId: orderId,
        orderCode: orderCode,
        type: type,
        title: title,
        preview: preview,
        unreadCount: unreadCount,
        lastMessageId: lastMessageId,
        lastMessageAt: lastMessageAt,
        updatedAt: updatedAt,
      );

  static Conversation fromJson(Map<String, dynamic> j) => Conversation(
        conversationId: j['id'] as String? ?? j['conversationId'] as String? ?? '',
        orderId: j['orderId'] as String? ?? '',
        orderCode: j['orderCode'] as String? ?? '',
        type: j['type'] as String? ?? '',
        title: j['title'] as String?,
        preview: (j['preview'] as Map<String, dynamic>?)?['body'] as String?,
        unreadCount: j['unreadCount'] as int? ?? 0,
        lastMessageId: j['lastMessageId'] as String?,
        lastMessageAt: j['lastMessageAt'] != null
            ? DateTime.tryParse(j['lastMessageAt'] as String)
            : null,
        updatedAt: DateTime.tryParse(j['updatedAt'] as String? ?? '') ??
            DateTime.now(),
      );
}

class ChatMessage {
  const ChatMessage({
    required this.messageId,
    required this.conversationId,
    required this.body,
    required this.isOwnMessage,
    required this.senderDisplayName,
    required this.createdAt,
    this.deletedAt,
  });

  final String messageId;
  final String conversationId;
  final String body;
  final bool isOwnMessage;
  final String? senderDisplayName;
  final DateTime createdAt;
  final DateTime? deletedAt;

  bool get isDeleted => deletedAt != null;

  static ChatMessage fromJson(Map<String, dynamic> j) => ChatMessage(
        messageId: j['id'] as String? ?? j['messageId'] as String? ?? '',
        conversationId: j['conversationId'] as String? ?? '',
        body: j['body'] as String? ?? '',
        isOwnMessage: j['isOwnMessage'] as bool? ?? false,
        senderDisplayName: j['senderDisplayName'] as String?,
        createdAt: DateTime.tryParse(j['createdAt'] as String? ?? '') ??
            DateTime.now(),
        deletedAt: j['deletedAt'] != null
            ? DateTime.tryParse(j['deletedAt'] as String)
            : null,
      );
}
