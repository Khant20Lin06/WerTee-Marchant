import 'package:dio/dio.dart';

import '../../app/config/env.dart';
import '../storage/token_storage.dart';
import 'interceptors/auth_interceptor.dart';
import 'interceptors/logging_interceptor.dart';

Dio buildDio({required Env env, required TokenStorage tokenStorage}) {
  final baseOptions = BaseOptions(
    baseUrl: env.apiBaseUrl,
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 30),
    headers: const {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      'X-App-Client': 'merchant',
    },
  );

  // Raw Dio used internally by AuthInterceptor to call /auth/refresh
  // without going through the interceptor stack (avoids infinite loop).
  final rawDio = Dio(baseOptions);

  final dio = Dio(baseOptions);
  dio.interceptors.add(AuthInterceptor(tokenStorage, rawDio));
  if (env.enableDebugLogs) dio.interceptors.add(LoggingInterceptor());
  return dio;
}
