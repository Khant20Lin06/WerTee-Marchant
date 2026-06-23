import '../../../../core/network/api_client.dart';

class SettingsRemoteDataSource {
  const SettingsRemoteDataSource(this._api);
  final ApiClient _api;

  Future<MerchantSettings> getSettings() async {
    final res = await _api.get<Map<String, dynamic>>('/merchant/settings');
    return MerchantSettings.fromJson(
        res.data?['data'] as Map<String, dynamic>? ?? {});
  }

  Future<void> updateSettings(Map<String, dynamic> body) async {
    await _api.patch<Map<String, dynamic>>('/merchant/settings', data: body);
  }

  Future<void> updatePrepTime(int minutes) async {
    await _api.patch<Map<String, dynamic>>(
      '/merchant/settings',
      data: {'defaultPrepTimeMinutes': minutes},
    );
  }
}

class MerchantSettings {
  const MerchantSettings({
    this.orderNotifications = true,
    this.stockAlerts = true,
    this.promoNotifications = false,
    this.autoAcceptOrders = false,
    this.defaultPrepTimeMinutes = 25,
  });

  final bool orderNotifications;
  final bool stockAlerts;
  final bool promoNotifications;
  final bool autoAcceptOrders;
  final int defaultPrepTimeMinutes;

  factory MerchantSettings.fromJson(Map<String, dynamic> j) =>
      MerchantSettings(
        orderNotifications:     j['orderNotifications']     as bool? ?? true,
        stockAlerts:            j['stockAlerts']            as bool? ?? true,
        promoNotifications:     j['promoNotifications']     as bool? ?? false,
        autoAcceptOrders:       j['autoAcceptOrders']       as bool? ?? false,
        defaultPrepTimeMinutes: (j['defaultPrepTimeMinutes'] as num?)?.toInt() ?? 25,
      );

  MerchantSettings copyWith({
    bool? orderNotifications,
    bool? stockAlerts,
    bool? promoNotifications,
    bool? autoAcceptOrders,
    int? defaultPrepTimeMinutes,
  }) =>
      MerchantSettings(
        orderNotifications:     orderNotifications     ?? this.orderNotifications,
        stockAlerts:            stockAlerts            ?? this.stockAlerts,
        promoNotifications:     promoNotifications     ?? this.promoNotifications,
        autoAcceptOrders:       autoAcceptOrders       ?? this.autoAcceptOrders,
        defaultPrepTimeMinutes: defaultPrepTimeMinutes ?? this.defaultPrepTimeMinutes,
      );
}
