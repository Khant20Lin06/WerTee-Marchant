import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/route_names.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_colors_ext.dart';
import '../../app/theme/app_text_styles.dart';

const _kTabs = [
  (icon: Icons.dashboard_rounded,       label: 'Dashboard', route: RouteNames.dashboard),
  (icon: Icons.receipt_long_rounded,    label: 'Orders',    route: RouteNames.orders),
  (icon: Icons.restaurant_menu_rounded, label: 'Menu',      route: RouteNames.menu),
  (icon: Icons.bar_chart_rounded,       label: 'Reports',   route: RouteNames.reports),
  (icon: Icons.settings_outlined,       label: 'Settings',  route: RouteNames.settings),
];

class MerchantBottomNav extends ConsumerWidget {
  const MerchantBottomNav({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = GoRouterState.of(context).matchedLocation;

    final c = context.appColors;
    return Container(
      decoration: BoxDecoration(
        color: c.card,
        border: Border(top: BorderSide(color: c.border)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 58,
          child: Row(
            children: _kTabs.map((tab) {
              final active = location == tab.route ||
                  (tab.route == RouteNames.dashboard && location == '/');
              return Expanded(
                child: _NavTab(
                  icon: tab.icon,
                  label: tab.label,
                  active: active,
                  onTap: () => context.go(tab.route),
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}

class _NavTab extends StatelessWidget {
  const _NavTab({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = active ? AppColors.primary : context.appColors.textMuted;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 22, color: color),
          const SizedBox(height: 3),
          Text(
            label,
            style: context.tsMeta.copyWith(
              color: color,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              fontSize: 9,
            ),
          ),
          const SizedBox(height: 4),
          AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            height: 2.5,
            width: active ? 18 : 0,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
        ],
      ),
    );
  }
}
