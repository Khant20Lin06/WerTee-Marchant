import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_colors_ext.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../app/theme/spacing.dart';
import '../../../../core/responsive/responsive_scaffold.dart';
import '../../../../shared/widgets/merchant_sidebar.dart';
import '../../../ratings/presentation/providers/order_ratings_provider.dart';
import '../../domain/entities/merchant_order.dart';
import '../providers/merchant_orders_provider.dart';

const _kStatuses = [
  (label: 'All',        code: null),
  (label: 'Pending',    code: 'PENDING'),
  (label: 'Confirmed',  code: 'CONFIRMED'),
  (label: 'Preparing',  code: 'PREPARING'),
  (label: 'Ready',      code: 'READY'),
  (label: 'Delivering', code: 'DELIVERING'),
  (label: 'Delivered',  code: 'DELIVERED'),
  (label: 'Cancelled',  code: 'CANCELLED'),
];

class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state    = ref.watch(merchantOrdersControllerProvider);
    final notifier = ref.read(merchantOrdersControllerProvider.notifier);

    return ResponsiveScaffold(
      title: 'Orders',
      sidebar: const MerchantSidebar(),
      body: Column(
        children: [
          _FilterBar(
            activeStatus: state.activeStatus,
            onSelect: notifier.setStatus,
            orders: state.orders,
          ),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: notifier.load,
              child: _buildBody(context, ref, state),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context, WidgetRef ref, OrderListState state) {
    if (state.isLoading && state.orders.isEmpty) {
      return const Center(
          child: CircularProgressIndicator(color: AppColors.primary));
    }
    if (state.errorMessage != null && state.orders.isEmpty) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.wifi_off_rounded,
              size: 48, color: context.appColors.textMuted),
          const SizedBox(height: Spacing.md),
          Text(state.errorMessage!, style: context.tsBody),
          const SizedBox(height: Spacing.md),
          OutlinedButton(
            onPressed: () =>
                ref.read(merchantOrdersControllerProvider.notifier).load(),
            child: const Text('Retry'),
          ),
        ]),
      );
    }
    final items = state.filtered;
    if (items.isEmpty) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.receipt_long_rounded,
              size: 64, color: context.appColors.textMuted.withAlpha(80)),
          const SizedBox(height: Spacing.base),
          Text('No orders', style: context.tsSectionHead),
          const SizedBox(height: 4),
          Text('Orders will appear here',
              style: context.tsBody.copyWith(color: context.appColors.textMuted)),
        ]),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        // Card min width ~280px → fit as many as possible
        final cols = (w / 300).floor().clamp(1, 4);
        if (cols == 1) {
          return ListView.separated(
            padding: const EdgeInsets.all(Spacing.screenH),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: Spacing.md),
            itemBuilder: (ctx, i) => _OrderCard(order: items[i]),
          );
        }
        return GridView.builder(
          padding: const EdgeInsets.all(Spacing.lg),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            crossAxisSpacing: Spacing.md,
            mainAxisSpacing: Spacing.md,
            mainAxisExtent: 120,
          ),
          itemCount: items.length,
          itemBuilder: (ctx, i) => _OrderCard(order: items[i]),
        );
      },
    );
  }
}

// ── Filter bar ────────────────────────────────────────────────────────────────

class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.activeStatus,
    required this.onSelect,
    required this.orders,
  });
  final String? activeStatus;
  final void Function(String?) onSelect;
  final List<MerchantOrder> orders;

  int _countForCode(String? code) {
    if (code == null) return orders.length;
    return orders
        .where((o) => o.status.toUpperCase() == code.toUpperCase())
        .length;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Container(
      color: c.card,
      child: Column(
        children: [
          Divider(height: 1, color: c.border),
          SizedBox(
            height: 52,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                  horizontal: Spacing.lg, vertical: 8),
              itemCount: _kStatuses.length,
              separatorBuilder: (_, __) => const SizedBox(width: 6),
              itemBuilder: (_, i) {
                final s      = _kStatuses[i];
                final active = s.code == activeStatus;
                final count  = _countForCode(s.code);
                return GestureDetector(
                  onTap: () => onSelect(s.code),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 5),
                    decoration: BoxDecoration(
                      color: active
                          ? AppColors.primary
                          : c.bg,
                      borderRadius: BorderRadius.circular(Spacing.radiusPill),
                      border: Border.all(
                        color: active
                            ? AppColors.primary
                            : c.border,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          s.label,
                          style: AppTextStyles.eyebrow.copyWith(
                            color: active
                                ? Colors.white
                                : c.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                        if (count > 0) ...[
                          const SizedBox(width: 5),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 1),
                            decoration: BoxDecoration(
                              color: active
                                  ? Colors.white.withAlpha(50)
                                  : AppColors.primary.withAlpha(30),
                              borderRadius:
                                  BorderRadius.circular(Spacing.radiusPill),
                            ),
                            child: Text(
                              '$count',
                              style: AppTextStyles.meta.copyWith(
                                color: active
                                    ? Colors.white
                                    : AppColors.primary,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          Divider(height: 1, color: c.border),
        ],
      ),
    );
  }
}

// ── Order card ────────────────────────────────────────────────────────────────

class _OrderCard extends ConsumerWidget {
  const _OrderCard({required this.order});
  final MerchantOrder order;

  static Color _statusAccentColor(String s) {
    switch (s.toUpperCase()) {
      case 'PLACED':            return AppColors.warning;
      case 'MERCHANT_ACCEPTED': return AppColors.statusConfirmed;
      case 'PREPARING':         return AppColors.statusPreparing;
      case 'READY':             return AppColors.success;
      case 'RIDER_ASSIGNED':
      case 'RIDER_ACCEPTED':
      case 'PICKED_UP':
      case 'ON_THE_WAY':        return AppColors.statusDelivering;
      case 'DELIVERED':         return AppColors.success;
      case 'CANCELLED':
      case 'MERCHANT_REJECTED':
      case 'FAILED_DELIVERY':   return AppColors.danger;
      default:                  return AppColors.textMuted;
    }
  }

  static Color _statusBgColor(String s, AppColorSet c) {
    switch (s.toUpperCase()) {
      case 'PLACED':            return AppColors.statusPendingBg;
      case 'MERCHANT_ACCEPTED': return AppColors.statusConfirmedBg;
      case 'PREPARING':         return AppColors.statusPreparingBg;
      case 'READY':             return AppColors.statusReadyBg;
      case 'RIDER_ASSIGNED':
      case 'RIDER_ACCEPTED':
      case 'PICKED_UP':
      case 'ON_THE_WAY':        return AppColors.statusDeliveringBg;
      case 'DELIVERED':         return AppColors.statusDeliveredBg;
      case 'CANCELLED':
      case 'MERCHANT_REJECTED':
      case 'FAILED_DELIVERY':   return AppColors.statusCancelledBg;
      default:                  return c.subtle;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c           = context.appColors;
    final notifier    = ref.read(merchantOrdersControllerProvider.notifier);
    final accentColor = _statusAccentColor(order.status);
    final fmt         = NumberFormat('#,###', 'en');
    final itemsText   = order.items.isEmpty
        ? '—'
        : order.items.map((i) => '${i.name} ×${i.quantity}').join(', ');
    final timeLabel = _timeAgo(order.createdAt);

    return GestureDetector(
      onTap: () => _showDetail(context, order, notifier),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: c.border),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withAlpha(8),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            children: [
              // Left accent bar — stretches full card height via Positioned.fill
              Positioned(
                left: 0, top: 0, bottom: 0,
                child: Container(
                  width: 5,
                  color: accentColor,
                ),
              ),
              // Card content — determines card height naturally
              Padding(
                padding: const EdgeInsets.fromLTRB(17, 10, 12, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // ── Top row: order code + pickup badge + time ────────
                    Row(children: [
                      Text(
                        order.orderCode,
                        style: AppTextStyles.eyebrow.copyWith(
                          color: AppColors.primary,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (order.isPickup) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 1),
                          decoration: BoxDecoration(
                            color: AppColors.pickupBg,
                            borderRadius:
                                BorderRadius.circular(Spacing.radiusPill),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.shopping_bag_outlined,
                                  size: 10, color: AppColors.pickup),
                              const SizedBox(width: 3),
                              Text('Pickup',
                                  style: AppTextStyles.meta.copyWith(
                                    color: AppColors.pickup,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                  )),
                            ],
                          ),
                        ),
                      ],
                      const Spacer(),
                      Icon(Icons.access_time_rounded,
                          size: 11, color: c.textMuted),
                      const SizedBox(width: 3),
                      Text(timeLabel,
                          style: context.tsMeta.copyWith(fontSize: 11)),
                    ]),
                    const SizedBox(height: 5),

                    // ── Customer name + status badge ─────────────────────
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Text(
                            order.customer.fullName,
                            style: context.tsCardTitle.copyWith(fontSize: 14),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: _statusBgColor(order.status, c),
                            borderRadius:
                                BorderRadius.circular(Spacing.radiusPill),
                          ),
                          child: Text(
                            order.displayStatus,
                            style: context.tsMeta.copyWith(
                              color: accentColor,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),

                    // ── Items text ───────────────────────────────────────
                    Text(
                      itemsText,
                      style: context.tsMeta.copyWith(fontSize: 11),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),

                    if (order.specialNote != null &&
                        order.specialNote!.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Row(children: [
                        const Icon(Icons.sticky_note_2_outlined,
                            size: 10, color: AppColors.warning),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            order.specialNote!,
                            style: context.tsMeta.copyWith(
                                color: AppColors.warning, fontSize: 10),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ]),
                    ],

                    const SizedBox(height: 6),

                    // ── Bottom row: amount + action ──────────────────────
                    Row(
                      children: [
                        Text(
                          '${fmt.format(order.totalAmount)} MMK',
                          style: context.tsPrice.copyWith(fontSize: 14),
                        ),
                        const Spacer(),
                        ..._buildActionButtons(context, order, notifier),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildActionButtons(
      BuildContext ctx,
      MerchantOrder o,
      MerchantOrdersController notifier) {
    switch (o.status.toUpperCase()) {
      case 'PLACED':
        return [
          _ActionButton(
            label: 'Accept',
            icon: Icons.check_circle_rounded,
            color: AppColors.primary,
            onTap: () => notifier.accept(o.orderId),
          ),
          const SizedBox(width: 6),
          _ActionButton(
            label: 'Reject',
            icon: Icons.cancel_rounded,
            color: AppColors.danger,
            outline: true,
            onTap: () => _showRejectDialog(ctx, o.orderId, notifier),
          ),
        ];
      case 'MERCHANT_ACCEPTED':
        if (o.isPickup) {
          return [
            _ActionButton(
              label: 'Start Preparing',
              icon: Icons.soup_kitchen_rounded,
              color: AppColors.pickup,
              onTap: () => notifier.markPreparing(o.orderId),
            ),
          ];
        }
        return [
          const _StatusChip(
            label: 'Awaiting Rider',
            icon: Icons.pedal_bike_rounded,
            color: AppColors.textMuted,
          ),
        ];
      case 'RIDER_ACCEPTED':
        return [
          _ActionButton(
            label: 'Start Preparing',
            icon: Icons.soup_kitchen_rounded,
            color: AppColors.pickup,
            onTap: () => notifier.markPreparing(o.orderId),
          ),
        ];
      case 'PREPARING':
        return [
          _ActionButton(
            label: 'Mark Ready',
            icon: Icons.done_all_rounded,
            color: AppColors.success,
            onTap: () => notifier.markReady(o.orderId),
          ),
        ];
      case 'READY':
        if (o.isPickup) {
          return [
            _ActionButton(
              label: 'Picked Up',
              icon: Icons.shopping_bag_rounded,
              color: AppColors.success,
              onTap: () => notifier.confirmPickup(o.orderId),
            ),
          ];
        }
        return [
          const _StatusChip(
            label: 'Awaiting Rider',
            icon: Icons.pedal_bike_rounded,
            color: AppColors.success,
          ),
        ];
      case 'RIDER_ASSIGNED':
        return [
          const _StatusChip(
            label: 'Rider Assigned',
            icon: Icons.pedal_bike_rounded,
            color: AppColors.statusDelivering,
          ),
        ];
      case 'PICKED_UP':
      case 'ON_THE_WAY':
        return [
          const _StatusChip(
            label: 'On the Way',
            icon: Icons.pedal_bike_rounded,
            color: AppColors.primary,
          ),
        ];
      default:
        return [];
    }
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    return '${diff.inHours}h ago';
  }
}

// ── Reusable button widgets ───────────────────────────────────────────────────

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.icon,
    required this.color,
    this.onTap,
    this.outline = false,
  });
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;
  final bool outline;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: outline ? Colors.transparent : color,
          border: Border.all(color: color),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon,
                size: 13,
                color:
                    outline ? color : Colors.white),
            const SizedBox(width: 5),
            Text(
              label,
              style: AppTextStyles.eyebrow.copyWith(
                color: outline ? color : Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.label,
    required this.icon,
    required this.color,
  });
  final String label;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withAlpha(20),
        border: Border.all(color: color.withAlpha(60)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: AppTextStyles.meta.copyWith(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Order detail sheet ────────────────────────────────────────────────────────

void _showDetail(
    BuildContext context,
    MerchantOrder order,
    MerchantOrdersController notifier) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _OrderDetailSheet(order: order, notifier: notifier),
  );
}

class _OrderDetailSheet extends ConsumerStatefulWidget {
  const _OrderDetailSheet(
      {required this.order, required this.notifier});
  final MerchantOrder order;
  final MerchantOrdersController notifier;

  @override
  ConsumerState<_OrderDetailSheet> createState() => _OrderDetailSheetState();
}

class _OrderDetailSheetState extends ConsumerState<_OrderDetailSheet> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(merchantOrdersControllerProvider.notifier)
          .loadDetail(widget.order.orderId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final fmt    = NumberFormat('#,###', 'en');
    final color  = _OrderCard._statusAccentColor(widget.order.status);
    final pState = ref.watch(merchantOrdersControllerProvider);
    final detail = pState.detail;

    final c = context.appColors;
    return Container(
      margin: const EdgeInsets.only(top: 80),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // Handle
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 10, bottom: 4),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: c.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          // Sheet header
          Padding(
            padding: const EdgeInsets.fromLTRB(
                Spacing.screenH, 8, Spacing.screenH, 12),
            child: Row(children: [
              Container(
                width: 4,
                height: 36,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.order.orderCode,
                        style: AppTextStyles.eyebrow
                            .copyWith(color: AppColors.primary, fontSize: 12)),
                    const SizedBox(height: 3),
                    Row(children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 3),
                        decoration: BoxDecoration(
                          color: _OrderCard._statusBgColor(widget.order.status, context.appColors),
                          borderRadius:
                              BorderRadius.circular(Spacing.radiusPill),
                        ),
                        child: Text(
                          widget.order.displayStatus,
                          style: AppTextStyles.meta.copyWith(
                            color: color,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (widget.order.isPickup) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.pickupBg,
                            borderRadius:
                                BorderRadius.circular(Spacing.radiusPill),
                          ),
                          child: Text('Pickup',
                              style: AppTextStyles.meta.copyWith(
                                color: AppColors.pickup,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              )),
                        ),
                      ],
                    ]),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: c.subtle,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.close_rounded,
                      size: 16, color: c.textMuted),
                ),
              ),
            ]),
          ),
          Divider(height: 1, color: c.border),
          // Body
          Expanded(
            child: pState.detailLoading && detail == null
                ? const Center(
                    child: CircularProgressIndicator(
                        color: AppColors.primary))
                : pState.detailError != null && detail == null
                    ? _DetailError(
                        message: pState.detailError!,
                        onRetry: () => ref
                            .read(merchantOrdersControllerProvider.notifier)
                            .loadDetail(widget.order.orderId),
                      )
                    : SingleChildScrollView(
                        padding: const EdgeInsets.all(Spacing.screenH),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Customer
                            const _SectionLabel('Customer'),
                            _InfoRow(Icons.person_outline,
                                detail?.customer.fullName ??
                                    widget.order.customer.fullName),
                            _InfoRow(Icons.phone_outlined,
                                detail?.customer.phone ??
                                    widget.order.customer.phone),
                            const SizedBox(height: Spacing.base),

                            // Delivery address
                            if (detail?.deliveryAddress != null) ...[
                              const _SectionLabel('Delivery address'),
                              _InfoRow(Icons.location_on_outlined,
                                  detail!.deliveryAddress!.formatted),
                              if (detail.deliveryAddress!.landmark != null &&
                                  detail.deliveryAddress!.landmark!.isNotEmpty)
                                _InfoRow(Icons.place_outlined,
                                    'Landmark: ${detail.deliveryAddress!.landmark}'),
                              if (detail.deliveryAddress!.instructions !=
                                      null &&
                                  detail.deliveryAddress!.instructions!
                                      .isNotEmpty)
                                _InfoRow(
                                    Icons.sticky_note_2_outlined,
                                    detail.deliveryAddress!.instructions!),
                              const SizedBox(height: Spacing.base),
                            ],

                            // Items
                            const _SectionLabel('Items'),
                            if (detail != null)
                              ...detail.items
                                  .map((item) =>
                                      _DetailItemRow(item: item, fmt: fmt))
                            else
                              ...widget.order.items.map((item) => Padding(
                                    padding: const EdgeInsets.only(
                                        bottom: Spacing.xs),
                                    child: Row(children: [
                                      Expanded(
                                        child: Text(
                                            '${item.name}  ×${item.quantity}',
                                            style: context.tsBody),
                                      ),
                                      Text(
                                          '${fmt.format(item.unitPrice * item.quantity)} MMK',
                                          style: context.tsCardTitle),
                                    ]),
                                  )),
                            Divider(
                                color: c.border, height: Spacing.lg),
                            Row(children: [
                              Expanded(
                                  child: Text('Total',
                                      style: context.tsSectionHead)),
                              Text(
                                  '${fmt.format(detail?.totalAmount ?? widget.order.totalAmount)} MMK',
                                  style: context.tsPrice),
                            ]),

                            // Special note
                            if ((detail?.specialNote ??
                                        widget.order.specialNote) !=
                                    null &&
                                (detail?.specialNote ??
                                        widget.order.specialNote)!
                                    .isNotEmpty) ...[
                              const SizedBox(height: Spacing.base),
                              const _SectionLabel('Special note'),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(Spacing.md),
                                decoration: BoxDecoration(
                                  color: c.warningBg,
                                  borderRadius: BorderRadius.circular(
                                      Spacing.radiusMd),
                                  border: Border.all(
                                      color:
                                          AppColors.warning.withAlpha(60)),
                                ),
                                child: Text(
                                    (detail?.specialNote ??
                                        widget.order.specialNote)!,
                                    style: AppTextStyles.body.copyWith(
                                        color: AppColors.warning)),
                              ),
                            ],

                            // Timeline
                            if (detail != null &&
                                detail.timeline.isNotEmpty) ...[
                              const SizedBox(height: Spacing.base),
                              const _SectionLabel('Timeline'),
                              _TimelineWidget(entries: detail.timeline),
                            ],

                            // Ratings
                            if (widget.order.status.toUpperCase() ==
                                'DELIVERED') ...[
                              const SizedBox(height: Spacing.base),
                              const _SectionLabel('Customer ratings'),
                              _OrderRatingsWidget(
                                  orderId: widget.order.orderId),
                            ],

                            const SizedBox(height: Spacing.xl),
                            ..._detailActions(
                                context, widget.order, widget.notifier),
                          ],
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  List<Widget> _detailActions(
      BuildContext ctx, MerchantOrder o, MerchantOrdersController n) {
    Widget filledBtn(
        String label, Color color, VoidCallback onTap, IconData icon) {
      return SizedBox(
        width: double.infinity,
        height: 50,
        child: FilledButton.icon(
          onPressed: () {
            Navigator.of(ctx).pop();
            onTap();
          },
          icon: Icon(icon, size: 18),
          label: Text(label, style: AppTextStyles.buttonLabel),
          style: FilledButton.styleFrom(
            backgroundColor: color,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(Spacing.radiusMd)),
          ),
        ),
      );
    }

    Widget outlineBtn(
        String label, Color color, VoidCallback onTap, IconData icon) {
      return SizedBox(
        width: double.infinity,
        height: 50,
        child: OutlinedButton.icon(
          onPressed: () {
            Navigator.of(ctx).pop();
            onTap();
          },
          icon: Icon(icon, size: 18),
          label: Text(label),
          style: OutlinedButton.styleFrom(
            foregroundColor: color,
            side: BorderSide(color: color),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(Spacing.radiusMd)),
          ),
        ),
      );
    }

    switch (o.status.toUpperCase()) {
      case 'PENDING':
        return [
          filledBtn('Accept order', AppColors.primary, () => n.accept(o.orderId),
              Icons.check_circle_rounded),
          const SizedBox(height: Spacing.sm),
          outlineBtn('Reject order', AppColors.danger,
              () => _showRejectDialog(ctx, o.orderId, n), Icons.cancel_rounded),
        ];
      case 'CONFIRMED':
        if (o.isPickup) {
          return [
            filledBtn('Start preparing', AppColors.pickup,
                () => n.markPreparing(o.orderId), Icons.soup_kitchen_rounded),
          ];
        }
        return [];
      case 'RIDER_ACCEPTED':
        return [
          filledBtn('Start preparing', AppColors.pickup,
              () => n.markPreparing(o.orderId), Icons.soup_kitchen_rounded),
        ];
      case 'PREPARING':
        return [
          filledBtn('Mark as ready', AppColors.success,
              () => n.markReady(o.orderId), Icons.done_all_rounded),
        ];
      case 'READY':
        if (o.isPickup) {
          return [
            filledBtn('Customer Picked Up', AppColors.success,
                () => n.confirmPickup(o.orderId), Icons.shopping_bag_rounded),
          ];
        }
        return [];
      default:
        return [];
    }
  }
}

// ── Reject dialog ─────────────────────────────────────────────────────────────

void _showRejectDialog(
    BuildContext context,
    String orderId,
    MerchantOrdersController notifier) {
  final ctrl = TextEditingController();
  showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Spacing.radiusLg)),
      title: Text('Reject order', style: ctx.tsSectionHead),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Please provide a reason for rejection.',
              style: ctx.tsBody),
          const SizedBox(height: Spacing.md),
          TextField(
            controller: ctrl,
            maxLines: 3,
            autofocus: true,
            style: ctx.tsBody,
            decoration: InputDecoration(
              hintText: 'e.g. Item out of stock, restaurant closed...',
              hintStyle: ctx.tsMeta,
              contentPadding: const EdgeInsets.all(Spacing.md),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(Spacing.radiusMd),
                borderSide: BorderSide(color: ctx.appColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(Spacing.radiusMd),
                borderSide: const BorderSide(
                    color: AppColors.primary, width: 1.5),
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final reason = ctrl.text.trim();
            Navigator.of(ctx).pop();
            notifier.rejectWithReason(orderId, reason);
          },
          style:
              FilledButton.styleFrom(backgroundColor: AppColors.danger),
          child: const Text('Reject'),
        ),
      ],
    ),
  );
}

// ── Section label ─────────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: Spacing.xs),
        child: Text(text,
            style:
                AppTextStyles.eyebrow.copyWith(color: context.appColors.textMuted)),
      );
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.icon, this.text);
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(children: [
          Icon(icon, size: 14, color: context.appColors.textMuted),
          const SizedBox(width: 6),
          Expanded(child: Text(text, style: context.tsBody)),
        ]),
      );
}

class _DetailError extends StatelessWidget {
  const _DetailError({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(Spacing.screenH),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.wifi_off_rounded,
                size: 40, color: context.appColors.textMuted),
            const SizedBox(height: Spacing.md),
            Text(message,
                style: context.tsBody, textAlign: TextAlign.center),
            const SizedBox(height: Spacing.md),
            OutlinedButton(onPressed: onRetry, child: const Text('Retry')),
          ]),
        ),
      );
}

class _DetailItemRow extends StatelessWidget {
  const _DetailItemRow({required this.item, required this.fmt});
  final OrderDetailItem item;
  final NumberFormat fmt;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Spacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(
              child: Text('${item.name}  ×${item.quantity}',
                  style: context.tsBody),
            ),
            Text('${fmt.format(item.lineTotal)} MMK',
                style: context.tsCardTitle),
          ]),
          if (item.selectedOptions.isNotEmpty) ...[
            const SizedBox(height: 2),
            ...item.selectedOptions.map((opt) => Padding(
                  padding: const EdgeInsets.only(left: Spacing.md, top: 2),
                  child: Row(children: [
                    Icon(Icons.subdirectory_arrow_right_rounded,
                        size: 12, color: context.appColors.textMuted),
                    const SizedBox(width: 4),
                    Text(
                      opt.priceDelta == 0
                          ? opt.optionName
                          : '${opt.optionName} (+${fmt.format(opt.priceDelta)})',
                      style: context.tsMeta,
                    ),
                  ]),
                )),
          ],
        ],
      ),
    );
  }
}

// ── Ratings widget ────────────────────────────────────────────────────────────

class _OrderRatingsWidget extends ConsumerWidget {
  const _OrderRatingsWidget({required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(orderRatingsProvider(orderId));
    return async.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: Spacing.md),
        child: Center(
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
                strokeWidth: 2, color: AppColors.primary),
          ),
        ),
      ),
      error: (_, __) => const SizedBox.shrink(),
      data: (ratings) {
        if (ratings.isEmpty) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: Spacing.sm),
            child: Text('No ratings yet',
                style: AppTextStyles.meta
                    .copyWith(color: context.appColors.textMuted)),
          );
        }
        final branchRating =
            ratings.where((r) => r.targetType == 'BRANCH').firstOrNull;
        final riderRating =
            ratings.where((r) => r.targetType == 'RIDER').firstOrNull;
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (branchRating != null)
            _RatingRow(
                icon: Icons.storefront_rounded,
                label: 'Store & food',
                rating: branchRating),
          if (riderRating != null) ...[
            if (branchRating != null)
              const SizedBox(height: Spacing.xs),
            _RatingRow(
                icon: Icons.pedal_bike_rounded,
                label: 'Rider',
                rating: riderRating),
          ],
        ]);
      },
    );
  }
}

class _RatingRow extends StatelessWidget {
  const _RatingRow(
      {required this.icon, required this.label, required this.rating});
  final IconData icon;
  final String label;
  final dynamic rating;

  @override
  Widget build(BuildContext context) {
    const starColor = Color(0xFFFBBC04);
    return Padding(
      padding: const EdgeInsets.only(bottom: Spacing.xs),
      child: Row(children: [
        Icon(icon, size: 14, color: context.appColors.textMuted),
        const SizedBox(width: 6),
        Text(label, style: context.tsBody),
        const Spacer(),
        Row(
          children: List.generate(5, (i) => Icon(
            i < rating.score
                ? Icons.star_rounded
                : Icons.star_outline_rounded,
            size: 14,
            color: i < rating.score ? starColor : context.appColors.border,
          )),
        ),
        const SizedBox(width: 4),
        Text('${rating.score}/5',
            style: AppTextStyles.meta.copyWith(
                color: context.appColors.textSecondary,
                fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

// ── Timeline widget ───────────────────────────────────────────────────────────

class _TimelineWidget extends StatelessWidget {
  const _TimelineWidget({required this.entries});
  final List<OrderTimelineEntry> entries;

  @override
  Widget build(BuildContext context) {
    final timeFmt = DateFormat('MMM d, HH:mm');
    return Column(
      children: entries.asMap().entries.map((e) {
        final idx    = e.key;
        final entry  = e.value;
        final isLast = idx == entries.length - 1;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 24,
              child: Column(children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: isLast ? AppColors.primary : context.appColors.border,
                    shape: BoxShape.circle,
                  ),
                ),
                if (!isLast)
                  Container(width: 1, height: 32, color: context.appColors.border),
              ]),
            ),
            const SizedBox(width: Spacing.sm),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: Spacing.sm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(entry.displayStatus,
                        style: AppTextStyles.body.copyWith(
                          fontWeight:
                              isLast ? FontWeight.w600 : FontWeight.normal,
                          color: isLast
                              ? AppColors.primary
                              : context.appColors.textPrimary,
                        )),
                    Text(timeFmt.format(entry.createdAt.toLocal()),
                        style: context.tsMeta),
                    if (entry.note != null && entry.note!.isNotEmpty)
                      Text(entry.note!,
                          style: AppTextStyles.meta
                              .copyWith(color: context.appColors.textMuted)),
                  ],
                ),
              ),
            ),
          ],
        );
      }).toList(),
    );
  }
}
