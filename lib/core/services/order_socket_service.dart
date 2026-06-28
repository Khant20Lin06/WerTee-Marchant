import 'dart:async';

import 'package:socket_io_client/socket_io_client.dart' as io;

/// Connects to the backend `/notifications` Socket.IO namespace and
/// exposes a stream of order IDs whenever an order-related notification
/// arrives in the merchant's user room.
///
/// Backend emits `notification.created` with a `NotificationCenterEntity`
/// payload that contains `orderId` when an order status changes.
class OrderSocketService {
  OrderSocketService({
    required String wsBaseUrl,
    required String accessToken,
  })  : _wsBaseUrl = wsBaseUrl,
        _accessToken = accessToken;

  final String _wsBaseUrl;
  final String _accessToken;

  io.Socket? _socket;
  final _orderUpdateController = StreamController<String>.broadcast();

  /// Emits the orderId whenever an order-related notification arrives.
  Stream<String> get orderUpdates => _orderUpdateController.stream;

  bool get isConnected => _socket?.connected ?? false;

  void connect() {
    if (_socket != null) return;

    _socket = io.io(
      '$_wsBaseUrl/notifications',
      io.OptionBuilder()
          .setTransports(['websocket'])
          .disableAutoConnect()
          .setAuth({'token': _accessToken})
          .setReconnectionAttempts(10)
          .setReconnectionDelay(3000)
          .build(),
    );

    _socket!
      ..on('notification.created', _onNotification)
      ..onError((_) {/* silent — 30s poll is the fallback */})
      ..connect();
  }

  void _onNotification(dynamic data) {
    if (data is! Map) return;
    // Backend emits NotificationCenterEntity with `orderId` field.
    final orderId = data['orderId'] as String?;
    if (orderId != null) {
      _orderUpdateController.add(orderId);
    }
  }

  void dispose() {
    _socket?.dispose();
    _socket = null;
    _orderUpdateController.close();
  }
}
