import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'branch_provider.dart';

/// Derives the active branch ID from [branchSelectorProvider].
/// All feature providers (menu, inventory, promotions, etc.) watch this.
final activeBranchIdProvider = Provider<AsyncValue<String>>((ref) {
  final state = ref.watch(branchSelectorProvider);
  if (state.isLoading && state.branches.isEmpty) {
    return const AsyncValue.loading();
  }
  return AsyncValue.data(state.activeBranchId);
});
