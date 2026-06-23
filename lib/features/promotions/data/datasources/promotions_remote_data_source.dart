import '../../../../core/network/api_client.dart';
import '../../domain/entities/promotion.dart';

class PromotionsRemoteDataSource {
  const PromotionsRemoteDataSource(this._api);
  final ApiClient _api;

  Future<List<Promotion>> listPromotions(String branchId) async {
    final res = await _api
        .get<Map<String, dynamic>>('/merchant/branches/$branchId/promotions');
    final list = (res.data?['data'] ?? res.data) as List<dynamic>? ?? [];
    return list
        .map((e) => Promotion.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Promotion> createPromotion(
    String branchId,
    Map<String, dynamic> body,
  ) async {
    final res = await _api.post<Map<String, dynamic>>(
      '/merchant/branches/$branchId/promotions',
      data: body,
    );
    return Promotion.fromJson(res.data!['data'] as Map<String, dynamic>? ?? res.data!);
  }

  Future<void> deletePromotion(String branchId, String promotionId) async {
    await _api.delete<void>(
      '/merchant/branches/$branchId/promotions/$promotionId',
    );
  }

  Future<Promotion> updatePromotion(
    String branchId,
    String promotionId,
    Map<String, dynamic> body,
  ) async {
    final res = await _api.patch<Map<String, dynamic>>(
      '/merchant/branches/$branchId/promotions/$promotionId',
      data: body,
    );
    return Promotion.fromJson(res.data!['data'] as Map<String, dynamic>? ?? res.data!);
  }
}
