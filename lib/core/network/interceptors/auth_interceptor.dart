import 'dart:async';
import 'package:dio/dio.dart';
import '../../storage/token_storage.dart';

class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._storage, this._dio);

  final TokenStorage _storage;
  final Dio _dio;

  bool _refreshing = false;
  final List<Completer<String>> _queue = [];

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await _storage.getAccessToken();
    if (token != null) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final statusCode = err.response?.statusCode;
    final path = err.requestOptions.path;

    // Only intercept 401s that are not from the refresh endpoint itself
    if (statusCode != 401 || path.contains('/auth/refresh')) {
      handler.next(err);
      return;
    }

    // Don't retry a request that already went through refresh once
    if (err.requestOptions.extra['_retried'] == true) {
      handler.next(err);
      return;
    }

    if (_refreshing) {
      // Park this request until the in-flight refresh resolves
      final completer = Completer<String>();
      _queue.add(completer);
      try {
        final newToken = await completer.future;
        final retried = await _retryWith(err.requestOptions, newToken);
        handler.resolve(retried);
      } catch (_) {
        handler.next(err);
      }
      return;
    }

    _refreshing = true;
    try {
      final newToken = await _doRefresh();
      _drainQueue(newToken);
      final retried = await _retryWith(err.requestOptions, newToken);
      handler.resolve(retried);
    } catch (_) {
      _failQueue();
      // Refresh failed — clear tokens and notify listeners (e.g. AuthController)
      await _storage.clearAll(notify: true);
      handler.next(err);
    } finally {
      _refreshing = false;
    }
  }

  Future<String> _doRefresh() async {
    final refreshToken = await _storage.getRefreshToken();
    if (refreshToken == null) throw Exception('No refresh token');

    final res = await _dio.post<Map<String, dynamic>>(
      '/auth/refresh',
      data: {'refreshToken': refreshToken},
      options: Options(extra: {'_retried': true}),
    );

    final raw = res.data ?? {};
    // Backend wraps responses: { success: true, data: { accessToken, refreshToken } }
    final body = raw.containsKey('data')
        ? (raw['data'] as Map<String, dynamic>? ?? raw)
        : raw;
    final newAccess = body['accessToken'] as String?;
    final newRefresh = body['refreshToken'] as String?;
    if (newAccess == null || newRefresh == null) {
      throw Exception('Invalid refresh response');
    }

    await _storage.saveTokens(
      accessToken: newAccess,
      refreshToken: newRefresh,
    );
    return newAccess;
  }

  Future<Response<dynamic>> _retryWith(
    RequestOptions options,
    String token,
  ) {
    options.headers['Authorization'] = 'Bearer $token';
    options.extra['_retried'] = true;
    return _dio.fetch<dynamic>(options);
  }

  void _drainQueue(String newToken) {
    for (final c in _queue) {
      c.complete(newToken);
    }
    _queue.clear();
  }

  void _failQueue() {
    for (final c in _queue) {
      c.completeError(Exception('Token refresh failed'));
    }
    _queue.clear();
  }
}
