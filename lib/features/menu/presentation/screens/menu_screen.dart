import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_colors_ext.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../app/theme/spacing.dart';
import '../../../../core/responsive/responsive_scaffold.dart';
import '../../../../shared/providers/active_branch_provider.dart';
import '../../../../shared/widgets/merchant_sidebar.dart';
import '../../domain/entities/menu_item.dart';
import '../providers/menu_provider.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import 'menu_item_form_screen.dart';

class MenuScreen extends ConsumerWidget {
  const MenuScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final branchAsync = ref.watch(activeBranchIdProvider);

    return branchAsync.when(
      loading: () => const Scaffold(
        body: Center(
            child: CircularProgressIndicator(color: AppColors.primary)),
      ),
      error: (e, _) => Scaffold(
        body: Center(child: Text(e.toString(), style: context.tsBody)),
      ),
      data: (branchId) => branchId.isEmpty
          ? const _NoBranch()
          : _MenuBody(branchId: branchId),
    );
  }
}

// ── No branch state ───────────────────────────────────────────────────────────

class _NoBranch extends StatelessWidget {
  const _NoBranch();

  @override
  Widget build(BuildContext context) {
    return ResponsiveScaffold(
      title: 'Menu Items',
      sidebar: const MerchantSidebar(),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.store_mall_directory_outlined,
                size: 56, color: context.appColors.textMuted),
            const SizedBox(height: Spacing.base),
            Text('No branch found', style: context.tsSectionHead),
            const SizedBox(height: Spacing.xs),
            Text('Please set up a branch in Settings.',
                style: context.tsBody),
          ],
        ),
      ),
    );
  }
}

// ── Main menu body ────────────────────────────────────────────────────────────

class _MenuBody extends ConsumerWidget {
  const _MenuBody({required this.branchId});
  final String branchId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(menuControllerProvider(branchId));
    final notifier = ref.read(menuControllerProvider(branchId).notifier);

    return ResponsiveScaffold(
      title: 'Menu Items',
      sidebar: const MerchantSidebar(),
      topBar: AppBar(
        title: const Text('Menu Items'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.category_outlined),
            tooltip: 'Categories',
            onPressed: () => context.push(RouteNames.menuCategories),
          ),
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Add item',
            onPressed: () async {
              final added = await showMenuItemForm(context, branchId: branchId);
              if (added && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Item added')),
                );
              }
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final added = await showMenuItemForm(context, branchId: branchId);
          if (added && context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Item added')),
            );
          }
        },
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: Column(
        children: [
          if (state.categories.isNotEmpty)
            _CategoryBar(
              categories: state.categories,
              selectedId: state.selectedCategoryId,
              onSelect: notifier.selectCategory,
            ),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: notifier.load,
              child: _buildBody(context, state, notifier),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(
      BuildContext context, MenuItemsState state, MenuItemsController notifier) {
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
          Text(state.errorMessage!, style: context.tsBody),
          const SizedBox(height: Spacing.md),
          OutlinedButton(onPressed: notifier.load, child: const Text('Retry')),
        ]),
      );
    }
    final items = state.filteredItems;
    if (items.isEmpty) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.restaurant_menu_rounded,
              size: 56, color: context.appColors.textMuted),
          const SizedBox(height: Spacing.base),
          Text('No items', style: context.tsSectionHead),
          Text('Tap + to add your first item.',
              style: context.tsBody),
          const SizedBox(height: Spacing.base),
          FilledButton.icon(
            onPressed: () => showMenuItemForm(context, branchId: branchId),
            icon: const Icon(Icons.add, size: 16),
            label: const Text('Add item'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
            ),
          ),
        ]),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = constraints.maxWidth >= 900
            ? 3
            : constraints.maxWidth >= 600
                ? 2
                : 1;
        if (cols == 1) {
          return ListView.separated(
            padding: const EdgeInsets.all(Spacing.screenH),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: Spacing.sm),
            itemBuilder: (ctx, i) => _MenuItemCard(
              item: items[i],
              branchId: branchId,
              context: ctx,
            ),
          );
        }
        return GridView.builder(
          padding: const EdgeInsets.all(Spacing.screenH),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            crossAxisSpacing: Spacing.md,
            mainAxisSpacing: Spacing.md,
            mainAxisExtent: 148,
          ),
          itemCount: items.length,
          itemBuilder: (ctx, i) => _MenuItemCard(
            item: items[i],
            branchId: branchId,
            context: ctx,
          ),
        );
      },
    );
  }
}

// ── Category bar ──────────────────────────────────────────────────────────────

class _CategoryBar extends StatelessWidget {
  const _CategoryBar({
    required this.categories,
    required this.selectedId,
    required this.onSelect,
  });
  final List<MenuCategory> categories;
  final String? selectedId;
  final void Function(String?) onSelect;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
            horizontal: Spacing.screenH, vertical: Spacing.sm),
        children: [
          _CategoryChip(
            label: 'All',
            active: selectedId == null,
            onTap: () => onSelect(null),
          ),
          ...categories.map(
            (cat) => Padding(
              padding: const EdgeInsets.only(left: Spacing.xs),
              child: _CategoryChip(
                label: cat.name,
                active: selectedId == cat.categoryId,
                onTap: () => onSelect(cat.categoryId),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.active,
    required this.onTap,
  });
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(
            horizontal: Spacing.md, vertical: 5),
        decoration: BoxDecoration(
          color: active ? AppColors.primary : context.appColors.card,
          borderRadius: BorderRadius.circular(Spacing.radiusPill),
          border: Border.all(
              color: active ? AppColors.primary : context.appColors.border),
        ),
        child: Text(
          label,
          style: context.tsEyebrow.copyWith(
            color: active ? Colors.white : context.appColors.textSecondary,
            fontSize: 11,
          ),
        ),
      ),
    );
  }
}

// ── Menu item card ────────────────────────────────────────────────────────────

class _MenuItemCard extends ConsumerWidget {
  const _MenuItemCard({
    required this.item,
    required this.branchId,
    required this.context,
  });
  final MenuItem item;
  final String branchId;
  final BuildContext context;

  @override
  Widget build(BuildContext ctx, WidgetRef ref) {
    final fmt = NumberFormat('#,###', 'en');
    final c = ctx.appColors;

    return Container(
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(Spacing.radiusLg),
        border: Border.all(color: c.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withAlpha(6),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // ── Thumbnail ────────────────────────────────────────────
            ClipRRect(
              borderRadius: BorderRadius.circular(Spacing.radiusMd),
              child: item.imageUrl != null && item.imageUrl!.isNotEmpty
                  ? Image.network(
                      item.imageUrl!,
                      width: 64,
                      height: 64,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _placeholder(ctx),
                    )
                  : _placeholder(ctx),
            ),
            const SizedBox(width: 12),

            // ── Info (name / price / stock) ──────────────────────────
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    item.name,
                    style: ctx.tsCardTitle.copyWith(fontSize: 14),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (item.description != null &&
                      item.description!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      item.description!,
                      style: ctx.tsMeta.copyWith(fontSize: 11),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    '${fmt.format(item.price)} MMK',
                    style: ctx.tsPrice.copyWith(fontSize: 14),
                  ),
                  if (item.isStockTracked) ...[
                    const SizedBox(height: 3),
                    _StockBadge(item: item),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),

            // ── Actions ──────────────────────────────────────────────
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                // Edit + Delete
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _IconBtn(
                      icon: Icons.edit_rounded,
                      color: AppColors.primary,
                      bg: c.brandMuted,
                      onTap: () async {
                        final saved = await showMenuItemForm(
                          context,
                          branchId: branchId,
                          existing: item,
                        );
                        if (saved && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Item updated')),
                          );
                        }
                      },
                    ),
                    const SizedBox(width: 6),
                    _IconBtn(
                      icon: Icons.delete_outline_rounded,
                      color: AppColors.danger,
                      bg: c.dangerBg,
                      onTap: () => _confirmDelete(ctx, ref),
                    ),
                  ],
                ),
                const SizedBox(height: 6),

                // Options
                GestureDetector(
                  onTap: () => context.push(
                    '${RouteNames.itemOptions}'
                    '?branchId=$branchId'
                    '&itemId=${item.itemId}'
                    '&itemName=${Uri.encodeComponent(item.name)}',
                  ),
                  child: Container(
                    height: 24,
                    padding:
                        const EdgeInsets.symmetric(horizontal: Spacing.sm),
                    decoration: BoxDecoration(
                      color: c.subtle,
                      borderRadius:
                          BorderRadius.circular(Spacing.radiusMd),
                      border: Border.all(color: c.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.tune_rounded,
                            size: 11, color: c.textSecondary),
                        const SizedBox(width: 3),
                        Text('Options',
                            style: ctx.tsMeta.copyWith(
                              fontSize: 10,
                              color: c.textSecondary,
                            )),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 6),

                // Available toggle
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      item.isAvailable ? 'Available' : 'Off',
                      style: ctx.tsMeta.copyWith(
                        color: item.isAvailable
                            ? AppColors.success
                            : c.textMuted,
                        fontSize: 10,
                      ),
                    ),
                    const SizedBox(width: 2),
                    SizedBox(
                      width: 36,
                      height: 20,
                      child: FittedBox(
                        fit: BoxFit.fill,
                        child: Switch.adaptive(
                          value: item.isAvailable,
                          activeTrackColor: AppColors.primary,
                          onChanged: (v) => ref
                              .read(
                                  menuControllerProvider(branchId).notifier)
                              .toggleItem(item.itemId, v),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext ctx, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: ctx,
      builder: (_) => AlertDialog(
        title: const Text('Delete item?'),
        content: Text(
          'Remove "${item.name}" from the menu? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: AppColors.danger),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final ok = await ref
        .read(menuControllerProvider(branchId).notifier)
        .deleteItem(item.itemId);
    if (ctx.mounted) {
      ScaffoldMessenger.of(ctx).showSnackBar(
        SnackBar(
          content: Text(ok ? '${item.name} deleted' : 'Failed to delete'),
          backgroundColor: ok ? AppColors.success : AppColors.danger,
        ),
      );
    }
  }

  Widget _placeholder(BuildContext ctx) => Container(
        width: 54,
        height: 54,
        color: ctx.appColors.surface2,
        child: const Icon(Icons.fastfood_rounded,
            size: 24, color: AppColors.primary),
      );
}

class _IconBtn extends StatelessWidget {
  const _IconBtn({
    required this.icon,
    required this.color,
    required this.bg,
    required this.onTap,
  });
  final IconData icon;
  final Color color;
  final Color bg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(Spacing.radiusMd),
        ),
        child: Icon(icon, size: 13, color: color),
      ),
    );
  }
}

class _StockBadge extends StatelessWidget {
  const _StockBadge({required this.item});
  final MenuItem item;

  @override
  Widget build(BuildContext context) {
    final qty = item.stockQuantity;
    final color = item.isLowStock ? AppColors.warning : AppColors.success;
    final bg = item.isLowStock ? context.appColors.warningBg : context.appColors.successBg;
    final label = qty != null ? 'Stock: $qty' : 'Tracked';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: context.tsMeta.copyWith(color: color, fontSize: 10),
      ),
    );
  }
}
