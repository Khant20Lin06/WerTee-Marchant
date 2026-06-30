import 'dart:async';

import 'package:socket_io_client/socket_io_client.dart' as io;

/// Connects to the backend `/notifications` Socket.IO namespace and
/// exposes a stream of order IDs whenever an order-related notification
/// arrives in the merchant's user room.
///
/// Backend emits `notification.created` with a `NotificationCenterEntity`
/// payload that contains `orderId` when an order status changes.
///
/// [tokenProvider] is called on every (re)connect so the socket always
/// authenticates with a fresh access token.
class OrderSocketService {
  OrderSocketService({
    required String wsBaseUrl,
    required Future<String?> Function() tokenProvider,
  })  : _wsBaseUrl = wsBaseUrl,
        _tokenProvider = tokenProvider;

  final String _wsBaseUrl;
  final Future<String?> Function() _tokenProvider;

  io.Socket? _socket;
  final _orderUpdateController = StreamController<String>.broadcast();

  /// Emits the orderId whenever an order-related notification arrives.
  Stream<String> get orderUpdates => _orderUpdateController.stream;

  bool get isConnected => _socket?.connected ?? false;

  Future<void> connect() async {
    if (_socket != null) return;

    final token = await _tokenProvider();
    if (token == null || token.isEmpty) return;

    _socket = io.io(
      '$_wsBaseUrl/notifications',
      io.OptionBuilder()
          .setTransports(['websocket'])
          .disableAutoConnect()
          .setAuth({'token': token})
          .setReconnectionAttempts(10)
          .setReconnectionDelay(3000)
          .build(),
    );

    _socket!
      ..on('notification.created', _onNotification)
      ..on('reconnect', (_) => _refreshAuth())
      ..onError((_) {/* silent — 30s poll is the fallback */})
      ..connect();
  }

  void _onNotification(dynamic data) {
    if (data is! Map) return;
    final orderId = data['orderId'] as String?;
    if (orderId != null) {
      _orderUpdateController.add(orderId);
    }
  }

  Future<void> _refreshAuth() async {
    final token = await _tokenProvider();
    if (token != null && token.isNotEmpty) {
      _socket?.auth = {'token': token};
    }
  }

  void dispose() {
    _socket?.dispose();
    _socket = null;
    _orderUpdateController.close();
  }
}
