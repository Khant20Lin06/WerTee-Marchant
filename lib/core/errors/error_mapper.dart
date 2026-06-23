import 'package:dio/dio.dart';
import 'failure.dart';

Failure mapError(Object e) {
  if (e is DioException) {
    final data = e.response?.data;
    if (data is Map) {
      final msg = data['error']?['message'] ?? data['message'];
      if (msg is String && msg.isNotEmpty) return Failure(msg);
    }
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
        return const Failure('Connection timed out. Check your network.');
      case DioExceptionType.connectionError:
        return const Failure('Cannot reach server. Check your network.');
      default:
        return Failure(e.message ?? 'Network error.');
    }
  }
  return Failure(e.toString());
}
