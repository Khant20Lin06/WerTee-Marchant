import '../../../../core/network/api_client.dart';
import '../../../../shared/providers/branch_provider.dart';

class AvailabilityRemoteDataSource {
  const AvailabilityRemoteDataSource(this._api);
  final ApiClient _api;

  Future<Branch> getBranch(String branchId) async {
    final res = await _api.get<Map<String, dynamic>>(
      '/merchant/branches/$branchId',
    );
    final envelope = res.data ?? {};
    final data =
        (envelope['data'] as Map<String, dynamic>?) ?? envelope;
    return Branch.fromJson(data);
  }

  Future<Branch> setStatus(String branchId, {required bool open}) async {
    final res = await _api.patch<Map<String, dynamic>>(
      '/merchant/branches/$branchId',
      data: {'status': open ? 'ACTIVE' : 'INACTIVE'},
    );
    final envelope = res.data ?? {};
    final data =
        (envelope['data'] as Map<String, dynamic>?) ?? envelope;
    return Branch.fromJson(data);
  }

  Future<Branch> saveSchedule(
      String branchId, Map<String, dynamic> hoursJson) async {
    final res = await _api.patch<Map<String, dynamic>>(
      '/merchant/branches/$branchId',
      data: {'operatingHours': hoursJson},
    );
    final envelope = res.data ?? {};
    final data =
        (envelope['data'] as Map<String, dynamic>?) ?? envelope;
    return Branch.fromJson(data);
  }
}
