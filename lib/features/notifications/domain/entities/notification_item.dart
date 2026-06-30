enum NotifType { order, inventory, message, system, promo }

class NotificationItem {
  const NotificationItem({
    required this.notificationId,
    required this.type,
    required this.title,
    required this.body,
    this.readAt,
    this.orderId,
    this.orderCode,
    required this.createdAt,
  });

  final String notificationId;
  final NotifType type;
  final String title;
  final String body;
  final DateTime? readAt;
  final String? orderId;
  final String? orderCode;
  final DateTime createdAt;

  bool get isRead => readAt != null;

  static NotifType _parseType(String raw) {
    switch (raw.toUpperCase()) {
      case 'ORDER_STATUS_UPDATE':
      case 'ORDER_ACCEPTED':
      case 'ORDER_CANCELLED':
        return NotifType.order;
      case 'INVENTORY_ALERT':
        return NotifType.inventory;
      case 'NEW_MESSAGE':
      case 'CONVERSATION_UPDATE':
        return NotifType.message;
      case 'PROMOTION_UPDATE':
        return NotifType.promo;
      default:
        return NotifType.system;
    }
  }

  static NotificationItem fromJson(Map<String, dynamic> j) => NotificationItem(
        notificationId: j['id'] as String? ?? j['notificationId'] as String? ?? '',
        type: _parseType(j['type'] as String? ?? ''),
        title: j['title'] as String? ?? '',
        body: j['body'] as String? ?? '',
        readAt: j['readAt'] != null
            ? DateTime.tryParse(j['readAt'] as String)
            : null,
        orderId: j['orderId'] as String?,
        orderCode: j['orderCode'] as String?,
        createdAt: DateTime.tryParse(j['createdAt'] as String? ?? '') ??
            DateTime.now(),
      );

  NotificationItem copyWith({DateTime? readAt}) => NotificationItem(
        notificationId: notificationId,
        type: type,
        title: title,
        body: body,
        readAt: readAt ?? this.readAt,
        orderId: orderId,
        orderCode: orderCode,
        createdAt: createdAt,
      );
}
