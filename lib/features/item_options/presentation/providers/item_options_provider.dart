import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/providers.dart';
import '../../../../core/errors/error_mapper.dart';
import '../../data/datasources/item_options_remote_data_source.dart';
import '../../domain/entities/item_option_group.dart';

// ── Data source ───────────────────────────────────────────────────────────────

final _itemOptionsDsProvider = Provider<ItemOptionsRemoteDataSource>(
  (ref) => ItemOptionsRemoteDataSource(ref.watch(apiClientProvider)),
);

// ── State ─────────────────────────────────────────────────────────────────────

class ItemOptionsState {
  const ItemOptionsState({
    this.groups = const [],
    this.isLoading = false,
    this.isSaving = false,
    this.errorMessage,
  });

  final List<ItemOptionGroup> groups;
  final bool isLoading;
  final bool isSaving;
  final String? errorMessage;

  ItemOptionsState copyWith({
    List<ItemOptionGroup>? groups,
    bool? isLoading,
    bool? isSaving,
    String? errorMessage,
    bool clearError = false,
  }) =>
      ItemOptionsState(
        groups: groups ?? this.groups,
        isLoading: isLoading ?? this.isLoading,
        isSaving: isSaving ?? this.isSaving,
        errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      );
}

// ── Controller ────────────────────────────────────────────────────────────────

class ItemOptionsController extends StateNotifier<ItemOptionsState> {
  ItemOptionsController(this._ds, this._branchId, this._itemId)
      : super(const ItemOptionsState()) {
    load();
  }

  final ItemOptionsRemoteDataSource _ds;
  final String _branchId;
  final String _itemId;

  Future<void> load() async {
    state = state.copyWith(isLoading: true);
    try {
      final groups = await _ds.listGroups(_branchId, _itemId);
      // Load options for each group in parallel
      final withOptions = await Future.wait(
        groups.map((g) async {
          final opts =
              await _ds.listOptions(_branchId, _itemId, g.groupId);
          return g.copyWith(options: opts);
        }),
      );
      state = state.copyWith(
          isLoading: false, groups: withOptions, clearError: true);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: mapError(e).message,
      );
    }
  }

  // ── Group CRUD ─────────────────────────────────────────────────────────────

  Future<bool> createGroup(Map<String, dynamic> body) async {
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      final group =
          await _ds.createGroup(_branchId, _itemId, body);
      final opts = <ItemOption>[];
      state = state.copyWith(
        isSaving: false,
        groups: [...state.groups, group.copyWith(options: opts)],
      );
      return true;
    } catch (e) {
      state = state.copyWith(
          isSaving: false, errorMessage: mapError(e).message);
      return false;
    }
  }

  Future<bool> updateGroup(
      String groupId, Map<String, dynamic> body) async {
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      final updated =
          await _ds.updateGroup(_branchId, _itemId, groupId, body);
      state = state.copyWith(
        isSaving: false,
        groups: state.groups.map((g) {
          if (g.groupId != groupId) return g;
          return updated.copyWith(options: g.options);
        }).toList(),
      );
      return true;
    } catch (e) {
      state = state.copyWith(
          isSaving: false, errorMessage: mapError(e).message);
      return false;
    }
  }

  Future<bool> toggleGroup(String groupId, bool isActive) async {
    final original = state.groups;
    state = state.copyWith(
      groups: state.groups
          .map((g) => g.groupId == groupId
              ? g.copyWith(isActive: isActive)
              : g)
          .toList(),
    );
    try {
      await _ds.updateGroup(
          _branchId, _itemId, groupId, {'isActive': isActive});
      return true;
    } catch (e) {
      state = state.copyWith(
          groups: original, errorMessage: mapError(e).message);
      return false;
    }
  }

  Future<bool> deleteGroup(String groupId) async {
    try {
      await _ds.deleteGroup(_branchId, _itemId, groupId);
      state = state.copyWith(
        groups: state.groups.where((g) => g.groupId != groupId).toList(),
      );
      return true;
    } catch (e) {
      state = state.copyWith(errorMessage: mapError(e).message);
      return false;
    }
  }

  // ── Option CRUD ────────────────────────────────────────────────────────────

  Future<bool> createOption(
      String groupId, Map<String, dynamic> body) async {
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      final option =
          await _ds.createOption(_branchId, _itemId, groupId, body);
      state = state.copyWith(
        isSaving: false,
        groups: state.groups.map((g) {
          if (g.groupId != groupId) return g;
          return g.copyWith(options: [...g.options, option]);
        }).toList(),
      );
      return true;
    } catch (e) {
      state = state.copyWith(
          isSaving: false, errorMessage: mapError(e).message);
      return false;
    }
  }

  Future<bool> updateOption(
      String groupId, String optionId, Map<String, dynamic> body) async {
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      final updated = await _ds.updateOption(
          _branchId, _itemId, groupId, optionId, body);
      state = state.copyWith(
        isSaving: false,
        groups: state.groups.map((g) {
          if (g.groupId != groupId) return g;
          return g.copyWith(
            options: g.options
                .map((o) => o.optionId == optionId ? updated : o)
                .toList(),
          );
        }).toList(),
      );
      return true;
    } catch (e) {
      state = state.copyWith(
          isSaving: false, errorMessage: mapError(e).message);
      return false;
    }
  }

  Future<bool> deleteOption(String groupId, String optionId) async {
    try {
      await _ds.deleteOption(_branchId, _itemId, groupId, optionId);
      state = state.copyWith(
        groups: state.groups.map((g) {
          if (g.groupId != groupId) return g;
          return g.copyWith(
            options: g.options
                .where((o) => o.optionId != optionId)
                .toList(),
          );
        }).toList(),
      );
      return true;
    } catch (e) {
      state = state.copyWith(errorMessage: mapError(e).message);
      return false;
    }
  }

  Future<bool> toggleOption(
      String groupId, String optionId, bool isActive) async {
    final original = state.groups;
    state = state.copyWith(
      groups: state.groups.map((g) {
        if (g.groupId != groupId) return g;
        return g.copyWith(
          options: g.options
              .map((o) =>
                  o.optionId == optionId ? o.copyWith(isActive: isActive) : o)
              .toList(),
        );
      }).toList(),
    );
    try {
      await _ds.updateOption(
          _branchId, _itemId, groupId, optionId, {'isActive': isActive});
      return true;
    } catch (e) {
      state = state.copyWith(
          groups: original, errorMessage: mapError(e).message);
      return false;
    }
  }
}

// ── Provider ──────────────────────────────────────────────────────────────────

// Keyed by (branchId, itemId) tuple
typedef _ItemKey = ({String branchId, String itemId});

final itemOptionsControllerProvider = StateNotifierProvider.autoDispose
    .family<ItemOptionsController, ItemOptionsState, _ItemKey>(
  (ref, key) => ItemOptionsController(
    ref.watch(_itemOptionsDsProvider),
    key.branchId,
    key.itemId,
  ),
);
