import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api_client.dart';
import '../../core/network/dio_provider.dart';
import '../../core/storage/token_storage.dart';
import '../config/env.dart';
import '../router/app_router.dart';

final envProvider = Provider<Env>(
  (_) => throw UnimplementedError('Env must be overridden at bootstrap.'),
);

final tokenStorageProvider = Provider<TokenStorage>((_) => TokenStorage());

final dioProvider = Provider<Dio>((ref) {
  return buildDio(
    env: ref.watch(envProvider),
    tokenStorage: ref.watch(tokenStorageProvider),
  );
});

final apiClientProvider = Provider<ApiClient>(
  (ref) => ApiClient(ref.watch(dioProvider)),
);

final appRouterProvider = Provider<GoRouter>(
  (ref) => buildAppRouter(ref),
);

/// Provides the wsBaseUrl string for use in feature-level socket services.
/// Token is read async by each feature that needs a socket connection.
final wsBaseUrlProvider = Provider<String>(
  (ref) => ref.watch(envProvider).wsBaseUrl,
);
