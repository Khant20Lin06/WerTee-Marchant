import '../../../../core/network/api_client.dart';
import '../../domain/entities/menu_item.dart';

class MenuRemoteDataSource {
  const MenuRemoteDataSource(this._api);
  final ApiClient _api;

  // ── Categories ────────────────────────────────────────────────────────────

  Future<List<MenuCategory>> listCategories(String branchId) async {
    final res = await _api.get<Map<String, dynamic>>(
      '/merchant/branches/$branchId/menu/categories',
    );
    final raw = (res.data?['data'] as List<dynamic>?) ?? [];
    return raw.map((e) => _parseCategory(e as Map<String, dynamic>)).toList();
  }

  // ── Items ─────────────────────────────────────────────────────────────────

  Future<List<MenuItem>> listItems(String branchId) async {
    final res = await _api.get<Map<String, dynamic>>(
      '/merchant/branches/$branchId/menu/items',
    );
    final raw = (res.data?['data'] as List<dynamic>?) ?? [];
    return raw.map((e) => _parseItem(e as Map<String, dynamic>)).toList();
  }

  Future<MenuItem> createItem(
      String branchId, Map<String, dynamic> body) async {
    final res = await _api.post<Map<String, dynamic>>(
      '/merchant/branches/$branchId/menu/items',
      data: body,
    );
    return _parseItem(res.data?['data'] as Map<String, dynamic>);
  }

  Future<MenuItem> updateItem(
      String branchId, String itemId, Map<String, dynamic> body) async {
    final res = await _api.patch<Map<String, dynamic>>(
      '/merchant/branches/$branchId/menu/items/$itemId',
      data: body,
    );
    return _parseItem(res.data?['data'] as Map<String, dynamic>);
  }

  Future<void> toggleItemAvailability(
      String branchId, String itemId, bool available) async {
    await _api.patch<void>(
      '/merchant/branches/$branchId/menu/items/$itemId',
      data: {'isAvailable': available},
    );
  }

  Future<void> deleteItem(String branchId, String itemId) async {
    await _api.delete<void>(
      '/merchant/branches/$branchId/menu/items/$itemId',
    );
  }

  // ── Parsers ───────────────────────────────────────────────────────────────

  MenuCategory _parseCategory(Map<String, dynamic> j) => MenuCategory(
        categoryId: j['id'] as String? ?? j['categoryId'] as String? ?? '',
        name: j['name'] as String? ?? '',
        sortOrder: (j['sortOrder'] as num?)?.toInt() ?? 0,
        isActive: j['isActive'] as bool? ?? true,
      );

  MenuItem _parseItem(Map<String, dynamic> j) => MenuItem(
        // backend returns 'id', not 'itemId'
        itemId: j['id'] as String? ?? j['itemId'] as String? ?? '',
        branchId: j['branchId'] as String? ?? '',
        categoryId: j['categoryId'] as String?,
        name: j['name'] as String? ?? '',
        description: j['description'] as String?,
        imageUrl: j['imageUrl'] as String?,
        sku: j['sku'] as String?,
        barcode: j['barcode'] as String?,
        brand: j['brand'] as String?,
        basePrice:
            double.tryParse(j['basePrice']?.toString() ?? '0') ?? 0,
        isAvailable: j['isAvailable'] as bool? ?? true,
        isStockTracked: j['isStockTracked'] as bool? ?? false,
        isInStock: j['isInStock'] as bool? ?? true,
        isLowStock: j['isLowStock'] as bool? ?? false,
        sortOrder: (j['sortOrder'] as num?)?.toInt() ?? 0,
        stockQuantity: (j['stockQuantity'] as num?)?.toInt(),
        lowStockThreshold: (j['lowStockThreshold'] as num?)?.toInt(),
      );
}
