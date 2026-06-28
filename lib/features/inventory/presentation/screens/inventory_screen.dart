import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_colors_ext.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../app/theme/spacing.dart';
import '../../../../core/responsive/responsive_scaffold.dart';
import '../../../../shared/providers/active_branch_provider.dart';
import '../../../../shared/widgets/app_error_banner.dart';
import '../../../../shared/widgets/merchant_sidebar.dart';
import '../../domain/entities/inventory_item.dart';
import '../providers/inventory_provider.dart';

class InventoryScreen extends ConsumerWidget {
  const InventoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final branchAsync = ref.watch(activeBranchIdProvider);

    return branchAsync.when(
      loading: () => Scaffold(
        backgroundColor: context.appColors.bg,
        body: const Center(child: CircularProgressIndicator(color: AppColors.primary)),
      ),
      error: (e, _) => Scaffold(
        backgroundColor: context.appColors.bg,
        body: Center(child: Text(e.toString())),
      ),
      data: (branchId) => branchId.isEmpty
          ? const _NoBranch()
          : _InventoryBody(branchId: branchId),
    );
  }
}

// ── No branch ─────────────────────────────────────────────────────────────────

class _NoBranch extends StatelessWidget {
  const _NoBranch();

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return ResponsiveScaffold(
      title: 'Inventory',
      sidebar: const MerchantSidebar(),
      body: Center(
        child: _EmptyStateView(
          icon: Icons.storefront_outlined,
          iconColor: c.textMuted,
          iconBg: c.surface2,
          title: 'No branch found',
          subtitle: 'Please set up a branch in Settings.',
        ),
      ),
    );
  }
}

// ── Inventory body ────────────────────────────────────────────────────────────

class _InventoryBody extends ConsumerWidget {
  const _InventoryBody({required this.branchId});
  final String branchId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(inventoryControllerProvider(branchId));
    final notifier = ref.read(inventoryControllerProvider(branchId).notifier);

    return ResponsiveScaffold(
      title: 'Inventory',
      sidebar: const MerchantSidebar(),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: notifier.load,
        child: _buildBody(context, state, notifier),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    InventoryState state,
    InventoryController notifier,
  ) {
    if (state.isLoading && state.trackedItemCount == 0 && state.items.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (state.errorMessage != null &&
        state.trackedItemCount == 0 &&
        state.items.isEmpty) {
      return Center(
        child: _EmptyStateView(
          icon: Icons.wifi_off_rounded,
          iconColor: AppColors.danger,
          iconBg: context.appColors.dangerBg,
          title: 'Could not load inventory',
          subtitle: state.errorMessage!,
          action: FilledButton.icon(
            onPressed: notifier.load,
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: const Text('Retry'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              textStyle: AppTextStyles.buttonLabel, // white text, always ok
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(Spacing.radiusMd),
              ),
            ),
          ),
        ),
      );
    }

    if (state.trackedItemCount == 0 && state.items.isEmpty && !state.isLoading) {
      return Center(
        child: _EmptyStateView(
          icon: Icons.inventory_2_outlined,
          iconColor: AppColors.primary,
          iconBg: context.appColors.brandMuted,
          title: 'No inventory tracked',
          subtitle: 'Items will appear here once added via the admin panel.',
        ),
      );
    }

    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            Spacing.screenH,
            Spacing.base,
            Spacing.screenH,
            0,
          ),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              const _OverviewHeader(),
              const SizedBox(height: Spacing.lg),
              if (state.errorMessage != null) ...[
                AppErrorBanner(message: state.errorMessage!),
                const SizedBox(height: Spacing.md),
              ],
              if (state.lowStockItemCount > 0 || state.outOfStockItemCount > 0) ...[
                _LowStockBanner(
                  lowCount: state.lowStockItemCount,
                  outCount: state.outOfStockItemCount,
                ),
                const SizedBox(height: Spacing.lg),
              ],
              _SummaryRow(state: state),
              const SizedBox(height: Spacing.lg),
              if (state.items.isEmpty && state.trackedItemCount > 0) ...[
                const _AllHealthyState(),
                const SizedBox(height: Spacing.lg),
                const _QuickTipsSection(),
                const SizedBox(height: Spacing.lg),
              ],
              if (state.items.isNotEmpty) ...[
                Text(
                  'NEEDS ATTENTION',
                  style: context.tsEyebrow,
                ),
                const SizedBox(height: Spacing.sm),
              ],
            ]),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: Spacing.screenH),
          sliver: SliverList.separated(
            itemCount: state.items.length,
            separatorBuilder: (_, __) => const SizedBox(height: Spacing.sm),
            itemBuilder: (ctx, i) => _InventoryCard(
              item: state.items[i],
              branchId: branchId,
              onAdjust: (delta) => notifier.adjustStock(
                state.items[i].itemId,
                delta,
                delta > 0 ? 'restock' : 'adjustment',
              ),
            ),
          ),
        ),
        const SliverPadding(
          padding: EdgeInsets.only(bottom: Spacing.xxxl),
        ),
      ],
    );
  }
}

// ── Overview header ───────────────────────────────────────────────────────────

class _OverviewHeader extends StatelessWidget {
  const _OverviewHeader();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text('Stock Overview', style: context.tsTitle),
        ),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: Spacing.md,
            vertical: Spacing.xs,
          ),
          decoration: BoxDecoration(
            color: context.appColors.surface2,
            borderRadius: BorderRadius.circular(Spacing.radiusPill),
          ),
          child: Text('Last updated just now', style: context.tsMeta),
        ),
      ],
    );
  }
}

// ── Empty / error state view ──────────────────────────────────────────────────

class _EmptyStateView extends StatelessWidget {
  const _EmptyStateView({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.subtitle,
    this.action,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(Spacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(Spacing.radiusLg),
            ),
            child: Icon(icon, size: 32, color: iconColor),
          ),
          const SizedBox(height: Spacing.md),
          Text(
            title,
            style: context.tsSectionHead,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: Spacing.xs),
          Text(
            subtitle,
            style: context.tsBody.copyWith(color: context.appColors.textMuted),
            textAlign: TextAlign.center,
          ),
          if (action != null) ...[
            const SizedBox(height: Spacing.base),
            action!,
          ],
        ],
      ),
    );
  }
}

// ── All healthy state ─────────────────────────────────────────────────────────

class _AllHealthyState extends StatelessWidget {
  const _AllHealthyState();

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Container(
      padding: const EdgeInsets.all(Spacing.xl),
      decoration: BoxDecoration(
        color: c.successBg,
        borderRadius: BorderRadius.circular(Spacing.radiusXl),
        border: Border.all(color: AppColors.success.withAlpha(60)),
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.success,
              borderRadius: BorderRadius.circular(Spacing.radiusLg),
            ),
            child: const Icon(
              Icons.check_rounded,
              size: 32,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: Spacing.md),
          Text(
            'All items healthy',
            style: context.tsSectionHead,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: Spacing.xs),
          Text(
            'No items need attention right now.',
            style: context.tsBody.copyWith(color: c.textMuted),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: Spacing.lg),
          Divider(height: 1, color: c.border),
          const SizedBox(height: Spacing.lg),
          const Row(
            children: [
              Expanded(
                child: _HealthyChip(
                  icon: Icons.verified_outlined,
                  label: 'Stock OK',
                ),
              ),
              SizedBox(width: Spacing.sm),
              Expanded(
                child: _HealthyChip(
                  icon: Icons.schedule_outlined,
                  label: 'Auto-monitored',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HealthyChip extends StatelessWidget {
  const _HealthyChip({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: Spacing.md,
        vertical: Spacing.sm,
      ),
      decoration: BoxDecoration(
        color: context.appColors.subtle,
        borderRadius: BorderRadius.circular(Spacing.radiusMd),
        border: Border.all(color: context.appColors.border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 14, color: context.appColors.textSecondary),
          const SizedBox(width: Spacing.xs),
          Text(label, style: context.tsCaption),
        ],
      ),
    );
  }
}

// ── Quick tips section ────────────────────────────────────────────────────────

class _QuickTipsSection extends StatelessWidget {
  const _QuickTipsSection();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('INVENTORY TIPS', style: context.tsEyebrow),
        const SizedBox(height: Spacing.sm),
        const _TipCard(
          icon: Icons.trending_up_rounded,
          title: 'Track stock levels',
          body: 'Items added via admin panel appear here automatically.',
        ),
        const SizedBox(height: Spacing.sm),
        const _TipCard(
          icon: Icons.notifications_outlined,
          title: 'Low stock alerts',
          body: 'You\'ll see warnings here when items run below threshold.',
        ),
      ],
    );
  }
}

class _TipCard extends StatelessWidget {
  const _TipCard({
    required this.icon,
    required this.title,
    required this.body,
  });
  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(Spacing.md),
      decoration: BoxDecoration(
        color: context.appColors.card,
        borderRadius: BorderRadius.circular(Spacing.radiusMd),
        border: Border.all(color: context.appColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: context.appColors.brandMuted,
              borderRadius: BorderRadius.circular(Spacing.radiusMd),
            ),
            child: Icon(icon, size: 18, color: AppColors.primary),
          ),
          const SizedBox(width: Spacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: context.tsCardTitle),
                const SizedBox(height: 2),
                Text(
                  body,
                  style: context.tsMeta,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Low stock banner ──────────────────────────────────────────────────────────

class _LowStockBanner extends StatelessWidget {
  const _LowStockBanner({required this.lowCount, required this.outCount});
  final int lowCount;
  final int outCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: Spacing.md,
        vertical: Spacing.md,
      ),
      decoration: BoxDecoration(
        color: context.appColors.card,
        borderRadius: BorderRadius.circular(Spacing.radiusLg),
        border: Border.all(color: context.appColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: outCount > 0 ? context.appColors.dangerBg : context.appColors.warningBg,
              borderRadius: BorderRadius.circular(Spacing.radiusMd),
            ),
            child: Icon(
              outCount > 0
                  ? Icons.error_outline_rounded
                  : Icons.warning_amber_rounded,
              size: 18,
              color: outCount > 0 ? AppColors.danger : AppColors.warning,
            ),
          ),
          const SizedBox(width: Spacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  outCount > 0 ? 'Stock alert' : 'Running low',
                  style: context.tsCardTitle,
                ),
                Text(
                  outCount > 0
                      ? 'Some items need immediate restocking'
                      : 'Some items are below threshold',
                  style: context.tsMeta,
                ),
              ],
            ),
          ),
          const SizedBox(width: Spacing.sm),
          if (outCount > 0) ...[
            _AlertPill(
              count: outCount,
              label: 'out',
              color: AppColors.danger,
              bg: context.appColors.dangerBg,
            ),
            const SizedBox(width: Spacing.xs),
          ],
          if (lowCount > 0)
            _AlertPill(
              count: lowCount,
              label: 'low',
              color: AppColors.warning,
              bg: context.appColors.warningBg,
            ),
        ],
      ),
    );
  }
}

class _AlertPill extends StatelessWidget {
  const _AlertPill({
    required this.count,
    required this.label,
    required this.color,
    required this.bg,
  });
  final int count;
  final String label;
  final Color color;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: Spacing.sm,
        vertical: Spacing.xs,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(Spacing.radiusPill),
      ),
      child: Text(
        '$count $label',
        style: context.tsEyebrow.copyWith(color: color, fontSize: 10),
      ),
    );
  }
}

// ── Summary row ───────────────────────────────────────────────────────────────

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.state});
  final InventoryState state;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _SummaryTile(
            label: 'Total',
            subLabel: 'tracked items',
            value: '${state.trackedItemCount}',
            color: AppColors.primary,
            bg: context.appColors.brandMuted,
            icon: Icons.inventory_2_outlined,
          ),
        ),
        const SizedBox(width: Spacing.sm),
        Expanded(
          child: _SummaryTile(
            label: 'Low Stock',
            subLabel: 'need restock',
            value: '${state.lowStockItemCount}',
            color: AppColors.warning,
            bg: context.appColors.warningBg,
            icon: Icons.trending_down_rounded,
          ),
        ),
        const SizedBox(width: Spacing.sm),
        Expanded(
          child: _SummaryTile(
            label: 'Out',
            subLabel: 'unavailable',
            value: '${state.outOfStockItemCount}',
            color: AppColors.danger,
            bg: context.appColors.dangerBg,
            icon: Icons.block_rounded,
          ),
        ),
      ],
    );
  }
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({
    required this.label,
    required this.subLabel,
    required this.value,
    required this.color,
    required this.bg,
    required this.icon,
  });
  final String label;
  final String subLabel;
  final String value;
  final Color color;
  final Color bg;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Container(
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(Spacing.radiusLg),
        border: Border.all(color: c.border),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Spacing.radiusLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(height: 3, color: color),
            Padding(
              padding: const EdgeInsets.all(Spacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          value,
                          style: context.tsHeading.copyWith(fontSize: 24),
                        ),
                      ),
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: bg,
                          borderRadius: BorderRadius.circular(Spacing.radiusSm),
                        ),
                        child: Icon(icon, size: 14, color: color),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(label, style: context.tsMeta),
                  const SizedBox(height: 1),
                  Text(
                    subLabel,
                    style: context.tsMeta.copyWith(color: color),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Inventory card ────────────────────────────────────────────────────────────

class _InventoryCard extends StatelessWidget {
  const _InventoryCard({
    required this.item,
    required this.branchId,
    required this.onAdjust,
  });
  final InventoryItem item;
  final String branchId;
  final void Function(int delta) onAdjust;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final Color borderColor;
    final Color stockColor;
    final Color stockBg;

    if (item.isOutOfStock) {
      borderColor = AppColors.danger;
      stockColor = AppColors.danger;
      stockBg = c.dangerBg;
    } else if (item.isLowStock) {
      borderColor = AppColors.warning;
      stockColor = AppColors.warning;
      stockBg = c.warningBg;
    } else {
      borderColor = AppColors.success;
      stockColor = AppColors.success;
      stockBg = c.successBg;
    }

    final progressValue = item.lowStockThreshold > 0
        ? (item.currentStock / (item.lowStockThreshold * 3)).clamp(0.0, 1.0)
        : item.currentStock > 0
            ? 1.0
            : 0.0;

    final attentionLabel = item.attentionLevel.toUpperCase();
    final Color attentionColor;
    if (attentionLabel == 'CRITICAL') {
      attentionColor = AppColors.danger;
    } else if (attentionLabel == 'LOW') {
      attentionColor = AppColors.warning;
    } else {
      attentionColor = c.textMuted;
    }
    return Container(
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(Spacing.radiusMd),
        border: Border.all(color: c.border),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Spacing.radiusMd),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 4, color: borderColor),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Spacing.md,
                    vertical: Spacing.md,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(item.name, style: context.tsCardTitle),
                            if (item.categoryName.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(item.categoryName, style: context.tsMeta),
                            ],
                            const SizedBox(height: Spacing.sm),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(
                                Spacing.radiusPill,
                              ),
                              child: LinearProgressIndicator(
                                value: progressValue,
                                minHeight: 4,
                                backgroundColor: c.surface2,
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(stockColor),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${item.currentStock} / ${item.lowStockThreshold} ${item.unit}',
                              style: context.tsMeta,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: Spacing.md),
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: Spacing.sm,
                              vertical: Spacing.xs,
                            ),
                            decoration: BoxDecoration(
                              color: stockBg,
                              borderRadius: BorderRadius.circular(
                                Spacing.radiusPill,
                              ),
                            ),
                            child: Text(
                              '${item.currentStock} ${item.unit}',
                              style: context.tsEyebrow.copyWith(
                                color: stockColor,
                                fontSize: 11,
                              ),
                            ),
                          ),
                          if (attentionLabel.isNotEmpty) ...[
                            const SizedBox(height: Spacing.xs),
                            Text(
                              attentionLabel,
                              style: context.tsEyebrow.copyWith(
                                color: attentionColor,
                                fontSize: 9,
                              ),
                            ),
                          ],
                          const SizedBox(height: Spacing.sm),
                          Row(
                            children: [
                              _IconTapTarget(
                                onTap: () => _showEditSheet(context),
                                tooltip: 'Set exact quantity',
                                child: Icon(
                                  Icons.edit_rounded,
                                  size: 15,
                                  color: c.textSecondary,
                                ),
                              ),
                              const SizedBox(width: Spacing.xs),
                              _AdjustButton(
                                icon: Icons.remove_rounded,
                                onTap: item.currentStock > 0
                                    ? () => onAdjust(-1)
                                    : null,
                              ),
                              const SizedBox(width: Spacing.xs),
                              _AdjustButton(
                                icon: Icons.add_rounded,
                                onTap: () => onAdjust(1),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showEditSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _StockEditSheet(item: item, branchId: branchId),
    );
  }
}

class _IconTapTarget extends StatelessWidget {
  const _IconTapTarget({
    required this.onTap,
    required this.child,
    this.tooltip,
  });
  final VoidCallback onTap;
  final Widget child;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip ?? '',
      child: Material(
        color: context.appColors.subtle,
        borderRadius: BorderRadius.circular(Spacing.radiusSm),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(Spacing.radiusSm),
          child: SizedBox(
            width: 44,
            height: 44,
            child: Center(child: child),
          ),
        ),
      ),
    );
  }
}

class _AdjustButton extends StatelessWidget {
  const _AdjustButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final c = context.appColors;
    return Material(
      color: enabled ? c.brandMuted : c.subtle,
      borderRadius: BorderRadius.circular(Spacing.radiusSm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Spacing.radiusSm),
        child: SizedBox(
          width: 44,
          height: 44,
          child: Center(
            child: Icon(
              icon,
              size: 16,
              color: enabled ? AppColors.primary : c.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}

// ── Stock edit sheet ──────────────────────────────────────────────────────────

class _StockEditSheet extends ConsumerStatefulWidget {
  const _StockEditSheet({required this.item, required this.branchId});
  final InventoryItem item;
  final String branchId;

  @override
  ConsumerState<_StockEditSheet> createState() => _StockEditSheetState();
}

class _StockEditSheetState extends ConsumerState<_StockEditSheet> {
  late final TextEditingController _qty;
  String _reason = 'restock';
  bool _saving = false;

  static const _reasons = <(String, IconData)>[
    ('restock', Icons.add_box_outlined),
    ('adjustment', Icons.tune_rounded),
    ('damage', Icons.broken_image_outlined),
    ('return', Icons.keyboard_return_rounded),
    ('count', Icons.format_list_numbered_rounded),
  ];

  @override
  void initState() {
    super.initState();
    _qty = TextEditingController(text: widget.item.currentStock.toString());
  }

  @override
  void dispose() {
    _qty.dispose();
    super.dispose();
  }

  int get _parsedQty => int.tryParse(_qty.text.trim()) ?? -1;

  void _stepQty(int delta) {
    final current = _parsedQty;
    if (current < 0) return;
    final next = (current + delta).clamp(0, 999999);
    setState(() => _qty.text = '$next');
  }

  Future<void> _submit() async {
    final qty = _parsedQty;
    if (qty < 0) return;
    setState(() => _saving = true);
    final ok = await ref
        .read(inventoryControllerProvider(widget.branchId).notifier)
        .setStock(widget.item.itemId, qty, _reason);
    if (!mounted) return;
    setState(() => _saving = false);
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(
        ok
            ? 'Stock updated to $qty ${widget.item.unit}'
            : 'Failed to update stock',
      ),
      backgroundColor: ok ? AppColors.success : AppColors.danger,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Spacing.radiusMd),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      margin: const EdgeInsets.only(top: 80),
      decoration: BoxDecoration(
        color: context.appColors.card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: Spacing.md, bottom: Spacing.xs),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: context.appColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Spacing.screenH,
                Spacing.sm,
                Spacing.xs,
                Spacing.sm,
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: context.appColors.brandMuted,
                      borderRadius: BorderRadius.circular(Spacing.radiusMd),
                    ),
                    child: const Icon(
                      Icons.inventory_2_outlined,
                      size: 18,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: Spacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Set Stock', style: context.tsSectionHead),
                        Text(
                          widget.item.name,
                          style: context.tsMeta,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                    color: context.appColors.textMuted,
                    iconSize: 20,
                    tooltip: 'Close',
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: context.appColors.border),
            Padding(
              padding: EdgeInsets.fromLTRB(
                Spacing.screenH,
                Spacing.lg,
                Spacing.screenH,
                Spacing.lg + bottom,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'QUANTITY (${widget.item.unit.toUpperCase()})',
                    style: context.tsEyebrow,
                  ),
                  const SizedBox(height: Spacing.sm),
                  Row(
                    children: [
                      _SheetStepButton(
                        icon: Icons.remove_rounded,
                        onTap: () => _stepQty(-1),
                        enabled: _parsedQty > 0,
                      ),
                      const SizedBox(width: Spacing.sm),
                      Expanded(
                        child: TextFormField(
                          controller: _qty,
                          keyboardType: TextInputType.number,
                          autofocus: true,
                          textAlign: TextAlign.center,
                          style: context.tsSectionHead.copyWith(fontSize: 20),
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            hintText: '0',
                            hintStyle: context.tsMeta,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: Spacing.md,
                              vertical: Spacing.md,
                            ),
                            filled: true,
                            fillColor: context.appColors.subtle,
                            border: OutlineInputBorder(
                              borderRadius:
                                  BorderRadius.circular(Spacing.radiusMd),
                              borderSide:
                                  BorderSide(color: context.appColors.border),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius:
                                  BorderRadius.circular(Spacing.radiusMd),
                              borderSide:
                                  BorderSide(color: context.appColors.border),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius:
                                  BorderRadius.circular(Spacing.radiusMd),
                              borderSide: const BorderSide(
                                color: AppColors.primary,
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: Spacing.sm),
                      _SheetStepButton(
                        icon: Icons.add_rounded,
                        onTap: () => _stepQty(1),
                        enabled: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: Spacing.lg),
                  Divider(height: 1, color: context.appColors.border),
                  const SizedBox(height: Spacing.lg),
                  Text('REASON', style: context.tsEyebrow),
                  const SizedBox(height: Spacing.sm),
                  Wrap(
                    spacing: Spacing.xs,
                    runSpacing: Spacing.xs,
                    children: _reasons.map(((String, IconData) entry) {
                      final (label, icon) = entry;
                      final selected = label == _reason;
                      return GestureDetector(
                        onTap: () => setState(() => _reason = label),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 140),
                          padding: const EdgeInsets.symmetric(
                            horizontal: Spacing.md,
                            vertical: Spacing.sm,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? AppColors.primary
                                : context.appColors.subtle,
                            borderRadius:
                                BorderRadius.circular(Spacing.radiusPill),
                            border: Border.all(
                              color: selected
                                  ? AppColors.primary
                                  : context.appColors.border,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                icon,
                                size: 12,
                                color: selected
                                    ? Colors.white
                                    : context.appColors.textSecondary,
                              ),
                              const SizedBox(width: Spacing.xs),
                              Text(
                                label,
                                style: context.tsCaption.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: selected
                                      ? Colors.white
                                      : context.appColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: Spacing.xl),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton(
                      onPressed: _saving ? null : _submit,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        disabledBackgroundColor:
                            AppColors.primary.withAlpha(100),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(Spacing.radiusMd),
                        ),
                      ),
                      child: _saving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Update stock',
                              style: AppTextStyles.buttonLabel,
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SheetStepButton extends StatelessWidget {
  const _SheetStepButton({
    required this.icon,
    required this.onTap,
    required this.enabled,
  });
  final IconData icon;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Material(
      color: enabled ? c.brandMuted : c.subtle,
      borderRadius: BorderRadius.circular(Spacing.radiusMd),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(Spacing.radiusMd),
        child: SizedBox(
          width: 52,
          height: 52,
          child: Center(
            child: Icon(
              icon,
              size: 20,
              color: enabled ? AppColors.primary : c.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}
