import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/providers.dart';
import '../../../../core/errors/error_mapper.dart';
import '../../data/datasources/variant_combinations_remote_data_source.dart';
import '../../domain/entities/variant_combination.dart';

// ── Data source ───────────────────────────────────────────────────────────────

final _variantCombinationsDsProvider =
    Provider<VariantCombinationsRemoteDataSource>(
  (ref) =>
      VariantCombinationsRemoteDataSource(ref.watch(apiClientProvider)),
);

// ── State ─────────────────────────────────────────────────────────────────────

class VariantCombinationsState {
  const VariantCombinationsState({
    this.combinations = const [],
    this.isLoading = false,
    this.isSaving = false,
    this.errorMessage,
  });

  final List<VariantCombination> combinations;
  final bool isLoading;
  final bool isSaving;
  final String? errorMessage;

  VariantCombinationsState copyWith({
    List<VariantCombination>? combinations,
    bool? isLoading,
    bool? isSaving,
    String? errorMessage,
    bool clearError = false,
  }) =>
      VariantCombinationsState(
        combinations: combinations ?? this.combinations,
        isLoading: isLoading ?? this.isLoading,
        isSaving: isSaving ?? this.isSaving,
        errorMessage:
            clearError ? null : (errorMessage ?? this.errorMessage),
      );
}

// ── Controller ────────────────────────────────────────────────────────────────

class VariantCombinationsController
    extends StateNotifier<VariantCombinationsState> {
  VariantCombinationsController(this._ds, this._branchId, this._itemId)
      : super(const VariantCombinationsState()) {
    load();
  }

  final VariantCombinationsRemoteDataSource _ds;
  final String _branchId;
  final String _itemId;

  Future<void> load() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final combinations = await _ds.list(_branchId, _itemId);
      state = state.copyWith(
          isLoading: false, combinations: combinations);
    } catch (e) {
      state = state.copyWith(
          isLoading: false, errorMessage: mapError(e).message);
    }
  }

  Future<bool> create(Map<String, dynamic> body) async {
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      final combo = await _ds.create(_branchId, _itemId, body);
      state = state.copyWith(
        isSaving: false,
        combinations: [...state.combinations, combo],
      );
      return true;
    } catch (e) {
      state = state.copyWith(
          isSaving: false, errorMessage: mapError(e).message);
      return false;
    }
  }

  Future<bool> update(
      String combinationId, Map<String, dynamic> body) async {
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      final updated =
          await _ds.update(_branchId, _itemId, combinationId, body);
      state = state.copyWith(
        isSaving: false,
        combinations: state.combinations
            .map((c) => c.combinationId == combinationId ? updated : c)
            .toList(),
      );
      return true;
    } catch (e) {
      state = state.copyWith(
          isSaving: false, errorMessage: mapError(e).message);
      return false;
    }
  }

  Future<bool> toggle(String combinationId, bool isActive) async {
    final original = state.combinations;
    state = state.copyWith(
      combinations: state.combinations
          .map((c) => c.combinationId == combinationId
              ? c.copyWith(isActive: isActive)
              : c)
          .toList(),
    );
    try {
      await _ds.update(
          _branchId, _itemId, combinationId, {'isActive': isActive});
      return true;
    } catch (e) {
      state = state.copyWith(
          combinations: original, errorMessage: mapError(e).message);
      return false;
    }
  }

  Future<bool> delete(String combinationId) async {
    try {
      await _ds.delete(_branchId, _itemId, combinationId);
      state = state.copyWith(
        combinations: state.combinations
            .where((c) => c.combinationId != combinationId)
            .toList(),
      );
      return true;
    } catch (e) {
      state = state.copyWith(errorMessage: mapError(e).message);
      return false;
    }
  }
}

// ── Provider ──────────────────────────────────────────────────────────────────

typedef _ItemKey = ({String branchId, String itemId});

final variantCombinationsControllerProvider = StateNotifierProvider
    .autoDispose
    .family<VariantCombinationsController, VariantCombinationsState,
        _ItemKey>(
  (ref, key) => VariantCombinationsController(
    ref.watch(_variantCombinationsDsProvider),
    key.branchId,
    key.itemId,
  ),
);
