import '../../../../core/network/api_client.dart';
import '../../domain/entities/variant_combination.dart';

class VariantCombinationsRemoteDataSource {
  const VariantCombinationsRemoteDataSource(this._api);
  final ApiClient _api;

  String _base(String branchId, String itemId) =>
      '/merchant/branches/$branchId/menu/items/$itemId/variant-combinations';

  Future<List<VariantCombination>> list(
      String branchId, String itemId) async {
    final res = await _api.get<dynamic>(_base(branchId, itemId));
    final raw = res.data;
    final List<dynamic> list;
    if (raw is Map<String, dynamic> && raw['data'] is List) {
      list = raw['data'] as List<dynamic>;
    } else if (raw is List<dynamic>) {
      list = raw;
    } else {
      list = [];
    }
    return list
        .map((e) =>
            VariantCombination.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<VariantCombination> create(
      String branchId, String itemId, Map<String, dynamic> body) async {
    final res = await _api.post<Map<String, dynamic>>(
        _base(branchId, itemId), data: body);
    final data = res.data!;
    return VariantCombination.fromJson(
        data['data'] as Map<String, dynamic>? ?? data);
  }

  Future<VariantCombination> update(String branchId, String itemId,
      String combinationId, Map<String, dynamic> body) async {
    final res = await _api.patch<Map<String, dynamic>>(
        '${_base(branchId, itemId)}/$combinationId', data: body);
    final data = res.data!;
    return VariantCombination.fromJson(
        data['data'] as Map<String, dynamic>? ?? data);
  }

  Future<void> delete(
      String branchId, String itemId, String combinationId) =>
      _api.delete<void>('${_base(branchId, itemId)}/$combinationId');
}
