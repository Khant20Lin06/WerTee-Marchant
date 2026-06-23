import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/providers.dart';
import '../../data/datasources/notifications_remote_data_source.dart';
import '../../domain/entities/notification_item.dart';

final _notifsDsProvider = Provider<NotificationsRemoteDataSource>(
  (ref) => NotificationsRemoteDataSource(ref.watch(apiClientProvider)),
);

class NotificationsState {
  const NotificationsState({
    this.items = const [],
    this.isLoading = false,
    this.errorMessage,
  });
  final List<NotificationItem> items;
  final bool isLoading;
  final String? errorMessage;

  int get unreadCount => items.where((n) => !n.isRead).length;

  NotificationsState copyWith({
    List<NotificationItem>? items,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) =>
      NotificationsState(
        items: items ?? this.items,
        isLoading: isLoading ?? this.isLoading,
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
    state = state.copyWith(isLoading: true);
    try {
      final items = await _ds.list();
      state = state.copyWith(isLoading: false, items: items, clearError: true);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to load notifications',
      );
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
