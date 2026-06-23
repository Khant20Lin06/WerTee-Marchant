import '../../../../core/network/api_client.dart';
import '../../domain/entities/item_option_group.dart';

class ItemOptionsRemoteDataSource {
  const ItemOptionsRemoteDataSource(this._api);
  final ApiClient _api;

  String _groupsBase(String branchId, String itemId) =>
      '/merchant/branches/$branchId/menu/items/$itemId/option-groups';

  String _optionsBase(String branchId, String itemId, String groupId) =>
      '${_groupsBase(branchId, itemId)}/$groupId/options';

  // ── Option groups ──────────────────────────────────────────────────────────

  Future<List<ItemOptionGroup>> listGroups(
      String branchId, String itemId) async {
    final res =
        await _api.get<dynamic>(_groupsBase(branchId, itemId));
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
        .map((e) => ItemOptionGroup.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<ItemOptionGroup> createGroup(
    String branchId,
    String itemId,
    Map<String, dynamic> body,
  ) async {
    final res = await _api.post<Map<String, dynamic>>(
      _groupsBase(branchId, itemId),
      data: body,
    );
    final data = res.data!;
    return ItemOptionGroup.fromJson(
        data['data'] as Map<String, dynamic>? ?? data);
  }

  Future<ItemOptionGroup> updateGroup(
    String branchId,
    String itemId,
    String groupId,
    Map<String, dynamic> body,
  ) async {
    final res = await _api.patch<Map<String, dynamic>>(
      '${_groupsBase(branchId, itemId)}/$groupId',
      data: body,
    );
    final data = res.data!;
    return ItemOptionGroup.fromJson(
        data['data'] as Map<String, dynamic>? ?? data);
  }

  Future<void> deleteGroup(
    String branchId,
    String itemId,
    String groupId,
  ) =>
      _api.delete<void>('${_groupsBase(branchId, itemId)}/$groupId');

  // ── Options ────────────────────────────────────────────────────────────────

  Future<List<ItemOption>> listOptions(
      String branchId, String itemId, String groupId) async {
    final res = await _api.get<dynamic>(
        _optionsBase(branchId, itemId, groupId));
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
        .map((e) => ItemOption.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<ItemOption> createOption(
    String branchId,
    String itemId,
    String groupId,
    Map<String, dynamic> body,
  ) async {
    final res = await _api.post<Map<String, dynamic>>(
      _optionsBase(branchId, itemId, groupId),
      data: body,
    );
    final data = res.data!;
    return ItemOption.fromJson(
        data['data'] as Map<String, dynamic>? ?? data);
  }

  Future<ItemOption> updateOption(
    String branchId,
    String itemId,
    String groupId,
    String optionId,
    Map<String, dynamic> body,
  ) async {
    final res = await _api.patch<Map<String, dynamic>>(
      '${_optionsBase(branchId, itemId, groupId)}/$optionId',
      data: body,
    );
    final data = res.data!;
    return ItemOption.fromJson(
        data['data'] as Map<String, dynamic>? ?? data);
  }

  Future<void> deleteOption(
    String branchId,
    String itemId,
    String groupId,
    String optionId,
  ) =>
      _api.delete<void>(
          '${_optionsBase(branchId, itemId, groupId)}/$optionId');
}
