import 'dart:async';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class TokenStorage {
  static const _accessKey  = 'merchant_access_token';
  static const _refreshKey = 'merchant_refresh_token';

  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  // Broadcast when tokens are cleared externally (e.g. by refresh interceptor)
  final _clearedController = StreamController<void>.broadcast();
  Stream<void> get onCleared => _clearedController.stream;

  Future<String?> getAccessToken()  => _storage.read(key: _accessKey);
  Future<String?> getRefreshToken() => _storage.read(key: _refreshKey);

  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await Future.wait([
      _storage.write(key: _accessKey,  value: accessToken),
      _storage.write(key: _refreshKey, value: refreshToken),
    ]);
  }

  Future<bool> hasTokens() async {
    final token = await _storage.read(key: _accessKey);
    return token != null && token.isNotEmpty;
  }

  Future<void> clearAll({bool notify = false}) async {
    await _storage.deleteAll();
    if (notify) _clearedController.add(null);
  }

  void dispose() => _clearedController.close();
}
