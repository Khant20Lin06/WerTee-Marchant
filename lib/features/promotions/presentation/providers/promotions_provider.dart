import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/providers.dart';
import '../../../../core/errors/error_mapper.dart';
import '../../../../shared/providers/active_branch_provider.dart';
import '../../data/datasources/promotions_remote_data_source.dart';
import '../../domain/entities/promotion.dart';

// ── Data source ───────────────────────────────────────────────────────────────

final _promotionsDsProvider = Provider<PromotionsRemoteDataSource>(
  (ref) => PromotionsRemoteDataSource(ref.watch(apiClientProvider)),
);

// ── State ─────────────────────────────────────────────────────────────────────

class PromotionsState {
  const PromotionsState({
    this.promotions = const [],
    this.isLoading = false,
    this.errorMessage,
  });
  final List<Promotion> promotions;
  final bool isLoading;
  final String? errorMessage;

  PromotionsState copyWith({
    List<Promotion>? promotions,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) =>
      PromotionsState(
        promotions: promotions ?? this.promotions,
        isLoading: isLoading ?? this.isLoading,
        errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      );
}

// ── Controller ────────────────────────────────────────────────────────────────

class PromotionsController extends StateNotifier<PromotionsState> {
  PromotionsController(this._ds, this._branchId)
      : super(const PromotionsState()) {
    load();
  }

  final PromotionsRemoteDataSource _ds;
  final String _branchId;

  Future<void> load() async {
    if (_branchId.isEmpty) return;
    state = state.copyWith(isLoading: true);
    try {
      final list = await _ds.listPromotions(_branchId);
      state = state.copyWith(isLoading: false, promotions: list);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to load promotions',
      );
    }
  }

  Future<void> create(Map<String, dynamic> body) async {
    try {
      final promo = await _ds.createPromotion(_branchId, body);
      state = state.copyWith(
        promotions: [promo, ...state.promotions],
      );
    } catch (e) {
      state = state.copyWith(errorMessage: 'Failed to create promotion');
    }
  }

  Future<void> toggle(String promotionId, bool isActive) async {
    // optimistic
    final original = state.promotions;
    state = state.copyWith(
      promotions: state.promotions
          .map((p) =>
              p.promotionId == promotionId ? _setActive(p, isActive) : p)
          .toList(),
    );
    try {
      await _ds.updatePromotion(_branchId, promotionId, {'isActive': isActive});
    } catch (_) {
      state = state.copyWith(promotions: original);
    }
  }

  Future<void> edit(String promotionId, Map<String, dynamic> body) async {
    final original = state.promotions;
    try {
      final updated = await _ds.updatePromotion(_branchId, promotionId, body);
      state = state.copyWith(
        promotions: state.promotions
            .map((p) => p.promotionId == promotionId ? updated : p)
            .toList(),
      );
    } catch (e) {
      state = state.copyWith(
        promotions: original,
        errorMessage: mapError(e).message,
      );
    }
  }

  Future<bool> delete(String promotionId) async {
    final original = state.promotions;
    state = state.copyWith(
      promotions:
          state.promotions.where((p) => p.promotionId != promotionId).toList(),
    );
    try {
      await _ds.deletePromotion(_branchId, promotionId);
      return true;
    } catch (e) {
      state = state.copyWith(
        promotions: original,
        errorMessage: mapError(e).message,
      );
      return false;
    }
  }

  Promotion _setActive(Promotion p, bool isActive) => Promotion(
        promotionId: p.promotionId,
        branchId: p.branchId,
        code: p.code,
        name: p.name,
        description: p.description,
        discountType: p.discountType,
        discountValue: p.discountValue,
        minimumSubtotalAmount: p.minimumSubtotalAmount,
        maximumDiscountAmount: p.maximumDiscountAmount,
        startsAt: p.startsAt,
        endsAt: p.endsAt,
        isActive: isActive,
        createdAt: p.createdAt,
        updatedAt: p.updatedAt,
      );
}

// ── Provider ──────────────────────────────────────────────────────────────────

final promotionsControllerProvider = StateNotifierProvider.autoDispose<
    PromotionsController, PromotionsState>((ref) {
  final ds = ref.watch(_promotionsDsProvider);
  final branchAsync = ref.watch(activeBranchIdProvider);
  final branchId = branchAsync.value ?? '';
  return PromotionsController(ds, branchId);
});
