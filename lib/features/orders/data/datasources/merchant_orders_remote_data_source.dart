import '../../../../core/network/api_client.dart';
import '../../domain/entities/merchant_order.dart';

class MerchantOrdersRemoteDataSource {
  const MerchantOrdersRemoteDataSource(this._api);
  final ApiClient _api;

  Future<List<MerchantOrder>> listOrders({
    String? status,
    String? branchId,
  }) async {
    final params = <String, dynamic>{
      if (status   != null) 'status':   status,
      if (branchId != null) 'branchId': branchId,
    };
    final res = await _api.get<Map<String, dynamic>>(
      '/merchant/orders',
      queryParameters: params.isEmpty ? null : params,
    );
    final envelope = res.data ?? {};
    final raw = (envelope['data'] as List<dynamic>?) ?? [];
    return raw.map((e) => _parse(e as Map<String, dynamic>)).toList();
  }

  Future<void> acceptOrder(String orderId) =>
      _api.post<void>('/merchant/orders/$orderId/accept');

  Future<void> rejectOrder(String orderId, {String? reason}) =>
      _api.post<void>('/merchant/orders/$orderId/reject',
          data: reason != null && reason.isNotEmpty ? {'note': reason} : null);

  Future<void> markPreparing(String orderId) =>
      _api.post<void>('/merchant/orders/$orderId/preparing');

  Future<void> markReady(String orderId) =>
      _api.post<void>('/merchant/orders/$orderId/ready');

  Future<void> confirmPickup(String orderId) =>
      _api.post<void>('/merchant/orders/$orderId/confirm-pickup');

  Future<MerchantOrderDetail> getOrderDetail(String orderId) async {
    final res = await _api.get<Map<String, dynamic>>(
      '/merchant/orders/$orderId',
    );
    final envelope = res.data ?? {};
    final data = (envelope['data'] as Map<String, dynamic>?) ?? envelope;
    return MerchantOrderDetail.fromJson(data);
  }

  MerchantOrder _parse(Map<String, dynamic> json) {
    final customer  = json['customer']  as Map<String, dynamic>? ?? {};
    final address   = json['address']   as Map<String, dynamic>?;
    final rawItems  = (json['summaryItems'] as List<dynamic>?)
                      ?? (json['items'] as List<dynamic>?)
                      ?? [];
    return MerchantOrder(
      orderId:     json['orderId']   as String? ?? '',
      orderCode:   json['orderCode'] as String? ?? '',
      status:      json['status']    as String? ?? '',
      totalAmount: double.tryParse(json['totalAmount']?.toString() ?? '0') ?? 0,
      createdAt:   DateTime.tryParse(
                       (json['placedAt'] ?? json['createdAt']) as String? ?? '',
                   ) ?? DateTime.now(),
      branchName:   ((json['branch'] as Map<String, dynamic>?)?['branchName']) as String? ?? '',
      deliveryType: json['deliveryType'] as String?,
      specialNote:  json['specialNote'] as String?,
      customer: MerchantOrderCustomer(
        fullName:    customer['fullName'] as String? ?? 'Customer',
        phone:       customer['phone']   as String? ?? '',
        addressLine: address != null
            ? '${address['addressLine'] ?? ''}, ${address['township'] ?? ''}'
                .trim()
            : null,
      ),
      items: rawItems.map((i) {
        final item = i as Map<String, dynamic>;
        return MerchantOrderItem(
          name:      item['name']      as String? ?? '',
          quantity:  (item['quantity'] as num?)?.toInt() ?? 1,
          unitPrice: double.tryParse(
                  item['unitPrice']?.toString() ?? '0') ??
              0,
        );
      }).toList(),
    );
  }
}
