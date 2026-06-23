import '../../../../core/network/api_client.dart';
import '../../domain/entities/inventory_item.dart';

class InventoryRemoteDataSource {
  const InventoryRemoteDataSource(this._api);
  final ApiClient _api;

  // GET /merchant/branches/:branchId/inventory/overview
  // Returns: { branchId, branchName, township, totals: {...}, attentionItems: [...], attentionOptions: [...] }
  Future<InventoryOverview> getOverview(String branchId) async {
    final res = await _api.get<Map<String, dynamic>>(
      '/merchant/branches/$branchId/inventory/overview',
    );
    final payload = res.data ?? {};
    // Unwrap TransformInterceptor envelope
    final data = payload.containsKey('data')
        ? (payload['data'] as Map<String, dynamic>? ?? payload)
        : payload;

    final totals = data['totals'] as Map<String, dynamic>? ?? {};
    final rawItems = (data['attentionItems'] as List<dynamic>?) ?? [];

    return InventoryOverview(
      trackedItemCount: (totals['trackedItemCount'] as num?)?.toInt() ?? 0,
      lowStockItemCount: (totals['lowStockItemCount'] as num?)?.toInt() ?? 0,
      outOfStockItemCount: (totals['outOfStockItemCount'] as num?)?.toInt() ?? 0,
      attentionItems: rawItems
          .map((e) => _parseItem(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Future<void> adjustStock(
      String branchId, String itemId, int delta, String reason) async {
    await _api.post<void>(
      '/merchant/branches/$branchId/menu/items/$itemId/inventory-adjustments',
      data: {
        'delta': delta,
        'reasonCode': reason,
      },
    );
  }

  Future<void> setStock(
      String branchId, String itemId, int currentStock, int quantity, String reason) async {
    final delta = quantity - currentStock;
    if (delta == 0) return;
    await _api.post<void>(
      '/merchant/branches/$branchId/menu/items/$itemId/inventory-adjustments',
      data: {
        'delta': delta,
        'reasonCode': reason,
      },
    );
  }

  InventoryItem _parseItem(Map<String, dynamic> j) => InventoryItem(
        itemId: j['itemId'] as String? ?? '',
        name: j['name'] as String? ?? '',
        currentStock: (j['stockQuantity'] as num?)?.toInt() ?? 0,
        unit: 'pcs',
        lowStockThreshold: (j['lowStockThreshold'] as num?)?.toInt() ?? 5,
        categoryName: j['categoryName'] as String? ?? '',
        attentionLevel: j['attentionLevel'] as String? ?? '',
      );
}

class InventoryOverview {
  const InventoryOverview({
    required this.trackedItemCount,
    required this.lowStockItemCount,
    required this.outOfStockItemCount,
    required this.attentionItems,
  });
  final int trackedItemCount;
  final int lowStockItemCount;
  final int outOfStockItemCount;
  final List<InventoryItem> attentionItems;
}
