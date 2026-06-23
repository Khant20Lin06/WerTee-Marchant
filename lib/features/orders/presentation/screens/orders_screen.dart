import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../app/theme/spacing.dart';
import '../../../../core/responsive/responsive_scaffold.dart';
import '../../../../shared/widgets/app_status_badge.dart';
import '../../../../shared/widgets/merchant_sidebar.dart';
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
          _FilterStrip(
            activeStatus: state.activeStatus,
            onSelect: notifier.setStatus,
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

  Widget _buildBody(
      BuildContext context, WidgetRef ref, OrderListState state) {
    if (state.isLoading && state.orders.isEmpty) {
      return const Center(
          child: CircularProgressIndicator(color: AppColors.primary));
    }
    if (state.errorMessage != null && state.orders.isEmpty) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.wifi_off_rounded,
              size: 48, color: AppColors.textMuted),
          const SizedBox(height: Spacing.md),
          Text(state.errorMessage!, style: AppTextStyles.body),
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
              size: 56, color: AppColors.textMuted.withAlpha(120)),
          const SizedBox(height: Spacing.base),
          const Text('No orders', style: AppTextStyles.sectionHead),
          Text('Orders will appear here',
              style: AppTextStyles.body.copyWith(color: AppColors.textMuted)),
        ]),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = constraints.maxWidth >= 800 ? 2 : 1;
        if (cols == 1) {
          return ListView.separated(
            padding: const EdgeInsets.all(Spacing.screenH),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: Spacing.md),
            itemBuilder: (ctx, i) => _OrderCard(order: items[i], context: ctx),
          );
        }
        return GridView.builder(
          padding: const EdgeInsets.all(Spacing.screenH),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: Spacing.md,
            mainAxisSpacing: Spacing.md,
            childAspectRatio: 1.6,
          ),
          itemCount: items.length,
          itemBuilder: (ctx, i) => _OrderCard(order: items[i], context: ctx),
        );
      },
    );
  }
}

// ── Filter strip ──────────────────────────────────────────────────────────────

class _FilterStrip extends StatelessWidget {
  const _FilterStrip({required this.activeStatus, required this.onSelect});
  final String? activeStatus;
  final void Function(String?) onSelect;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
            horizontal: Spacing.screenH, vertical: Spacing.sm),
        itemCount: _kStatuses.length,
        separatorBuilder: (_, __) => const SizedBox(width: Spacing.xs),
        itemBuilder: (_, i) {
          final s      = _kStatuses[i];
          final active = s.code == activeStatus;
          return GestureDetector(
            onTap: () => onSelect(s.code),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.symmetric(
                  horizontal: Spacing.md, vertical: 5),
              decoration: BoxDecoration(
                color: active ? AppColors.primary : AppColors.cardWhite,
                borderRadius: BorderRadius.circular(Spacing.radiusPill),
                border: Border.all(
                    color: active ? AppColors.primary : AppColors.border),
              ),
              child: Text(
                s.label,
                style: AppTextStyles.eyebrow.copyWith(
                  color: active
                      ? AppColors.cardWhite
                      : AppColors.textSecondary,
                  fontSize: 11,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ── Order card ────────────────────────────────────────────────────────────────

class _OrderCard extends ConsumerWidget {
  const _OrderCard({required this.order, required this.context});
  final MerchantOrder order;
  final BuildContext context;

  static Color statusColor(String s) {
    switch (s.toUpperCase()) {
      case 'PLACED':            return AppColors.warning;
      case 'MERCHANT_ACCEPTED': return AppColors.primary;
      case 'PREPARING':         return AppColors.pickup;
      case 'READY':             return AppColors.success;
      case 'RIDER_ASSIGNED':    return AppColors.pickup;
      case 'RIDER_ACCEPTED':    return AppColors.pickup;
      case 'PICKED_UP':         return AppColors.primary;
      case 'ON_THE_WAY':        return AppColors.primary;
      case 'DELIVERED':         return AppColors.success;
      case 'CANCELLED':         return AppColors.danger;
      case 'MERCHANT_REJECTED': return AppColors.danger;
      case 'FAILED_DELIVERY':   return AppColors.danger;
      default:                  return AppColors.textMuted;
    }
  }

  @override
  Widget build(BuildContext ctx, WidgetRef ref) {
    final notifier = ref.read(merchantOrdersControllerProvider.notifier);
    final color    = statusColor(order.status);
    final fmt      = NumberFormat('#,###', 'en');
    final itemsText = order.items.isEmpty
        ? '—'
        : order.items.map((i) => '${i.name} ×${i.quantity}').join(', ');

    return GestureDetector(
      onTap: () => _showDetail(context, order, notifier),
      child: Container(
        padding: const EdgeInsets.all(Spacing.base),
        decoration: BoxDecoration(
          color: AppColors.cardWhite,
          borderRadius: BorderRadius.circular(Spacing.radiusLg),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row
            Row(children: [
              Text(order.orderCode,
                  style: AppTextStyles.eyebrow
                      .copyWith(color: AppColors.primary, fontSize: 11)),
              const SizedBox(width: Spacing.sm),
              AppStatusBadge(label:order.displayStatus, color: color),
              const Spacer(),
              Text(_timeAgo(order.createdAt), style: AppTextStyles.meta),
            ]),
            const SizedBox(height: Spacing.xs),
            Text(order.customer.fullName, style: AppTextStyles.cardTitle),
            if (order.branchName.isNotEmpty) ...[
              const SizedBox(height: 2),
              Row(children: [
                const Icon(Icons.storefront_outlined,
                    size: 12, color: AppColors.textMuted),
                const SizedBox(width: 3),
                Text(order.branchName, style: AppTextStyles.meta),
              ]),
            ],
            const SizedBox(height: Spacing.xs),
            Text(itemsText,
                style: AppTextStyles.meta,
                maxLines: 2,
                overflow: TextOverflow.ellipsis),
            if (order.specialNote != null &&
                order.specialNote!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Row(children: [
                const Icon(Icons.sticky_note_2_outlined,
                    size: 12, color: AppColors.warning),
                const SizedBox(width: 3),
                Expanded(
                  child: Text(order.specialNote!,
                      style: AppTextStyles.meta
                          .copyWith(color: AppColors.warning),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                ),
              ]),
            ],
            const SizedBox(height: Spacing.sm),
            const Divider(height: 1, color: AppColors.border),
            const SizedBox(height: Spacing.sm),
            Row(children: [
              Text('${fmt.format(order.totalAmount)} MMK',
                  style: AppTextStyles.price),
              const Spacer(),
              ..._actionChips(context, order, notifier),
            ]),
          ],
        ),
      ),
    );
  }

  List<Widget> _actionChips(
      BuildContext ctx, MerchantOrder o, MerchantOrdersController notifier) {
    switch (o.status.toUpperCase()) {
      case 'PLACED':
        return [
          _Chip(
            label: 'Accept',
            color: AppColors.primary,
            onTap: () => notifier.accept(o.orderId),
          ),
          const SizedBox(width: Spacing.xs),
          _Chip(
            label: 'Reject',
            color: AppColors.danger,
            outline: true,
            onTap: () => _showRejectDialog(ctx, o.orderId, notifier),
          ),
        ];
      case 'MERCHANT_ACCEPTED':
        return [
          _Chip(
            label: 'Start Preparing',
            color: AppColors.pickup,
            onTap: () => notifier.markPreparing(o.orderId),
          ),
        ];
      case 'PREPARING':
        return [
          _Chip(
            label: 'Mark Ready',
            color: AppColors.success,
            onTap: () => notifier.markReady(o.orderId),
          ),
        ];
      case 'READY':
        return const [
          _Chip(
            label: 'Awaiting Rider',
            color: AppColors.textMuted,
            outline: true,
          ),
        ];
      case 'RIDER_ASSIGNED':
      case 'RIDER_ACCEPTED':
        return const [
          _Chip(
            label: 'Rider En Route',
            color: AppColors.pickup,
            outline: true,
          ),
        ];
      case 'PICKED_UP':
      case 'ON_THE_WAY':
        return const [
          _Chip(
            label: 'Delivering',
            color: AppColors.primary,
            outline: true,
          ),
        ];
      default:
        return [];
    }
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    return '${diff.inHours}h ago';
  }
}

// ── Order detail sheet ────────────────────────────────────────────────────────

void _showDetail(
    BuildContext context, MerchantOrder order, MerchantOrdersController notifier) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _OrderDetailSheet(order: order, notifier: notifier),
  );
}

class _OrderDetailSheet extends ConsumerStatefulWidget {
  const _OrderDetailSheet({required this.order, required this.notifier});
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
    final color  = _OrderCard.statusColor(widget.order.status);
    final pState = ref.watch(merchantOrdersControllerProvider);
    final detail = pState.detail;

    return Container(
      margin: const EdgeInsets.only(top: 80),
      decoration: const BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          // Drag handle
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 12, bottom: 4),
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          // Header
          Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: Spacing.screenH, vertical: Spacing.sm),
            child: Row(children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.order.orderCode,
                        style: AppTextStyles.eyebrow
                            .copyWith(color: AppColors.primary)),
                    const SizedBox(height: 2),
                    AppStatusBadge(
                        label: widget.order.displayStatus, color: color),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.of(context).pop(),
                color: AppColors.textMuted,
                iconSize: 20,
              ),
            ]),
          ),
          const Divider(height: 1, color: AppColors.border),
          // Scrollable body
          Expanded(
            child: pState.detailLoading && detail == null
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.primary))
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
                                detail?.customer.fullName ?? widget.order.customer.fullName),
                            _InfoRow(Icons.phone_outlined,
                                detail?.customer.phone ?? widget.order.customer.phone),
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
                              if (detail.deliveryAddress!.instructions != null &&
                                  detail.deliveryAddress!.instructions!.isNotEmpty)
                                _InfoRow(Icons.sticky_note_2_outlined,
                                    detail.deliveryAddress!.instructions!),
                              const SizedBox(height: Spacing.base),
                            ],

                            // Items
                            const _SectionLabel('Items'),
                            if (detail != null)
                              ...detail.items.map((item) =>
                                  _DetailItemRow(item: item, fmt: fmt))
                            else
                              ...widget.order.items.map((item) => Padding(
                                    padding: const EdgeInsets.only(
                                        bottom: Spacing.xs),
                                    child: Row(children: [
                                      Expanded(
                                        child: Text(
                                            '${item.name}  ×${item.quantity}',
                                            style: AppTextStyles.body),
                                      ),
                                      Text(
                                          '${fmt.format(item.unitPrice * item.quantity)} MMK',
                                          style: AppTextStyles.cardTitle),
                                    ]),
                                  )),
                            const Divider(
                                color: AppColors.border, height: Spacing.lg),
                            Row(children: [
                              const Expanded(
                                  child: Text('Total',
                                      style: AppTextStyles.sectionHead)),
                              Text(
                                  '${fmt.format(detail?.totalAmount ?? widget.order.totalAmount)} MMK',
                                  style: AppTextStyles.price),
                            ]),

                            // Special note
                            if ((detail?.specialNote ?? widget.order.specialNote) != null &&
                                (detail?.specialNote ?? widget.order.specialNote)!.isNotEmpty) ...[
                              const SizedBox(height: Spacing.base),
                              const _SectionLabel('Special note'),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(Spacing.md),
                                decoration: BoxDecoration(
                                  color: AppColors.warningBg,
                                  borderRadius:
                                      BorderRadius.circular(Spacing.radiusMd),
                                  border: Border.all(
                                      color: AppColors.warning.withAlpha(60)),
                                ),
                                child: Text(
                                    (detail?.specialNote ?? widget.order.specialNote)!,
                                    style: AppTextStyles.body
                                        .copyWith(color: AppColors.warning)),
                              ),
                            ],

                            // Timeline
                            if (detail != null && detail.timeline.isNotEmpty) ...[
                              const SizedBox(height: Spacing.base),
                              const _SectionLabel('Timeline'),
                              _TimelineWidget(entries: detail.timeline),
                            ],

                            const SizedBox(height: Spacing.xl),

                            // Action buttons
                            ..._detailActions(context, widget.order, widget.notifier),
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
    switch (o.status.toUpperCase()) {
      case 'PENDING':
        return [
          SizedBox(
            width: double.infinity,
            height: 46,
            child: FilledButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                n.accept(o.orderId);
              },
              style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(Spacing.radiusMd))),
              child: const Text('Accept order',
                  style: AppTextStyles.buttonLabel),
            ),
          ),
          const SizedBox(height: Spacing.sm),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: OutlinedButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                _showRejectDialog(ctx, o.orderId, n);
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.danger,
                side: const BorderSide(color: AppColors.danger),
                shape: RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(Spacing.radiusMd)),
              ),
              child: const Text('Reject order'),
            ),
          ),
        ];
      case 'CONFIRMED':
        return [
          SizedBox(
            width: double.infinity,
            height: 46,
            child: FilledButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                n.markPreparing(o.orderId);
              },
              style: FilledButton.styleFrom(
                  backgroundColor: AppColors.pickup,
                  shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(Spacing.radiusMd))),
              child: const Text('Start preparing',
                  style: AppTextStyles.buttonLabel),
            ),
          ),
        ];
      case 'PREPARING':
        return [
          SizedBox(
            width: double.infinity,
            height: 46,
            child: FilledButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                n.markReady(o.orderId);
              },
              style: FilledButton.styleFrom(
                  backgroundColor: AppColors.success,
                  shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(Spacing.radiusMd))),
              child: const Text('Mark as ready',
                  style: AppTextStyles.buttonLabel),
            ),
          ),
        ];
      default:
        return [];
    }
  }
}

// ── Reject reason dialog ──────────────────────────────────────────────────────

void _showRejectDialog(
    BuildContext context, String orderId, MerchantOrdersController notifier) {
  final ctrl = TextEditingController();
  showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Spacing.radiusLg)),
      title: const Text('Reject order', style: AppTextStyles.sectionHead),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Please provide a reason for rejection.',
              style: AppTextStyles.body),
          const SizedBox(height: Spacing.md),
          TextField(
            controller: ctrl,
            maxLines: 3,
            autofocus: true,
            style: AppTextStyles.body,
            decoration: InputDecoration(
              hintText: 'e.g. Item out of stock, restaurant closed...',
              hintStyle: AppTextStyles.meta,
              contentPadding: const EdgeInsets.all(Spacing.md),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(Spacing.radiusMd),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(Spacing.radiusMd),
                borderSide:
                    const BorderSide(color: AppColors.primary, width: 1.5),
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
          style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
          child: const Text('Reject'),
        ),
      ],
    ),
  );
}


class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: Spacing.xs),
        child: Text(text,
            style: AppTextStyles.eyebrow
                .copyWith(color: AppColors.textMuted)),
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
          Icon(icon, size: 14, color: AppColors.textMuted),
          const SizedBox(width: 6),
          Expanded(child: Text(text, style: AppTextStyles.body)),
        ]),
      );
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.color,
    this.onTap,
    this.outline = false,
  });
  final String label;
  final Color color;
  final VoidCallback? onTap;
  final bool outline;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
              horizontal: Spacing.md, vertical: Spacing.xs),
          decoration: BoxDecoration(
            color: outline ? Colors.transparent : color,
            border: Border.all(color: color),
            borderRadius: BorderRadius.circular(Spacing.radiusMd),
          ),
          child: Text(label,
              style: AppTextStyles.eyebrow.copyWith(
                  color: outline ? color : AppColors.cardWhite,
                  fontSize: 10)),
        ),
      );
}

// ── Detail helpers ────────────────────────────────────────────────────────────

class _DetailError extends StatelessWidget {
  const _DetailError({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(Spacing.screenH),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.wifi_off_rounded,
                size: 40, color: AppColors.textMuted),
            const SizedBox(height: Spacing.md),
            Text(message,
                style: AppTextStyles.body, textAlign: TextAlign.center),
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
                  style: AppTextStyles.body),
            ),
            Text('${fmt.format(item.lineTotal)} MMK',
                style: AppTextStyles.cardTitle),
          ]),
          if (item.selectedOptions.isNotEmpty) ...[
            const SizedBox(height: 2),
            ...item.selectedOptions.map((opt) => Padding(
                  padding: const EdgeInsets.only(left: Spacing.md, top: 2),
                  child: Row(children: [
                    const Icon(Icons.subdirectory_arrow_right_rounded,
                        size: 12, color: AppColors.textMuted),
                    const SizedBox(width: 4),
                    Text(
                      opt.priceDelta == 0
                          ? opt.optionName
                          : '${opt.optionName} (+${fmt.format(opt.priceDelta)})',
                      style: AppTextStyles.meta,
                    ),
                  ]),
                )),
          ],
        ],
      ),
    );
  }
}

class _TimelineWidget extends StatelessWidget {
  const _TimelineWidget({required this.entries});
  final List<OrderTimelineEntry> entries;

  @override
  Widget build(BuildContext context) {
    final timeFmt = DateFormat('MMM d, HH:mm');
    return Column(
      children: entries.asMap().entries.map((e) {
        final idx   = e.key;
        final entry = e.value;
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
                    color: isLast ? AppColors.primary : AppColors.border,
                    shape: BoxShape.circle,
                  ),
                ),
                if (!isLast)
                  Container(
                      width: 1, height: 32, color: AppColors.border),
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
                          fontWeight: isLast
                              ? FontWeight.w600
                              : FontWeight.normal,
                          color: isLast
                              ? AppColors.primary
                              : AppColors.textPrimary,
                        )),
                    Text(timeFmt.format(entry.createdAt.toLocal()),
                        style: AppTextStyles.meta),
                    if (entry.note != null && entry.note!.isNotEmpty)
                      Text(entry.note!,
                          style: AppTextStyles.meta
                              .copyWith(color: AppColors.textMuted)),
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
