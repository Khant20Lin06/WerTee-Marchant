import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/providers.dart';
import '../../../../core/errors/error_mapper.dart';
import '../../data/datasources/store_profile_remote_data_source.dart';
import '../../domain/entities/merchant_profile.dart';

final storeProfileDataSourceProvider =
    Provider<StoreProfileRemoteDataSource>(
  (ref) => StoreProfileRemoteDataSource(ref.watch(apiClientProvider)),
);

// ── State ─────────────────────────────────────────────────────────────────────

class StoreProfileState {
  const StoreProfileState({
    this.profile,
    this.isLoading = false,
    this.isSaving = false,
    this.errorMessage,
    this.successMessage,
  });

  final MerchantProfile? profile;
  final bool isLoading;
  final bool isSaving;
  final String? errorMessage;
  final String? successMessage;

  StoreProfileState copyWith({
    MerchantProfile? profile,
    bool? isLoading,
    bool? isSaving,
    String? errorMessage,
    String? successMessage,
    bool clearError = false,
    bool clearSuccess = false,
  }) =>
      StoreProfileState(
        profile:        profile        ?? this.profile,
        isLoading:      isLoading      ?? this.isLoading,
        isSaving:       isSaving       ?? this.isSaving,
        errorMessage:   clearError     ? null : (errorMessage   ?? this.errorMessage),
        successMessage: clearSuccess   ? null : (successMessage ?? this.successMessage),
      );
}

// ── Provider ──────────────────────────────────────────────────────────────────

final storeProfileControllerProvider =
    StateNotifierProvider<StoreProfileController, StoreProfileState>(
  (ref) => StoreProfileController(ref.watch(storeProfileDataSourceProvider)),
);

// ── Controller ────────────────────────────────────────────────────────────────

class StoreProfileController extends StateNotifier<StoreProfileState> {
  StoreProfileController(this._ds) : super(const StoreProfileState()) {
    load();
  }

  final StoreProfileRemoteDataSource _ds;

  Future<void> load() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final profile = await _ds.getProfile();
      state = state.copyWith(profile: profile, isLoading: false);
    } catch (e) {
      state = state.copyWith(
          isLoading: false, errorMessage: mapError(e).message);
    }
  }

  Future<bool> save({
    required String name,
    String? supportPhone,
    required String storeType,
  }) async {
    state = state.copyWith(isSaving: true, clearError: true, clearSuccess: true);
    try {
      final updated = await _ds.updateProfile(
        name: name,
        supportPhone: supportPhone?.isEmpty == true ? null : supportPhone,
        storeType: storeType,
      );
      state = state.copyWith(
        profile: updated,
        isSaving: false,
        successMessage: 'Profile updated successfully',
      );
      return true;
    } catch (e) {
      state = state.copyWith(
          isSaving: false, errorMessage: mapError(e).message);
      return false;
    }
  }
}
