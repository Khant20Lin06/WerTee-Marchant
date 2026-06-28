import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/providers.dart';
import '../../../../core/errors/error_mapper.dart';
import '../../../../core/services/order_socket_service.dart';
import '../../../../core/storage/token_storage.dart';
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
  final ds           = ref.watch(merchantOrdersDataSourceProvider);
  final branchId     = ref.watch(activeBranchIdProvider).valueOrNull ?? '';
  final wsBaseUrl    = ref.watch(wsBaseUrlProvider);
  final tokenStorage = ref.watch(tokenStorageProvider);
  return MerchantOrdersController(
    ds,
    branchId: branchId,
    wsBaseUrl: wsBaseUrl,
    tokenStorage: tokenStorage,
  );
});

class MerchantOrdersController extends StateNotifier<OrderListState> {
  MerchantOrdersController(
    this._ds, {
    required this.branchId,
    required String wsBaseUrl,
    required TokenStorage tokenStorage,
  })  : _wsBaseUrl = wsBaseUrl,
        _tokenStorage = tokenStorage,
        super(const OrderListState()) {
    load();
    _pollTimer = Timer.periodic(const Duration(seconds: 30), (_) => _silentLoad());
    _connectSocket();
  }

  final MerchantOrdersRemoteDataSource _ds;
  final String branchId;
  final String _wsBaseUrl;
  final TokenStorage _tokenStorage;
  Timer? _pollTimer;
  OrderSocketService? _socketService;
  StreamSubscription<String>? _socketSub;

  Future<void> _connectSocket() async {
    final token = await _tokenStorage.getAccessToken();
    if (token == null || token.isEmpty || !mounted) return;

    _socketService = OrderSocketService(
      wsBaseUrl: _wsBaseUrl,
      accessToken: token,
    );
    _socketService!.connect();

    _socketSub = _socketService!.orderUpdates.listen((_) {
      if (mounted) _silentLoad();
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _socketSub?.cancel();
    _socketService?.dispose();
    super.dispose();
  }

  Future<void> _silentLoad() async {
    if (!mounted) return;
    try {
      final orders = await _ds.listOrders(
        branchId: branchId.isEmpty ? null : branchId,
      );
      if (mounted) state = state.copyWith(orders: orders);
    } catch (_) {
      // silent — don't show error during background polling
    }
  }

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

  Future<void> confirmPickup(String orderId) async {
    try {
      await _ds.confirmPickup(orderId);
      await load();
    } catch (e) {
      state = state.copyWith(errorMessage: mapError(e).message);
    }
  }
}
