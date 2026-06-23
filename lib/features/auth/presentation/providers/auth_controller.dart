import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/providers.dart';
import '../../../../core/errors/error_mapper.dart';
import '../../../../core/storage/token_storage.dart';
import '../../data/datasources/auth_remote_data_source.dart';
import '../../domain/entities/merchant_session.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

class AuthState {
  const AuthState({
    this.status = AuthStatus.unknown,
    this.session,
    this.errorMessage,
    this.isLoading = false,
  });

  final AuthStatus status;
  final MerchantSession? session;
  final String? errorMessage;
  final bool isLoading;

  bool get isAuthenticated => status == AuthStatus.authenticated;

  AuthState copyWith({
    AuthStatus? status,
    MerchantSession? session,
    String? errorMessage,
    bool? isLoading,
    bool clearError = false,
  }) =>
      AuthState(
        status: status ?? this.status,
        session: session ?? this.session,
        errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
        isLoading: isLoading ?? this.isLoading,
      );
}

final authRemoteDataSourceProvider = Provider<AuthRemoteDataSource>(
  (ref) => AuthRemoteDataSource(ref.watch(apiClientProvider)),
);

final authControllerProvider =
    StateNotifierProvider<AuthController, AuthState>((ref) {
  return AuthController(
    ref.watch(authRemoteDataSourceProvider),
    ref.watch(tokenStorageProvider),
  );
});

class AuthController extends StateNotifier<AuthState> {
  AuthController(this._ds, this._tokenStorage) : super(const AuthState()) {
    _restoreSession();
    _sub = _tokenStorage.onCleared.listen((_) {
      state = const AuthState(status: AuthStatus.unauthenticated);
    });
  }

  final AuthRemoteDataSource _ds;
  final TokenStorage _tokenStorage;
  late final StreamSubscription<void> _sub;

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }

  Future<void> _restoreSession() async {
    final has = await _tokenStorage.hasTokens();
    state = state.copyWith(
      status: has ? AuthStatus.authenticated : AuthStatus.unauthenticated,
    );
  }

  Future<void> login({
    required String phone,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final session = await _ds.login(phone: phone, password: password);
      await _tokenStorage.saveTokens(
        accessToken: session.accessToken,
        refreshToken: session.refreshToken,
      );
      state = state.copyWith(
        status: AuthStatus.authenticated,
        session: session,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: mapError(e).message,
      );
    }
  }

  Future<void> register({
    required String phone,
    required String password,
    required String name,
    String storeType = 'restaurant',
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final session = await _ds.register(
        phone: phone,
        password: password,
        name: name,
        storeType: storeType,
      );
      await _tokenStorage.saveTokens(
        accessToken: session.accessToken,
        refreshToken: session.refreshToken,
      );
      state = state.copyWith(
        status: AuthStatus.authenticated,
        session: session,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: mapError(e).message,
      );
    }
  }

  Future<void> signOut() async {
    final refreshToken = await _tokenStorage.getRefreshToken();
    if (refreshToken != null) {
      try {
        await _ds.logout(refreshToken);
      } catch (_) {}
    }
    await _tokenStorage.clearAll();
    state = const AuthState(status: AuthStatus.unauthenticated);
  }
}
