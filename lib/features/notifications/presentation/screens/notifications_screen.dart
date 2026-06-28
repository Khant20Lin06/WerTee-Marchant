import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_colors_ext.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../app/theme/spacing.dart';
import '../../../../core/responsive/responsive_scaffold.dart';
import '../../../../shared/widgets/merchant_sidebar.dart';
import '../../domain/entities/notification_item.dart';
import '../providers/notifications_provider.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      ref.read(notificationsControllerProvider.notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state    = ref.watch(notificationsControllerProvider);
    final notifier = ref.read(notificationsControllerProvider.notifier);

    return ResponsiveScaffold(
      title: 'Notifications',
      sidebar: const MerchantSidebar(),
      topBar: _NotifTopBar(
        unread: state.unreadCount,
        onMarkAll: notifier.markAllRead,
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: notifier.load,
        child: _buildBody(context, state, notifier),
      ),
    );
  }

  Widget _buildBody(BuildContext context,
      NotificationsState state, NotificationsController notifier) {
    if (state.isLoading && state.items.isEmpty) {
      return const Center(
          child: CircularProgressIndicator(color: AppColors.primary));
    }
    if (state.errorMessage != null && state.items.isEmpty) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.wifi_off_rounded,
              size: 48, color: context.appColors.textMuted),
          const SizedBox(height: Spacing.md),
          Text(state.errorMessage!, style: AppTextStyles.body),
          const SizedBox(height: Spacing.sm),
          OutlinedButton(
              onPressed: notifier.load, child: const Text('Retry')),
        ]),
      );
    }
    if (state.items.isEmpty) {
      return const _EmptyState();
    }
    final itemCount = state.items.length + (state.hasMore ? 1 : 0);
    return ListView.separated(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(vertical: Spacing.xs),
      itemCount: itemCount,
      separatorBuilder: (ctx, __) =>
          Divider(height: 1, color: ctx.appColors.border),
      itemBuilder: (_, i) {
        if (i == state.items.length) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: Spacing.base),
            child: Center(
              child: CircularProgressIndicator(
                  color: AppColors.primary, strokeWidth: 2),
            ),
          );
        }
        return _NotifTile(
          notif: state.items[i],
          onTap: () => notifier.markRead(state.items[i].notificationId),
        );
      },
    );
  }
}

// ── Top bar ───────────────────────────────────────────────────────────────────

class _NotifTopBar extends StatelessWidget implements PreferredSizeWidget {
  const _NotifTopBar({required this.unread, required this.onMarkAll});
  final int unread;
  final VoidCallback onMarkAll;

  @override
  Size get preferredSize => const Size.fromHeight(56);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: preferredSize.height + MediaQuery.of(context).padding.top,
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top,
        left: Spacing.screenH,
        right: Spacing.screenH,
      ),
      color: context.appColors.bg,
      child: Row(children: [
        const Text('Notifications', style: AppTextStyles.title),
        if (unread > 0) ...[
          const SizedBox(width: Spacing.sm),
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: Spacing.sm, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(Spacing.radiusPill),
            ),
            child: Text('$unread',
                style: AppTextStyles.eyebrow
                    .copyWith(color: Colors.white, fontSize: 9)),
          ),
        ],
        const Spacer(),
        if (unread > 0)
          GestureDetector(
            onTap: onMarkAll,
            child: Text(
              'Mark all read',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ]),
    );
  }
}

// ── Notification tile ─────────────────────────────────────────────────────────

class _NotifTile extends StatelessWidget {
  const _NotifTile({required this.notif, required this.onTap});
  final NotificationItem notif;
  final VoidCallback onTap;

  IconData get _icon {
    switch (notif.type) {
      case NotifType.order:
        return Icons.receipt_long_rounded;
      case NotifType.inventory:
        return Icons.inventory_2_outlined;
      case NotifType.message:
        return Icons.chat_bubble_outline_rounded;
      case NotifType.promo:
        return Icons.local_offer_outlined;
      case NotifType.system:
        return Icons.info_outline_rounded;
    }
  }

  Color _iconColor(BuildContext context) {
    switch (notif.type) {
      case NotifType.order:
        return AppColors.primary;
      case NotifType.inventory:
        return AppColors.warning;
      case NotifType.message:
        return AppColors.success;
      case NotifType.promo:
        return AppColors.pickup;
      case NotifType.system:
        return context.appColors.textMuted;
    }
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 60) { return '${diff.inMinutes}m ago'; }
    if (diff.inHours < 24)   { return '${diff.inHours}h ago'; }
    return DateFormat('d MMM').format(dt);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final iconColor = _iconColor(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        color: notif.isRead ? Colors.transparent : c.brandMuted,
        padding: const EdgeInsets.symmetric(
            horizontal: Spacing.screenH, vertical: Spacing.md),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Icon circle
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: iconColor.withAlpha(25),
              shape: BoxShape.circle,
            ),
            child: Icon(_icon, size: 18, color: iconColor),
          ),
          const SizedBox(width: Spacing.sm),
          // Content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(
                    child: Text(
                      notif.title,
                      style: AppTextStyles.cardTitle.copyWith(
                        fontWeight: notif.isRead
                            ? FontWeight.w500
                            : FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(_timeAgo(notif.createdAt),
                      style: AppTextStyles.meta),
                ]),
                const SizedBox(height: 2),
                Text(
                  notif.body,
                  style: AppTextStyles.meta.copyWith(
                    color: notif.isRead ? c.textMuted : c.textSecondary,
                  ),
                ),
                if (notif.orderCode != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Order ${notif.orderCode}',
                    style: AppTextStyles.eyebrow.copyWith(
                      color: AppColors.primary,
                      fontSize: 9,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (!notif.isRead) ...[
            const SizedBox(width: Spacing.sm),
            Container(
              width: 8,
              height: 8,
              margin: const EdgeInsets.only(top: 4),
              decoration: const BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
              ),
            ),
          ],
        ]),
      ),
    );
  }
}

// ── Empty ─────────────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState();
  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.notifications_none_rounded,
            size: 56, color: c.textMuted.withAlpha(120)),
        const SizedBox(height: Spacing.base),
        const Text('All caught up!', style: AppTextStyles.sectionHead),
        Text('No notifications yet.',
            style: AppTextStyles.body.copyWith(color: c.textMuted)),
      ]),
    );
  }
}
