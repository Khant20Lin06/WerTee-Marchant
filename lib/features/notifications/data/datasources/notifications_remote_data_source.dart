import '../../../../core/network/api_client.dart';
import '../../domain/entities/notification_item.dart';

class NotificationsPage {
  const NotificationsPage({
    required this.items,
    required this.nextCursor,
    required this.hasMore,
  });

  final List<NotificationItem> items;
  final String? nextCursor;
  final bool hasMore;
}

class NotificationsRemoteDataSource {
  const NotificationsRemoteDataSource(this._api);
  final ApiClient _api;

  /// Backend uses cursor-based pagination (`GET /notifications`), not
  /// offset/page — the DTO rejects unknown query params like `page`.
  Future<NotificationsPage> list({String? cursor, int limit = 20}) async {
    final res = await _api.get<dynamic>(
      '/notifications',
      queryParameters: {
        if (cursor != null) 'cursor': cursor,
        'limit': limit,
      },
    );
    final raw = res.data;
    final List<dynamic> items;
    if (raw is Map<String, dynamic> && raw['data'] is List) {
      items = raw['data'] as List<dynamic>;
    } else if (raw is List<dynamic>) {
      items = raw;
    } else {
      items = [];
    }
    final parsed = items
        .map((e) => NotificationItem.fromJson(e as Map<String, dynamic>))
        .toList();
    final hasMore = parsed.length >= limit;
    return NotificationsPage(
      items: parsed,
      nextCursor: hasMore ? parsed.lastOrNull?.notificationId : null,
      hasMore: hasMore,
    );
  }

  Future<void> markRead(String notificationId) async {
    await _api.post<void>('/notifications/$notificationId/read');
  }
}

extension on List<NotificationItem> {
  NotificationItem? get lastOrNull => isEmpty ? null : last;
}
