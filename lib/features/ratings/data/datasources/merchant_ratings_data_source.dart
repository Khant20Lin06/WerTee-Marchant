import '../../../../core/network/api_client.dart';
import '../../domain/entities/order_rating.dart';

class MerchantRatingsDataSource {
  const MerchantRatingsDataSource(this._api);
  final ApiClient _api;

  Future<List<OrderRating>> getOrderRatings(String orderId) async {
    final res = await _api.get<List<dynamic>>(
      '/merchant/orders/$orderId/ratings',
    );
    final list = res.data ?? [];
    return list
        .map((e) => OrderRating.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
