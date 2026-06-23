import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../app/theme/spacing.dart';
import '../../../../core/responsive/responsive_scaffold.dart';
import '../../../../shared/widgets/merchant_sidebar.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
import '../providers/settings_provider.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    final session  = ref.watch(authControllerProvider).session;
    final name     = session?.displayName ?? 'My Store';
    final settings = ref.watch(settingsControllerProvider).settings;
    final notifier = ref.read(settingsControllerProvider.notifier);

    return ResponsiveScaffold(
      title: 'Settings',
      sidebar: const MerchantSidebar(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
            Spacing.screenH, Spacing.base, Spacing.screenH, Spacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Profile card
            _ProfileCard(name: name),
            const SizedBox(height: Spacing.base),

            // Store settings
            const _SectionHeader(title: 'Store Settings'),
            _SettingsTile(
              icon: Icons.storefront_outlined,
              title: 'Store Information',
              subtitle: 'Name, address, operating hours',
              onTap: () => context.go(RouteNames.storeProfile),
            ),
            _SettingsTile(
              icon: Icons.category_outlined,
              title: 'Menu Categories',
              subtitle: 'Manage your menu category list',
              onTap: () => context.go(RouteNames.menuCategories),
            ),
            _SettingsTile(
              icon: Icons.delivery_dining_outlined,
              title: 'Delivery Zones',
              subtitle: 'Manage delivery radius and fees',
              onTap: () => context.go(RouteNames.branches),
            ),
            _SettingsTile(
              icon: Icons.payment_outlined,
              title: 'Payment Methods',
              subtitle: 'Bank transfer, mobile payment',
              onTap: () {},
            ),
            const SizedBox(height: Spacing.base),

            // Notifications
            const _SectionHeader(title: 'Notifications'),
            _SwitchTile(
              icon: Icons.receipt_long_rounded,
              title: 'New Orders',
              subtitle: 'Alert on every new order',
              value: settings.orderNotifications,
              onChanged: notifier.setOrderNotifications,
            ),
            _SwitchTile(
              icon: Icons.inventory_2_outlined,
              title: 'Low Stock Alerts',
              subtitle: 'Warn when stock is running low',
              value: settings.stockAlerts,
              onChanged: notifier.setStockAlerts,
            ),
            _SwitchTile(
              icon: Icons.local_offer_outlined,
              title: 'Promotions',
              subtitle: 'Expiry and performance updates',
              value: settings.promoNotifications,
              onChanged: notifier.setPromoNotifications,
            ),
            const SizedBox(height: Spacing.base),

            // Order handling
            const _SectionHeader(title: 'Order Handling'),
            _SwitchTile(
              icon: Icons.auto_awesome_outlined,
              title: 'Auto-Accept Orders',
              subtitle: 'Automatically confirm incoming orders',
              value: settings.autoAcceptOrders,
              onChanged: notifier.setAutoAccept,
            ),
            _SettingsTile(
              icon: Icons.timer_outlined,
              title: 'Default Prep Time',
              subtitle: '${settings.defaultPrepTimeMinutes} minutes',
              onTap: () => _showPrepTimeSheet(settings.defaultPrepTimeMinutes),
            ),
            const SizedBox(height: Spacing.base),

            // Account
            const _SectionHeader(title: 'Account'),
            _SettingsTile(
              icon: Icons.lock_outline_rounded,
              title: 'Change Password',
              subtitle: 'Update your login credentials',
              onTap: () {},
            ),
            _SettingsTile(
              icon: Icons.help_outline_rounded,
              title: 'Help & Support',
              subtitle: 'FAQs and contact support',
              onTap: () {},
            ),
            _SettingsTile(
              icon: Icons.description_outlined,
              title: 'Terms & Privacy',
              subtitle: 'Legal documents',
              onTap: () {},
            ),
            const SizedBox(height: Spacing.base),

            // Sign out
            _SignOutButton(
              onTap: () => ref
                  .read(authControllerProvider.notifier)
                  .signOut(),
            ),

            const SizedBox(height: Spacing.sm),
            const Center(
              child: Text('WerTee Merchant v0.1.0', style: AppTextStyles.meta),
            ),
          ],
        ),
      ),
    );
  }

  void _showPrepTimeSheet(int current) {
    final notifier = ref.read(settingsControllerProvider.notifier);
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.cardWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(Spacing.base),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 36, height: 4,
            decoration: BoxDecoration(
              color: AppColors.border,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
          const SizedBox(height: Spacing.base),
          const Text('Default Prep Time', style: AppTextStyles.sectionHead),
          const SizedBox(height: Spacing.base),
          ...[15, 20, 25, 30, 45, 60].map((mins) => ListTile(
            title: Text('$mins minutes', style: AppTextStyles.body),
            trailing: mins == current
                ? const Icon(Icons.check_rounded, color: AppColors.primary)
                : null,
            onTap: () {
              notifier.setPrepTime(mins);
              Navigator.pop(context);
            },
          )),
          const SizedBox(height: Spacing.base),
        ]),
      ),
    );
  }
}

// ── Sub-widgets ───────────────────────────────────────────────────────────────

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.name});
  final String name;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(Spacing.base),
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(Spacing.radiusLg),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: AppColors.primary.withAlpha(25),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              name.isNotEmpty ? name[0].toUpperCase() : 'M',
              style: AppTextStyles.title.copyWith(color: AppColors.primary),
            ),
          ),
        ),
        const SizedBox(width: Spacing.md),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name, style: AppTextStyles.cardTitle),
            Text('Merchant Account',
                style: AppTextStyles.meta.copyWith(color: AppColors.primary)),
          ]),
        ),
        GestureDetector(
          onTap: () {},
          child: Container(
            padding: const EdgeInsets.symmetric(
                horizontal: Spacing.sm, vertical: Spacing.xs),
            decoration: BoxDecoration(
              color: AppColors.surface1,
              borderRadius: BorderRadius.circular(Spacing.radiusMd),
              border: Border.all(color: AppColors.border),
            ),
            child: Text('Edit',
                style: AppTextStyles.eyebrow
                    .copyWith(color: AppColors.textSecondary, fontSize: 11)),
          ),
        ),
      ]),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Spacing.xs),
      child: Text(
        title.toUpperCase(),
        style: AppTextStyles.eyebrow.copyWith(fontSize: 10),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: Spacing.xs),
        padding: const EdgeInsets.symmetric(
            horizontal: Spacing.md, vertical: Spacing.sm),
        decoration: BoxDecoration(
          color: AppColors.cardWhite,
          borderRadius: BorderRadius.circular(Spacing.radiusMd),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.surface1,
              borderRadius: BorderRadius.circular(Spacing.radiusSm),
            ),
            child: Icon(icon, size: 18, color: AppColors.textSecondary),
          ),
          const SizedBox(width: Spacing.sm),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: AppTextStyles.cardTitle),
              Text(subtitle, style: AppTextStyles.meta),
            ]),
          ),
          const Icon(Icons.chevron_right_rounded,
              size: 18, color: AppColors.textMuted),
        ]),
      ),
    );
  }
}

class _SwitchTile extends StatelessWidget {
  const _SwitchTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final void Function(bool) onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: Spacing.xs),
      padding: const EdgeInsets.symmetric(
          horizontal: Spacing.md, vertical: Spacing.sm),
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(Spacing.radiusMd),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.surface1,
            borderRadius: BorderRadius.circular(Spacing.radiusSm),
          ),
          child: Icon(icon, size: 18, color: AppColors.textSecondary),
        ),
        const SizedBox(width: Spacing.sm),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: AppTextStyles.cardTitle),
            Text(subtitle, style: AppTextStyles.meta),
          ]),
        ),
        Switch(
          value: value,
          onChanged: onChanged,
          activeTrackColor: AppColors.primary,
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
      ]),
    );
  }
}

class _SignOutButton extends StatelessWidget {
  const _SignOutButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: Spacing.md),
        decoration: BoxDecoration(
          color: AppColors.dangerBg,
          borderRadius: BorderRadius.circular(Spacing.radiusMd),
          border: Border.all(color: AppColors.danger.withAlpha(60)),
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Icon(Icons.logout_rounded, size: 18, color: AppColors.danger),
          const SizedBox(width: Spacing.sm),
          Text('Sign Out',
              style: AppTextStyles.cardTitle.copyWith(color: AppColors.danger)),
        ]),
      ),
    );
  }
}
