import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/providers.dart';
import '../../../../core/errors/error_mapper.dart';
import '../../data/datasources/menu_categories_remote_data_source.dart';
import '../../domain/entities/menu_category_detail.dart';

final menuCategoriesDataSourceProvider =
    Provider<MenuCategoriesRemoteDataSource>(
  (ref) => MenuCategoriesRemoteDataSource(ref.watch(apiClientProvider)),
);

// ── State ─────────────────────────────────────────────────────────────────────

class MenuCategoriesState {
  const MenuCategoriesState({
    this.categories = const [],
    this.isLoading = false,
    this.errorMessage,
  });

  final List<MenuCategoryDetail> categories;
  final bool isLoading;
  final String? errorMessage;

  MenuCategoriesState copyWith({
    List<MenuCategoryDetail>? categories,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) =>
      MenuCategoriesState(
        categories:   categories   ?? this.categories,
        isLoading:    isLoading    ?? this.isLoading,
        errorMessage: clearError   ? null : (errorMessage ?? this.errorMessage),
      );
}

// ── Provider ──────────────────────────────────────────────────────────────────

final menuCategoriesControllerProvider = StateNotifierProvider.family<
    MenuCategoriesController, MenuCategoriesState, String>(
  (ref, branchId) => MenuCategoriesController(
      ref.watch(menuCategoriesDataSourceProvider), branchId),
);

// ── Controller ────────────────────────────────────────────────────────────────

class MenuCategoriesController
    extends StateNotifier<MenuCategoriesState> {
  MenuCategoriesController(this._ds, this._branchId)
      : super(const MenuCategoriesState()) {
    load();
  }

  final MenuCategoriesRemoteDataSource _ds;
  final String _branchId;

  Future<void> load() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final cats = await _ds.list(_branchId);
      // sort by sortOrder ascending
      cats.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
      state = state.copyWith(categories: cats, isLoading: false);
    } catch (e) {
      state = state.copyWith(
          isLoading: false, errorMessage: mapError(e).message);
    }
  }

  Future<MenuCategoryDetail?> save({
    MenuCategoryDetail? existing,
    required String name,
    String? description,
    required int sortOrder,
    required bool isActive,
  }) async {
    final body = <String, dynamic>{
      'name': name,
      if (description != null && description.isNotEmpty)
        'description': description,
      'sortOrder': sortOrder,
      'isActive': isActive,
    };
    try {
      final MenuCategoryDetail saved;
      if (existing == null) {
        saved = await _ds.create(_branchId, body);
      } else {
        saved = await _ds.update(_branchId, existing.categoryId, body);
      }
      final updated = List<MenuCategoryDetail>.from(state.categories);
      if (existing == null) {
        updated.add(saved);
      } else {
        final idx =
            updated.indexWhere((c) => c.categoryId == saved.categoryId);
        if (idx != -1) updated[idx] = saved;
      }
      updated.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
      state = state.copyWith(categories: updated);
      return saved;
    } catch (e) {
      state = state.copyWith(errorMessage: mapError(e).message);
      return null;
    }
  }

  Future<bool> delete(MenuCategoryDetail cat) async {
    try {
      await _ds.delete(_branchId, cat.categoryId);
      state = state.copyWith(
        categories: state.categories
            .where((c) => c.categoryId != cat.categoryId)
            .toList(),
      );
      return true;
    } catch (e) {
      state = state.copyWith(errorMessage: mapError(e).message);
      return false;
    }
  }

  Future<void> toggleActive(MenuCategoryDetail cat) async {
    final updated = List<MenuCategoryDetail>.from(state.categories);
    final idx = updated.indexWhere((c) => c.categoryId == cat.categoryId);
    if (idx == -1) return;
    updated[idx] = cat.copyWith(isActive: !cat.isActive);
    state = state.copyWith(categories: updated);
    try {
      await _ds.update(_branchId, cat.categoryId,
          {'isActive': !cat.isActive});
    } catch (e) {
      updated[idx] = cat;
      state = state.copyWith(
        categories: List<MenuCategoryDetail>.from(updated),
        errorMessage: mapError(e).message,
      );
    }
  }
}
