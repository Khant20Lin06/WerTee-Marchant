import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/providers.dart';
import '../../../../core/errors/error_mapper.dart';
import '../../../../shared/providers/active_branch_provider.dart';
import '../../data/datasources/merchant_orders_remote_data_source.dart';
import '../../domain/entities/merchant_order.dart';

final merchantOrdersDataSourceProvider =
    Provider<MerchantOrdersRemoteDataSource>(
  (ref) => MerchantOrdersRemoteDataSource(ref.watch(apiClientProvider)),
);

class OrderListState {
  const OrderListState({
    this.orders = const [],
    this.isLoading = false,
    this.errorMessage,
    this.activeStatus,
    this.detail,
    this.detailLoading = false,
    this.detailError,
  });

  final List<MerchantOrder> orders;
  final bool isLoading;
  final String? errorMessage;
  final String? activeStatus;
  final MerchantOrderDetail? detail;
  final bool detailLoading;
  final String? detailError;

  List<MerchantOrder> get filtered {
    if (activeStatus == null) return orders;
    // 'DELIVERING' is a UI group — maps to both PICKED_UP and ON_THE_WAY
    if (activeStatus!.toUpperCase() == 'DELIVERING') {
      return orders
          .where((o) =>
              o.status.toUpperCase() == 'PICKED_UP' ||
              o.status.toUpperCase() == 'ON_THE_WAY')
          .toList();
    }
    // 'CONFIRMED' UI tab maps to MERCHANT_ACCEPTED backend status
    if (activeStatus!.toUpperCase() == 'CONFIRMED') {
      return orders
          .where((o) => o.status.toUpperCase() == 'MERCHANT_ACCEPTED')
          .toList();
    }
    // 'PENDING' UI tab maps to PLACED backend status
    if (activeStatus!.toUpperCase() == 'PENDING') {
      return orders
          .where((o) => o.status.toUpperCase() == 'PLACED')
          .toList();
    }
    return orders
        .where((o) => o.status.toUpperCase() == activeStatus!.toUpperCase())
        .toList();
  }

  OrderListState copyWith({
    List<MerchantOrder>? orders,
    bool? isLoading,
    String? errorMessage,
    String? activeStatus,
    bool clearError = false,
    bool clearStatus = false,
    MerchantOrderDetail? detail,
    bool? detailLoading,
    String? detailError,
    bool clearDetail = false,
    bool clearDetailError = false,
  }) =>
      OrderListState(
        orders: orders ?? this.orders,
        isLoading: isLoading ?? this.isLoading,
        errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
        activeStatus: clearStatus ? null : (activeStatus ?? this.activeStatus),
        detail: clearDetail ? null : (detail ?? this.detail),
        detailLoading: detailLoading ?? this.detailLoading,
        detailError: clearDetailError ? null : (detailError ?? this.detailError),
      );
}

final merchantOrdersControllerProvider =
    StateNotifierProvider<MerchantOrdersController, OrderListState>((ref) {
  final ds       = ref.watch(merchantOrdersDataSourceProvider);
  final branchId = ref.watch(activeBranchIdProvider).valueOrNull ?? '';
  return MerchantOrdersController(ds, branchId: branchId);
});

class MerchantOrdersController extends StateNotifier<OrderListState> {
  MerchantOrdersController(this._ds, {required this.branchId})
      : super(const OrderListState()) {
    load();
  }

  final MerchantOrdersRemoteDataSource _ds;
  final String branchId;

  Future<void> load() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final orders = await _ds.listOrders(
        branchId: branchId.isEmpty ? null : branchId,
      );
      state = state.copyWith(orders: orders, isLoading: false);
    } catch (e) {
      state = state.copyWith(
          isLoading: false, errorMessage: mapError(e).message);
    }
  }

  void setStatus(String? status) =>
      state = state.copyWith(activeStatus: status, clearStatus: status == null);

  Future<void> loadDetail(String orderId) async {
    state = state.copyWith(
        detailLoading: true, clearDetail: true, clearDetailError: true);
    try {
      final detail = await _ds.getOrderDetail(orderId);
      state = state.copyWith(detail: detail, detailLoading: false);
    } catch (e) {
      state = state.copyWith(
          detailLoading: false, detailError: mapError(e).message);
    }
  }

  Future<void> accept(String orderId) async {
    try {
      await _ds.acceptOrder(orderId);
      await load();
    } catch (e) {
      state = state.copyWith(errorMessage: mapError(e).message);
    }
  }

  Future<void> reject(String orderId) async {
    try {
      await _ds.rejectOrder(orderId);
      await load();
    } catch (e) {
      state = state.copyWith(errorMessage: mapError(e).message);
    }
  }

  Future<void> markPreparing(String orderId) async {
    try {
      await _ds.markPreparing(orderId);
      await load();
    } catch (e) {
      state = state.copyWith(errorMessage: mapError(e).message);
    }
  }

  Future<void> markReady(String orderId) async {
    try {
      await _ds.markReady(orderId);
      await load();
    } catch (e) {
      state = state.copyWith(errorMessage: mapError(e).message);
    }
  }

  Future<void> rejectWithReason(String orderId, String reason) async {
    try {
      await _ds.rejectOrder(orderId, reason: reason);
      await load();
    } catch (e) {
      state = state.copyWith(errorMessage: mapError(e).message);
    }
  }
}
