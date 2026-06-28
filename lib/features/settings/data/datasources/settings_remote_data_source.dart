import 'package:shared_preferences/shared_preferences.dart';

// Keys
const _kOrderNotif  = 'settings.orderNotifications';
const _kStockAlerts = 'settings.stockAlerts';
const _kPromoNotif  = 'settings.promoNotifications';
const _kAutoAccept  = 'settings.autoAcceptOrders';
const _kPrepTime    = 'settings.defaultPrepTimeMinutes';

class SettingsRemoteDataSource {
  const SettingsRemoteDataSource();

  Future<MerchantSettings> getSettings() async {
    final prefs = await SharedPreferences.getInstance();
    return MerchantSettings(
      orderNotifications:     prefs.getBool(_kOrderNotif)  ?? true,
      stockAlerts:            prefs.getBool(_kStockAlerts) ?? true,
      promoNotifications:     prefs.getBool(_kPromoNotif)  ?? false,
      autoAcceptOrders:       prefs.getBool(_kAutoAccept)  ?? false,
      defaultPrepTimeMinutes: prefs.getInt(_kPrepTime)     ?? 25,
    );
  }

  Future<void> updateSettings(Map<String, dynamic> body) async {
    final prefs = await SharedPreferences.getInstance();
    for (final entry in body.entries) {
      final v = entry.value;
      if (v is bool)   await prefs.setBool(entry.key, v);
      if (v is int)    await prefs.setInt(entry.key, v);
      if (v is String) await prefs.setString(entry.key, v);
    }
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
