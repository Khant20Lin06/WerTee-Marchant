import '../../../../core/network/api_client.dart';
import '../../domain/entities/notification_item.dart';

class NotificationsRemoteDataSource {
  const NotificationsRemoteDataSource(this._api);
  final ApiClient _api;

  Future<List<NotificationItem>> list({int page = 1, int limit = 20}) async {
    final res = await _api.get<dynamic>(
      '/notifications',
      queryParameters: {'page': page, 'limit': limit},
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
    return items
        .map((e) => NotificationItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> markRead(String notificationId) async {
    await _api.post<void>('/notifications/$notificationId/read');
  }
}
