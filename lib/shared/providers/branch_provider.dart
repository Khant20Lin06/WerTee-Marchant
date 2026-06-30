import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/di/providers.dart';
import '../../features/auth/presentation/providers/auth_controller.dart';

// ── Entity ────────────────────────────────────────────────────────────────────

class DaySchedule {
  const DaySchedule({
    required this.open,
    this.openTime,
    this.closeTime,
  });

  final bool open;
  final String? openTime;
  final String? closeTime;

  static DaySchedule fromJson(Map<String, dynamic> j) => DaySchedule(
        open: j['open'] as bool? ?? false,
        openTime: j['openTime'] as String?,
        closeTime: j['closeTime'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'open': open,
        if (openTime != null) 'openTime': openTime,
        if (closeTime != null) 'closeTime': closeTime,
      };
}

typedef WeekSchedule = Map<String, DaySchedule>;

class Branch {
  const Branch({
    required this.branchId,
    required this.name,
    required this.township,
    required this.status,
    this.operatingHours,
    this.averageRating,
    this.reviewCount = 0,
  });

  final String branchId;
  final String name;
  final String township;
  final String status;
  final WeekSchedule? operatingHours;
  final double? averageRating;
  final int reviewCount;

  bool get isActive => status.toUpperCase() == 'ACTIVE';

  static Branch fromJson(Map<String, dynamic> j) {
    final rawHours = j['operatingHours'] as Map<String, dynamic>?;
    final hours = rawHours?.map(
      (k, v) => MapEntry(
        k,
        DaySchedule.fromJson(v as Map<String, dynamic>),
      ),
    );
    return Branch(
      branchId: j['id'] as String? ?? '',
      name: j['name'] as String? ?? '',
      township: j['township'] as String? ?? '',
      status: j['status'] as String? ?? '',
      operatingHours: hours,
      averageRating: (j['averageRating'] as num?)?.toDouble(),
      reviewCount: j['reviewCount'] as int? ?? 0,
    );
  }
}

// ── State ─────────────────────────────────────────────────────────────────────

class BranchSelectorState {
  const BranchSelectorState({
    this.branches = const [],
    this.activeBranchId = '',
    this.isLoading = false,
  });

  final List<Branch> branches;
  final String activeBranchId;
  final bool isLoading;

  Branch? get activeBranch =>
      branches.where((b) => b.branchId == activeBranchId).firstOrNull;

  BranchSelectorState copyWith({
    List<Branch>? branches,
    String? activeBranchId,
    bool? isLoading,
  }) =>
      BranchSelectorState(
        branches: branches ?? this.branches,
        activeBranchId: activeBranchId ?? this.activeBranchId,
        isLoading: isLoading ?? this.isLoading,
      );
}

// ── Notifier ──────────────────────────────────────────────────────────────────

class BranchSelectorNotifier extends StateNotifier<BranchSelectorState> {
  BranchSelectorNotifier(this._ref) : super(const BranchSelectorState()) {
    // Watch auth state — only load branches once authenticated.
    // If we load immediately on init, the token may not be available yet
    // and the 401 silently empties the branch list.
    _ref.listen(
      authControllerProvider,
      (_, next) {
        if (next.status == AuthStatus.authenticated) {
          load();
        } else if (next.status == AuthStatus.unauthenticated) {
          state = const BranchSelectorState();
        }
      },
      fireImmediately: true,
    );
  }

  final Ref _ref;

  Future<void> load() async {
    state = state.copyWith(isLoading: true);
    try {
      final api = _ref.read(apiClientProvider);
      final res = await api.get<dynamic>('/merchant/branches');
      final raw = res.data;
      final List<dynamic> list;
      if (raw is Map<String, dynamic> && raw['data'] is List) {
        list = raw['data'] as List<dynamic>;
      } else if (raw is List<dynamic>) {
        list = raw;
      } else {
        list = [];
      }
      final branches = list
          .map((e) => Branch.fromJson(e as Map<String, dynamic>))
          .toList();

      // Default to first active branch, fallback to first branch
      final defaultId = branches
              .where((b) => b.isActive)
              .firstOrNull
              ?.branchId ??
          branches.firstOrNull?.branchId ??
          '';

      state = state.copyWith(
        isLoading: false,
        branches: branches,
        activeBranchId: state.activeBranchId.isEmpty
            ? defaultId
            : state.activeBranchId,
      );
    } catch (_) {
      state = state.copyWith(isLoading: false);
    }
  }

  void selectBranch(String branchId) {
    state = state.copyWith(activeBranchId: branchId);
  }
}

// ── Providers ─────────────────────────────────────────────────────────────────

final branchSelectorProvider =
    StateNotifierProvider<BranchSelectorNotifier, BranchSelectorState>(
  (ref) => BranchSelectorNotifier(ref),
);
