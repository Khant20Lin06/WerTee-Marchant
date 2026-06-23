import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/providers.dart';
import '../../../../core/errors/error_mapper.dart';
import '../../data/datasources/inventory_remote_data_source.dart';
import '../../domain/entities/inventory_item.dart';

final inventoryDataSourceProvider = Provider<InventoryRemoteDataSource>(
  (ref) => InventoryRemoteDataSource(ref.watch(apiClientProvider)),
);

class InventoryState {
  const InventoryState({
    this.items = const [],
    this.trackedItemCount = 0,
    this.lowStockItemCount = 0,
    this.outOfStockItemCount = 0,
    this.isLoading = false,
    this.errorMessage,
  });

  final List<InventoryItem> items;
  final int trackedItemCount;
  final int lowStockItemCount;
  final int outOfStockItemCount;
  final bool isLoading;
  final String? errorMessage;

  InventoryState copyWith({
    List<InventoryItem>? items,
    int? trackedItemCount,
    int? lowStockItemCount,
    int? outOfStockItemCount,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) =>
      InventoryState(
        items: items ?? this.items,
        trackedItemCount: trackedItemCount ?? this.trackedItemCount,
        lowStockItemCount: lowStockItemCount ?? this.lowStockItemCount,
        outOfStockItemCount: outOfStockItemCount ?? this.outOfStockItemCount,
        isLoading: isLoading ?? this.isLoading,
        errorMessage:
            clearError ? null : (errorMessage ?? this.errorMessage),
      );
}

final inventoryControllerProvider =
    StateNotifierProvider.family<InventoryController, InventoryState, String>(
  (ref, branchId) =>
      InventoryController(ref.watch(inventoryDataSourceProvider), branchId),
);

class InventoryController extends StateNotifier<InventoryState> {
  InventoryController(this._ds, this._branchId)
      : super(const InventoryState()) {
    load();
  }

  final InventoryRemoteDataSource _ds;
  final String _branchId;

  Future<void> load() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final overview = await _ds.getOverview(_branchId);
      state = state.copyWith(
        items: overview.attentionItems,
        trackedItemCount: overview.trackedItemCount,
        lowStockItemCount: overview.lowStockItemCount,
        outOfStockItemCount: overview.outOfStockItemCount,
        isLoading: false,
      );
    } catch (e) {
      state =
          state.copyWith(isLoading: false, errorMessage: mapError(e).message);
    }
  }

  Future<void> adjustStock(String itemId, int delta, String reason) async {
    try {
      await _ds.adjustStock(_branchId, itemId, delta, reason);
      final updated = state.items.map((i) {
        if (i.itemId != itemId) return i;
        return InventoryItem(
          itemId: i.itemId,
          name: i.name,
          currentStock: (i.currentStock + delta).clamp(0, 999999),
          unit: i.unit,
          lowStockThreshold: i.lowStockThreshold,
          categoryName: i.categoryName,
          attentionLevel: i.attentionLevel,
        );
      }).toList();
      state = state.copyWith(items: updated);
    } catch (e) {
      state = state.copyWith(errorMessage: mapError(e).message);
    }
  }

  Future<bool> setStock(String itemId, int quantity, String reason) async {
    final prev = List<InventoryItem>.from(state.items);
    final current = state.items.firstWhere(
      (i) => i.itemId == itemId,
      orElse: () => const InventoryItem(
        itemId: '', name: '', currentStock: 0, unit: 'pcs',
        lowStockThreshold: 0, categoryName: '', attentionLevel: '',
      ),
    );
    if (current.currentStock == quantity) return true;
    final updated = state.items.map((i) {
      if (i.itemId != itemId) return i;
      return InventoryItem(
        itemId: i.itemId,
        name: i.name,
        currentStock: quantity.clamp(0, 999999),
        unit: i.unit,
        lowStockThreshold: i.lowStockThreshold,
        categoryName: i.categoryName,
        attentionLevel: i.attentionLevel,
      );
    }).toList();
    state = state.copyWith(items: updated);
    try {
      await _ds.setStock(_branchId, itemId, current.currentStock, quantity, reason);
      return true;
    } catch (e) {
      state = state.copyWith(
        items: prev,
        errorMessage: mapError(e).message,
      );
      return false;
    }
  }
}
