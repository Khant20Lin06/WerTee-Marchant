import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/providers.dart';
import '../../../../core/errors/error_mapper.dart';
import '../../data/datasources/notifications_remote_data_source.dart';
import '../../domain/entities/notification_item.dart';

final _notifsDsProvider = Provider<NotificationsRemoteDataSource>(
  (ref) => NotificationsRemoteDataSource(ref.watch(apiClientProvider)),
);

class NotificationsState {
  const NotificationsState({
    this.items = const [],
    this.isLoading = false,
    this.isLoadingMore = false,
    this.hasMore = false,
    this.nextCursor,
    this.errorMessage,
  });
  final List<NotificationItem> items;
  final bool isLoading;
  final bool isLoadingMore;
  final bool hasMore;
  final String? nextCursor;
  final String? errorMessage;

  static const _pageSize = 20;

  int get unreadCount => items.where((n) => !n.isRead).length;

  NotificationsState copyWith({
    List<NotificationItem>? items,
    bool? isLoading,
    bool? isLoadingMore,
    bool? hasMore,
    String? nextCursor,
    String? errorMessage,
    bool clearError = false,
    bool clearCursor = false,
  }) =>
      NotificationsState(
        items: items ?? this.items,
        isLoading: isLoading ?? this.isLoading,
        isLoadingMore: isLoadingMore ?? this.isLoadingMore,
        hasMore: hasMore ?? this.hasMore,
        nextCursor: clearCursor ? null : (nextCursor ?? this.nextCursor),
        errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      );
}

class NotificationsController
    extends StateNotifier<NotificationsState> {
  NotificationsController(this._ds) : super(const NotificationsState()) {
    load();
  }

  final NotificationsRemoteDataSource _ds;

  Future<void> load() async {
    state = state.copyWith(isLoading: true, clearCursor: true);
    try {
      final page = await _ds.list(limit: NotificationsState._pageSize);
      state = state.copyWith(
        isLoading: false,
        items: page.items,
        hasMore: page.hasMore,
        nextCursor: page.nextCursor,
        clearCursor: page.nextCursor == null,
        clearError: true,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: mapError(e).message,
      );
    }
  }

  Future<void> loadMore() async {
    if (state.isLoadingMore || !state.hasMore || state.nextCursor == null) {
      return;
    }
    state = state.copyWith(isLoadingMore: true);
    try {
      final page = await _ds.list(
        cursor: state.nextCursor,
        limit: NotificationsState._pageSize,
      );
      state = state.copyWith(
        items: [...state.items, ...page.items],
        isLoadingMore: false,
        hasMore: page.hasMore,
        nextCursor: page.nextCursor,
        clearCursor: page.nextCursor == null,
      );
    } catch (_) {
      state = state.copyWith(isLoadingMore: false);
    }
  }

  Future<void> markRead(String notificationId) async {
    // optimistic
    state = state.copyWith(
      items: state.items
          .map((n) => n.notificationId == notificationId
              ? n.copyWith(readAt: DateTime.now())
              : n)
          .toList(),
    );
    try {
      await _ds.markRead(notificationId);
    } catch (_) {
      // revert on failure — reload from server
      await load();
    }
  }

  Future<void> markAllRead() async {
    final unread =
        state.items.where((n) => !n.isRead).toList();
    // optimistic
    final now = DateTime.now();
    state = state.copyWith(
      items: state.items.map((n) => n.isRead ? n : n.copyWith(readAt: now)).toList(),
    );
    try {
      await Future.wait(
        unread.map((n) => _ds.markRead(n.notificationId)),
      );
    } catch (_) {
      await load();
    }
  }
}

final notificationsControllerProvider = StateNotifierProvider.autoDispose<
    NotificationsController, NotificationsState>(
  (ref) => NotificationsController(ref.watch(_notifsDsProvider)),
);
