import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/route_names.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_colors_ext.dart';
import '../../app/theme/app_text_styles.dart';
import '../../app/theme/spacing.dart';
import '../../features/auth/presentation/providers/auth_controller.dart';
import '../../features/availability/presentation/providers/availability_provider.dart';
import '../providers/active_branch_provider.dart';
import '../providers/branch_provider.dart';

const _kNavItems = [
  (icon: Icons.dashboard_rounded,            label: 'Dashboard',       route: RouteNames.dashboard),
  (icon: Icons.receipt_long_rounded,         label: 'Orders',          route: RouteNames.orders),
  (icon: Icons.restaurant_menu_rounded,      label: 'Menu Items',      route: RouteNames.menu),
  (icon: Icons.category_outlined,            label: 'Menu Categories', route: RouteNames.menuCategories),
  (icon: Icons.inventory_2_outlined,         label: 'Inventory',       route: RouteNames.inventory),
  (icon: Icons.local_offer_outlined,         label: 'Promotions',      route: RouteNames.promotions),
  (icon: Icons.bar_chart_rounded,            label: 'Reports',         route: RouteNames.reports),
  (icon: Icons.toggle_on_outlined,           label: 'Availability',    route: RouteNames.availability),
  (icon: Icons.chat_bubble_outline_rounded,  label: 'Messages',        route: RouteNames.messaging),
  (icon: Icons.notifications_outlined,       label: 'Notifications',   route: RouteNames.notifications),
  (icon: Icons.store_outlined,               label: 'Branches',        route: RouteNames.branches),
  (icon: Icons.people_outline_rounded,       label: 'Staff',           route: RouteNames.staff),
  (icon: Icons.settings_outlined,            label: 'Settings',        route: RouteNames.settings),
];

class MerchantSidebar extends ConsumerWidget {
  const MerchantSidebar({this.collapsed = false, super.key});

  /// When true shows icons only (tablet rail mode).
  final bool collapsed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = GoRouterState.of(context).matchedLocation;
    final c = context.appColors;

    return Material(
      color: c.subtle,
      child: Column(
        children: [
          SafeArea(bottom: false, child: _buildHeader(context, c)),
          if (!collapsed) _BranchPicker(),
          Expanded(
            child: ListView(
              padding: EdgeInsets.symmetric(
                vertical: Spacing.sm,
                horizontal: collapsed ? Spacing.xs : Spacing.sm,
              ),
              children: _kNavItems.map((item) {
                final active = location == item.route ||
                    (item.route == RouteNames.dashboard && location == '/');
                return _NavTile(
                  icon: item.icon,
                  label: item.label,
                  active: active,
                  collapsed: collapsed,
                  onTap: () {
                    if (Navigator.of(context).canPop()) {
                      Navigator.of(context).pop();
                    }
                    context.go(item.route);
                  },
                );
              }).toList(),
            ),
          ),
          Divider(height: 1, color: c.border),
          Padding(
            padding: EdgeInsets.all(collapsed ? Spacing.xs : Spacing.sm),
            child: _NavTile(
              icon: Icons.logout_rounded,
              label: 'Sign Out',
              active: false,
              collapsed: collapsed,
              color: AppColors.danger,
              onTap: () {
                if (Navigator.of(context).canPop()) {
                  Navigator.of(context).pop();
                }
                ref.read(authControllerProvider.notifier).signOut();
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, AppColorSet c) {
    if (collapsed) {
      return Container(
        height: 64,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: c.border)),
        ),
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(Spacing.radiusSm),
          ),
          child: const Icon(Icons.storefront_rounded,
              color: Colors.white, size: 18),
        ),
      );
    }
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: Spacing.base),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.border)),
      ),
      child: Row(children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(Spacing.radiusSm),
          ),
          child: const Icon(Icons.storefront_rounded,
              color: Colors.white, size: 18),
        ),
        const SizedBox(width: Spacing.sm),
        Expanded(
          child: Text('WerTe Merchant',
              style: AppTextStyles.cardTitle.copyWith(color: c.textPrimary),
              overflow: TextOverflow.ellipsis),
        ),
      ]),
    );
  }
}

// Branch picker

class _BranchPicker extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(branchSelectorProvider);

    if (state.isLoading && state.branches.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: Spacing.base, vertical: Spacing.sm),
        child: SizedBox(
          height: 36,
          child: Center(
            child: SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2),
            ),
          ),
        ),
      );
    }

    final active = state.activeBranch;
    final hasMultiple = state.branches.length > 1;
    final branchAsync = ref.watch(activeBranchIdProvider);
    final isOpen = branchAsync.whenOrNull(
      data: (id) => id.isNotEmpty
          ? ref.watch(availabilityControllerProvider(id)).isOpen
          : null,
    );

    final c = context.appColors;
    return Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.border)),
      ),
      child: InkWell(
        onTap: hasMultiple ? () => _showBranchSheet(context, ref, state) : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Spacing.base, vertical: Spacing.sm),
          child: Row(children: [
            Stack(children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: c.brandMuted,
                  borderRadius: BorderRadius.circular(Spacing.radiusSm),
                ),
                child: const Icon(Icons.store_outlined, size: 14, color: AppColors.primary),
              ),
              if (isOpen != null)
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: isOpen ? AppColors.success : c.textMuted,
                      shape: BoxShape.circle,
                      border: Border.all(color: c.subtle, width: 1.5),
                    ),
                  ),
                ),
            ]),
            const SizedBox(width: Spacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    active?.name ?? 'No branch',
                    style: AppTextStyles.caption.copyWith(
                      fontWeight: FontWeight.w600,
                      color: c.textPrimary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (active != null)
                    Text(
                      isOpen == null
                          ? active.township
                          : '${active.township} - ${isOpen ? 'Open' : 'Closed'}',
                      style: AppTextStyles.meta.copyWith(
                        color: isOpen == true ? AppColors.success : c.textMuted,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            if (hasMultiple)
              Icon(Icons.unfold_more_rounded, size: 16, color: c.textMuted),
          ]),
        ),
      ),
    );
  }

  void _showBranchSheet(BuildContext context, WidgetRef ref, BranchSelectorState state) {
    final c = context.appColors;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(Spacing.radiusLg)),
        ),
        padding: const EdgeInsets.all(Spacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Select Branch', style: AppTextStyles.title.copyWith(color: c.textPrimary)),
            const SizedBox(height: Spacing.md),
            ...state.branches.map((branch) {
              final isSelected = branch.branchId == state.activeBranchId;
              return InkWell(
                onTap: () {
                  ref.read(branchSelectorProvider.notifier).selectBranch(branch.branchId);
                  Navigator.of(context).pop();
                },
                borderRadius: BorderRadius.circular(Spacing.radiusMd),
                child: Container(
                  margin: const EdgeInsets.only(bottom: Spacing.xs),
                  padding: const EdgeInsets.symmetric(
                      horizontal: Spacing.md, vertical: Spacing.sm),
                  decoration: BoxDecoration(
                    color: isSelected ? c.brandMuted : Colors.transparent,
                    borderRadius: BorderRadius.circular(Spacing.radiusMd),
                    border: Border.all(
                      color: isSelected ? c.brandBorder : c.border,
                    ),
                  ),
                  child: Row(children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(branch.name,
                              style: AppTextStyles.body.copyWith(
                                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                                color: isSelected ? AppColors.primary : c.textPrimary,
                              )),
                          Text(branch.township,
                              style: AppTextStyles.meta.copyWith(color: c.textMuted)),
                        ],
                      ),
                    ),
                    if (!branch.isActive)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: Spacing.sm, vertical: 2),
                        decoration: BoxDecoration(
                          color: c.subtle,
                          borderRadius: BorderRadius.circular(Spacing.radiusPill),
                        ),
                        child: Text('Inactive',
                            style: AppTextStyles.eyebrow
                                .copyWith(color: c.textMuted, fontSize: 9)),
                      ),
                    if (isSelected) ...[
                      const SizedBox(width: Spacing.sm),
                      const Icon(Icons.check_circle_rounded, size: 16, color: AppColors.primary),
                    ],
                  ]),
                ),
              );
            }),
            const SizedBox(height: Spacing.sm),
          ],
        ),
      ),
    );
  }
}

// Nav tile

class _NavTile extends StatelessWidget {
  const _NavTile({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
    required this.collapsed,
    this.color,
  });
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;
  final bool collapsed;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final ac = context.appColors;
    final tileColor = color ?? (active ? AppColors.primary : ac.textSecondary);

    if (collapsed) {
      return Tooltip(
        message: label,
        preferBelow: false,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            margin: const EdgeInsets.only(bottom: 2),
            width: double.infinity,
            height: 44,
            decoration: BoxDecoration(
              color: active ? ac.brandMuted : Colors.transparent,
              borderRadius: BorderRadius.circular(Spacing.radiusMd),
              border: active ? Border.all(color: ac.brandBorder) : null,
            ),
            child: Icon(icon, size: 20, color: tileColor),
          ),
        ),
      );
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 2),
        padding: const EdgeInsets.symmetric(horizontal: Spacing.md, vertical: Spacing.sm),
        decoration: BoxDecoration(
          color: active ? ac.brandMuted : Colors.transparent,
          borderRadius: BorderRadius.circular(Spacing.radiusMd),
          border: active ? Border.all(color: ac.brandBorder) : null,
        ),
        child: Row(children: [
          Icon(icon, size: 18, color: tileColor),
          const SizedBox(width: Spacing.sm),
          Text(label,
              style: AppTextStyles.caption.copyWith(
                color: tileColor,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              )),
        ]),
      ),
    );
  }
}
