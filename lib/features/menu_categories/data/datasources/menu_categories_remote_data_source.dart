import '../../../../core/network/api_client.dart';
import '../../domain/entities/menu_category_detail.dart';

class MenuCategoriesRemoteDataSource {
  const MenuCategoriesRemoteDataSource(this._api);
  final ApiClient _api;

  Future<List<MenuCategoryDetail>> list(String branchId) async {
    final res = await _api.get<Map<String, dynamic>>(
      '/merchant/branches/$branchId/menu/categories',
    );
    final raw = (res.data?['data'] as List<dynamic>?) ?? [];
    return raw.map((e) => _parse(e as Map<String, dynamic>)).toList();
  }

  Future<MenuCategoryDetail> create(
      String branchId, Map<String, dynamic> body) async {
    final res = await _api.post<Map<String, dynamic>>(
      '/merchant/branches/$branchId/menu/categories',
      data: body,
    );
    return _parse(res.data?['data'] as Map<String, dynamic>? ?? {});
  }

  Future<MenuCategoryDetail> update(
      String branchId, String categoryId, Map<String, dynamic> body) async {
    final res = await _api.patch<Map<String, dynamic>>(
      '/merchant/branches/$branchId/menu/categories/$categoryId',
      data: body,
    );
    return _parse(res.data?['data'] as Map<String, dynamic>? ?? {});
  }

  Future<void> delete(String branchId, String categoryId) =>
      _api.delete<void>(
          '/merchant/branches/$branchId/menu/categories/$categoryId');

  MenuCategoryDetail _parse(Map<String, dynamic> j) => MenuCategoryDetail(
        categoryId:  j['id']          as String? ?? '',
        branchId:    j['branchId']    as String? ?? '',
        name:        j['name']        as String? ?? '',
        description: j['description'] as String?,
        sortOrder:   (j['sortOrder']  as num?)?.toInt() ?? 0,
        isActive:    j['isActive']    as bool? ?? true,
      );
}
