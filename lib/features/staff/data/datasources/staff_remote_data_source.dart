import '../../../../core/network/api_client.dart';
import '../../domain/entities/staff_member.dart';

class StaffRemoteDataSource {
  const StaffRemoteDataSource(this._api);
  final ApiClient _api;

  Future<List<StaffMember>> listStaff({int page = 1, int limit = 20}) async {
    final res = await _api.get<Map<String, dynamic>>(
      '/merchant/staff',
      queryParameters: {'page': page, 'limit': limit},
    );
    final raw = (res.data?['data'] as List<dynamic>?) ?? [];
    return raw.map((e) => _parse(e as Map<String, dynamic>)).toList();
  }

  Future<StaffMember> inviteStaff({
    required String phone,
    required String displayName,
    required StaffRole role,
    required String password,
    List<String> branchIds = const [],
  }) async {
    final res = await _api.post<Map<String, dynamic>>(
      '/merchant/staff',
      data: {
        'phone': phone,
        'displayName': displayName,
        'role': _roleToString(role),
        'password': password,
        if (branchIds.isNotEmpty) 'branchIds': branchIds,
      },
    );
    return _parse(res.data!['data'] as Map<String, dynamic>);
  }

  Future<StaffMember> updateStaff(
    String staffId, {
    StaffRole? role,
    StaffStatus? status,
    List<String>? branchIds,
  }) async {
    final body = <String, dynamic>{};
    if (role != null) body['role'] = _roleToString(role);
    if (status != null) body['status'] = _statusToString(status);
    if (branchIds != null) body['branchIds'] = branchIds;

    final res = await _api.patch<Map<String, dynamic>>(
      '/merchant/staff/$staffId',
      data: body,
    );
    return _parse(res.data!['data'] as Map<String, dynamic>);
  }

  Future<void> removeStaff(String staffId) async {
    await _api.delete<void>('/merchant/staff/$staffId');
  }

  StaffMember _parse(Map<String, dynamic> j) => StaffMember(
        id: j['id'] as String? ?? '',
        userId: j['userId'] as String? ?? '',
        displayName: j['displayName'] as String? ?? '',
        phone: j['phone'] as String? ?? '',
        role: _parseRole(j['role'] as String? ?? ''),
        status: _parseStatus(j['status'] as String? ?? ''),
        branchIds: (j['branchIds'] as List<dynamic>?)
                ?.map((e) => e as String)
                .toList() ??
            [],
      );

  StaffRole _parseRole(String s) => switch (s) {
        'MANAGER' => StaffRole.manager,
        'CASHIER' => StaffRole.cashier,
        'KITCHEN' => StaffRole.kitchen,
        _ => StaffRole.cashier,
      };

  StaffStatus _parseStatus(String s) => switch (s) {
        'ACTIVE' => StaffStatus.active,
        'SUSPENDED' => StaffStatus.suspended,
        'PENDING' => StaffStatus.pending,
        _ => StaffStatus.pending,
      };

  String _roleToString(StaffRole r) => switch (r) {
        StaffRole.manager => 'MANAGER',
        StaffRole.cashier => 'CASHIER',
        StaffRole.kitchen => 'KITCHEN',
      };

  String _statusToString(StaffStatus s) => switch (s) {
        StaffStatus.active => 'ACTIVE',
        StaffStatus.suspended => 'SUSPENDED',
        StaffStatus.pending => 'PENDING',
      };
}
