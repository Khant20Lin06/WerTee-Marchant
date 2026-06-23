import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/providers.dart';
import '../../../../core/errors/error_mapper.dart';
import '../../data/datasources/menu_remote_data_source.dart';
import '../../domain/entities/menu_item.dart';

final menuDataSourceProvider = Provider<MenuRemoteDataSource>(
  (ref) => MenuRemoteDataSource(ref.watch(apiClientProvider)),
);

// ── State ─────────────────────────────────────────────────────────────────────

class MenuItemsState {
  const MenuItemsState({
    this.categories = const [],
    this.items = const [],
    this.selectedCategoryId,
    this.isLoading = false,
    this.errorMessage,
  });

  final List<MenuCategory> categories;
  final List<MenuItem> items;
  final String? selectedCategoryId;
  final bool isLoading;
  final String? errorMessage;

  List<MenuItem> get filteredItems {
    if (selectedCategoryId == null) return items;
    return items
        .where((i) => i.categoryId == selectedCategoryId)
        .toList();
  }

  MenuItemsState copyWith({
    List<MenuCategory>? categories,
    List<MenuItem>? items,
    String? selectedCategoryId,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
    bool clearCategory = false,
  }) =>
      MenuItemsState(
        categories: categories ?? this.categories,
        items: items ?? this.items,
        selectedCategoryId: clearCategory
            ? null
            : (selectedCategoryId ?? this.selectedCategoryId),
        isLoading: isLoading ?? this.isLoading,
        errorMessage:
            clearError ? null : (errorMessage ?? this.errorMessage),
      );
}

// ── Provider ──────────────────────────────────────────────────────────────────

final menuControllerProvider = StateNotifierProvider.family<
    MenuItemsController, MenuItemsState, String>(
  (ref, branchId) =>
      MenuItemsController(ref.watch(menuDataSourceProvider), branchId),
);

// ── Controller ────────────────────────────────────────────────────────────────

class MenuItemsController extends StateNotifier<MenuItemsState> {
  MenuItemsController(this._ds, this._branchId)
      : super(const MenuItemsState()) {
    load();
  }

  final MenuRemoteDataSource _ds;
  final String _branchId;

  Future<void> load() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final results = await Future.wait([
        _ds.listCategories(_branchId),
        _ds.listItems(_branchId),
      ]);
      state = state.copyWith(
        categories: results[0] as List<MenuCategory>,
        items: results[1] as List<MenuItem>,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(
          isLoading: false, errorMessage: mapError(e).message);
    }
  }

  void selectCategory(String? id) => state = state.copyWith(
        selectedCategoryId: id,
        clearCategory: id == null,
      );

  Future<void> toggleItem(String itemId, bool available) async {
    final idx = state.items.indexWhere((i) => i.itemId == itemId);
    if (idx == -1) return;
    final updated = List<MenuItem>.from(state.items);
    final old = updated[idx];
    updated[idx] = old.copyWith(isAvailable: available);
    state = state.copyWith(items: updated);
    try {
      await _ds.toggleItemAvailability(_branchId, itemId, available);
    } catch (e) {
      updated[idx] = old;
      state = state.copyWith(
        items: List<MenuItem>.from(updated),
        errorMessage: mapError(e).message,
      );
    }
  }

  Future<bool> deleteItem(String itemId) async {
    final prev = List<MenuItem>.from(state.items);
    state = state.copyWith(
      items: state.items.where((i) => i.itemId != itemId).toList(),
    );
    try {
      await _ds.deleteItem(_branchId, itemId);
      return true;
    } catch (e) {
      state = state.copyWith(
        items: prev,
        errorMessage: mapError(e).message,
      );
      return false;
    }
  }

  /// Create or update an item. Returns the saved [MenuItem].
  Future<MenuItem> saveItem({
    MenuItem? existing,
    required String name,
    required double basePrice,
    String? categoryId,
    String? description,
    String? imageUrl,
    String? sku,
    String? barcode,
    String? brand,
    bool isAvailable = true,
    bool isStockTracked = false,
    int? stockQuantity,
    int? lowStockThreshold,
  }) async {
    final body = <String, dynamic>{
      'name': name,
      'basePrice': basePrice,
      if (categoryId != null) 'categoryId': categoryId,
      if (description != null && description.isNotEmpty)
        'description': description,
      if (imageUrl != null && imageUrl.isNotEmpty) 'imageUrl': imageUrl,
      if (sku != null && sku.isNotEmpty) 'sku': sku,
      if (barcode != null && barcode.isNotEmpty) 'barcode': barcode,
      if (brand != null && brand.isNotEmpty) 'brand': brand,
      'isAvailable': isAvailable,
      'isStockTracked': isStockTracked,
      if (isStockTracked && stockQuantity != null)
        'stockQuantity': stockQuantity,
      if (isStockTracked && lowStockThreshold != null)
        'lowStockThreshold': lowStockThreshold,
    };

    final MenuItem saved;
    if (existing == null) {
      saved = await _ds.createItem(_branchId, body);
    } else {
      saved = await _ds.updateItem(_branchId, existing.itemId, body);
    }

    final updated = List<MenuItem>.from(state.items);
    if (existing == null) {
      updated.add(saved);
    } else {
      final idx = updated.indexWhere((i) => i.itemId == saved.itemId);
      if (idx != -1) updated[idx] = saved;
    }
    state = state.copyWith(items: updated);
    return saved;
  }
}
