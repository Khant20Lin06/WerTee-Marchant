import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/providers.dart';
import '../../../../core/errors/error_mapper.dart';
import '../../data/datasources/settings_remote_data_source.dart';

final settingsDataSourceProvider = Provider<SettingsRemoteDataSource>(
  (ref) => SettingsRemoteDataSource(ref.watch(apiClientProvider)),
);

// ── State ─────────────────────────────────────────────────────────────────────

class SettingsState {
  const SettingsState({
    this.settings = const MerchantSettings(),
    this.isLoading = false,
    this.isSaving = false,
    this.errorMessage,
  });

  final MerchantSettings settings;
  final bool isLoading;
  final bool isSaving;
  final String? errorMessage;

  SettingsState copyWith({
    MerchantSettings? settings,
    bool? isLoading,
    bool? isSaving,
    String? errorMessage,
    bool clearError = false,
  }) =>
      SettingsState(
        settings:     settings     ?? this.settings,
        isLoading:    isLoading    ?? this.isLoading,
        isSaving:     isSaving     ?? this.isSaving,
        errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      );
}

// ── Provider ──────────────────────────────────────────────────────────────────

final settingsControllerProvider =
    StateNotifierProvider<SettingsController, SettingsState>(
  (ref) => SettingsController(ref.watch(settingsDataSourceProvider)),
);

// ── Controller ────────────────────────────────────────────────────────────────

class SettingsController extends StateNotifier<SettingsState> {
  SettingsController(this._ds) : super(const SettingsState()) {
    load();
  }

  final SettingsRemoteDataSource _ds;

  Future<void> load() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final s = await _ds.getSettings();
      state = state.copyWith(settings: s, isLoading: false);
    } catch (e) {
      // Non-fatal: keep defaults if the endpoint doesn't exist yet
      state = state.copyWith(isLoading: false);
    }
  }

  Future<void> setOrderNotifications(bool value) =>
      _updateField({'orderNotifications': value},
          state.settings.copyWith(orderNotifications: value));

  Future<void> setStockAlerts(bool value) =>
      _updateField({'stockAlerts': value},
          state.settings.copyWith(stockAlerts: value));

  Future<void> setPromoNotifications(bool value) =>
      _updateField({'promoNotifications': value},
          state.settings.copyWith(promoNotifications: value));

  Future<void> setAutoAccept(bool value) =>
      _updateField({'autoAcceptOrders': value},
          state.settings.copyWith(autoAcceptOrders: value));

  Future<void> setPrepTime(int minutes) =>
      _updateField({'defaultPrepTimeMinutes': minutes},
          state.settings.copyWith(defaultPrepTimeMinutes: minutes));

  Future<void> _updateField(
      Map<String, dynamic> body, MerchantSettings optimistic) async {
    final prev = state.settings;
    state = state.copyWith(settings: optimistic, isSaving: true, clearError: true);
    try {
      await _ds.updateSettings(body);
      state = state.copyWith(isSaving: false);
    } catch (e) {
      state = state.copyWith(
        settings: prev,
        isSaving: false,
        errorMessage: mapError(e).message,
      );
    }
  }
}
