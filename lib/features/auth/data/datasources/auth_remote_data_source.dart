import '../../../../core/network/api_client.dart';
import '../../domain/entities/merchant_session.dart';

class AuthRemoteDataSource {
  const AuthRemoteDataSource(this._api);
  final ApiClient _api;

  Future<MerchantSession> login({
    required String phone,
    required String password,
  }) async {
    final res = await _api.post<Map<String, dynamic>>(
      '/auth/login',
      data: {'phone': phone, 'password': password},
    );
    return _parseSession(res.data ?? {}, fallbackPhone: phone);
  }

  Future<MerchantSession> register({
    required String phone,
    required String password,
    required String name,
    String? supportPhone,
    String storeType = 'restaurant',
  }) async {
    final res = await _api.post<Map<String, dynamic>>(
      '/auth/register/merchant',
      data: {
        'phone': phone,
        'password': password,
        'name': name,
        if (supportPhone != null) 'supportPhone': supportPhone,
        'storeType': storeType,
      },
    );
    return _parseSession(res.data ?? {}, fallbackPhone: phone);
  }

  Future<void> logout(String refreshToken) async {
    await _api.post<void>('/auth/logout', data: {'refreshToken': refreshToken});
  }

  // Backend wraps all responses: { success: true, data: { accessToken, refreshToken, ... } }
  // actorContext: { userId, phone, role, status, merchantId, merchantStatus, ... }
  MerchantSession _parseSession(
    Map<String, dynamic> body, {
    required String fallbackPhone,
  }) {
    // Unwrap TransformInterceptor envelope if present
    final payload = body.containsKey('data')
        ? (body['data'] as Map<String, dynamic>? ?? body)
        : body;

    final actorContext =
        payload['actorContext'] as Map<String, dynamic>? ?? {};

    final rawStatus =
        (actorContext['merchantStatus'] as String?)?.toLowerCase() ?? 'pending';

    final MerchantOnboardingStatus merchantStatus;
    switch (rawStatus) {
      case 'active':
        merchantStatus = MerchantOnboardingStatus.active;
      case 'suspended':
        merchantStatus = MerchantOnboardingStatus.suspended;
      default:
        merchantStatus = MerchantOnboardingStatus.pending;
    }

    return MerchantSession(
      userId: payload['userId'] as String? ?? actorContext['userId'] as String? ?? '',
      merchantId: actorContext['merchantId'] as String? ?? '',
      displayName: actorContext['phone'] as String? ?? fallbackPhone,
      phone: actorContext['phone'] as String? ?? fallbackPhone,
      accessToken: payload['accessToken'] as String? ?? '',
      refreshToken: payload['refreshToken'] as String? ?? '',
      merchantStatus: merchantStatus,
    );
  }
}
