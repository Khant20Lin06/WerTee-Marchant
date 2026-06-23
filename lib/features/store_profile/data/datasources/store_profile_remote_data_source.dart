import '../../../../core/network/api_client.dart';
import '../../domain/entities/merchant_profile.dart';

class StoreProfileRemoteDataSource {
  const StoreProfileRemoteDataSource(this._api);
  final ApiClient _api;

  Future<MerchantProfile> getProfile() async {
    final res = await _api.get<Map<String, dynamic>>('/merchant/profile');
    return _parse(res.data?['data'] as Map<String, dynamic>? ?? res.data ?? {});
  }

  Future<MerchantProfile> updateProfile({
    String? name,
    String? supportPhone,
    String? storeType,
  }) async {
    final body = <String, dynamic>{
      if (name != null && name.isNotEmpty) 'name': name,
      if (supportPhone != null) 'supportPhone': supportPhone,
      if (storeType != null && storeType.isNotEmpty) 'storeType': storeType,
    };
    final res = await _api.patch<Map<String, dynamic>>(
      '/merchant/profile',
      data: body,
    );
    return _parse(res.data?['data'] as Map<String, dynamic>? ?? res.data ?? {});
  }

  MerchantProfile _parse(Map<String, dynamic> j) => MerchantProfile(
        merchantId:   j['id']           as String? ?? '',
        name:         j['name']         as String? ?? '',
        phone:        j['phone']        as String? ?? '',
        storeType:    j['storeType']    as String? ?? '',
        status:       j['status']       as String? ?? '',
        supportPhone: j['supportPhone'] as String?,
      );
}
