import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_colors_ext.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../app/theme/spacing.dart';
import '../../../../app/theme/theme_provider.dart';
import '../../../../core/responsive/responsive_scaffold.dart';
import '../../../../shared/providers/branch_provider.dart';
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
    final c        = context.appColors;
    final session  = ref.watch(authControllerProvider).session;
    final name     = session?.displayName ?? 'My Store';
    final settings = ref.watch(settingsControllerProvider).settings;
    final notifier = ref.read(settingsControllerProvider.notifier);
    final themeMode = ref.watch(themeModeProvider);
    final isDark    = themeMode == ThemeMode.dark;
    final activeBranch = ref.watch(branchSelectorProvider).activeBranch;

    return ResponsiveScaffold(
      title: 'Settings',
      sidebar: const MerchantSidebar(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
            Spacing.screenH, Spacing.base, Spacing.screenH, Spacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _ProfileCard(
              name: name,
              c: c,
              averageRating: activeBranch?.averageRating,
              reviewCount: activeBranch?.reviewCount ?? 0,
            ),
            const SizedBox(height: Spacing.base),

            // ── Store settings ──────────────────────────────────────────────
            _SectionHeader(title: 'Store Settings', c: c),
            _SettingsTile(
              icon: Icons.storefront_outlined,
              title: 'Store Information',
              subtitle: 'Name, address, operating hours',
              onTap: () => context.go(RouteNames.storeProfile),
              c: c,
            ),
            _SettingsTile(
              icon: Icons.category_outlined,
              title: 'Menu Categories',
              subtitle: 'Manage your menu category list',
              onTap: () => context.go(RouteNames.menuCategories),
              c: c,
            ),
            _SettingsTile(
              icon: Icons.delivery_dining_outlined,
              title: 'Delivery Zones',
              subtitle: 'Manage delivery radius and fees',
              onTap: () => context.go(RouteNames.branches),
              c: c,
            ),
            _SettingsTile(
              icon: Icons.payment_outlined,
              title: 'Payment Methods',
              subtitle: 'Bank transfer, mobile payment',
              comingSoon: true,
              c: c,
            ),
            const SizedBox(height: Spacing.base),

            // ── Appearance ──────────────────────────────────────────────────
            _SectionHeader(title: 'Appearance', c: c),
            _ThemeToggleTile(isDark: isDark, c: c),
            const SizedBox(height: Spacing.base),

            // ── Notifications ───────────────────────────────────────────────
            _SectionHeader(title: 'Notifications', c: c),
            _SwitchTile(
              icon: Icons.receipt_long_rounded,
              title: 'New Orders',
              subtitle: 'Alert on every new order',
              value: settings.orderNotifications,
              onChanged: notifier.setOrderNotifications,
              c: c,
            ),
            _SwitchTile(
              icon: Icons.inventory_2_outlined,
              title: 'Low Stock Alerts',
              subtitle: 'Warn when stock is running low',
              value: settings.stockAlerts,
              onChanged: notifier.setStockAlerts,
              c: c,
            ),
            _SwitchTile(
              icon: Icons.local_offer_outlined,
              title: 'Promotions',
              subtitle: 'Expiry and performance updates',
              value: settings.promoNotifications,
              onChanged: notifier.setPromoNotifications,
              c: c,
            ),
            const SizedBox(height: Spacing.base),

            // ── Order handling ──────────────────────────────────────────────
            _SectionHeader(title: 'Order Handling', c: c),
            _SwitchTile(
              icon: Icons.auto_awesome_outlined,
              title: 'Auto-Accept Orders',
              subtitle: 'Automatically confirm incoming orders',
              value: settings.autoAcceptOrders,
              onChanged: notifier.setAutoAccept,
              c: c,
            ),
            _SettingsTile(
              icon: Icons.timer_outlined,
              title: 'Default Prep Time',
              subtitle: '${settings.defaultPrepTimeMinutes} minutes',
              onTap: () => _showPrepTimeSheet(settings.defaultPrepTimeMinutes),
              c: c,
            ),
            const SizedBox(height: Spacing.base),

            // ── Account ─────────────────────────────────────────────────────
            _SectionHeader(title: 'Account', c: c),
            _SettingsTile(
              icon: Icons.lock_outline_rounded,
              title: 'Change Password',
              subtitle: 'Update your login credentials',
              comingSoon: true,
              c: c,
            ),
            _SettingsTile(
              icon: Icons.help_outline_rounded,
              title: 'Help & Support',
              subtitle: 'FAQs and contact support',
              comingSoon: true,
              c: c,
            ),
            _SettingsTile(
              icon: Icons.description_outlined,
              title: 'Terms & Privacy',
              subtitle: 'Legal documents',
              comingSoon: true,
              c: c,
            ),
            const SizedBox(height: Spacing.base),

            _SignOutButton(
              onTap: () => ref.read(authControllerProvider.notifier).signOut(),
              c: c,
            ),

            const SizedBox(height: Spacing.sm),
            Center(
              child: Text(
                'WerTee Merchant v0.1.0',
                style: AppTextStyles.meta.copyWith(color: c.textMuted),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showPrepTimeSheet(int current) {
    final notifier = ref.read(settingsControllerProvider.notifier);
    final c = context.appColors;
    showModalBottomSheet(
      context: context,
      backgroundColor: c.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(Spacing.base),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 36, height: 4,
            decoration: BoxDecoration(
              color: c.border,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
          const SizedBox(height: Spacing.base),
          Text('Default Prep Time',
              style: AppTextStyles.sectionHead.copyWith(color: c.textPrimary)),
          const SizedBox(height: Spacing.base),
          ...[15, 20, 25, 30, 45, 60].map((mins) => ListTile(
            title: Text('$mins minutes',
                style: AppTextStyles.body.copyWith(color: c.textSecondary)),
            trailing: mins == current
                ? Icon(Icons.check_rounded, color: c.brand)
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

// ── Theme toggle tile ─────────────────────────────────────────────────────────

class _ThemeToggleTile extends ConsumerWidget {
  const _ThemeToggleTile({required this.isDark, required this.c});
  final bool isDark;
  final AppColorSet c;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      margin: const EdgeInsets.only(bottom: Spacing.xs),
      padding: const EdgeInsets.symmetric(
          horizontal: Spacing.md, vertical: Spacing.sm),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(Spacing.radiusMd),
        border: Border.all(color: c.border),
      ),
      child: Row(children: [
        Container(
          width: 36, height: 36,
          decoration: BoxDecoration(
            color: c.subtle,
            borderRadius: BorderRadius.circular(Spacing.radiusSm),
          ),
          child: Icon(
            isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
            size: 18,
            color: c.brand,
          ),
        ),
        const SizedBox(width: Spacing.sm),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Dark Mode',
                style: AppTextStyles.cardTitle.copyWith(color: c.textPrimary)),
            Text(isDark ? 'Currently using dark theme' : 'Currently using light theme',
                style: AppTextStyles.meta.copyWith(color: c.textMuted)),
          ]),
        ),
        Switch(
          value: isDark,
          onChanged: (_) async {
            final prefs = await SharedPreferences.getInstance();
            await ref.read(themeModeProvider.notifier).toggle(prefs);
          },
          activeTrackColor: AppColors.primary,
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
      ]),
    );
  }
}

// ── Sub-widgets ───────────────────────────────────────────────────────────────

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.name,
    required this.c,
    this.averageRating,
    this.reviewCount = 0,
  });
  final String name;
  final AppColorSet c;
  final double? averageRating;
  final int reviewCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(Spacing.base),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(Spacing.radiusLg),
        border: Border.all(color: c.border),
      ),
      child: Row(children: [
        Container(
          width: 52, height: 52,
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
            Text(name,
                style: AppTextStyles.cardTitle.copyWith(color: c.textPrimary)),
            Text('Merchant Account',
                style: AppTextStyles.meta.copyWith(color: c.brand)),
            const SizedBox(height: 4),
            Row(children: [
              Icon(Icons.star_rounded,
                  size: 15,
                  color: averageRating != null
                      ? const Color(0xFFFFB020)
                      : c.textMuted),
              const SizedBox(width: 2),
              Text(
                averageRating != null
                    ? '${averageRating!.toStringAsFixed(1)} ($reviewCount ${reviewCount == 1 ? 'review' : 'reviews'})'
                    : 'No ratings yet',
                style: AppTextStyles.meta.copyWith(color: c.textMuted),
              ),
            ]),
          ]),
        ),
        GestureDetector(
          onTap: () => _showComingSoon(context, 'Profile Edit'),
          child: Container(
            padding: const EdgeInsets.symmetric(
                horizontal: Spacing.sm, vertical: Spacing.xs),
            decoration: BoxDecoration(
              color: c.subtle,
              borderRadius: BorderRadius.circular(Spacing.radiusMd),
              border: Border.all(color: c.border),
            ),
            child: Text('Edit',
                style: AppTextStyles.eyebrow
                    .copyWith(color: c.textSecondary, fontSize: 11)),
          ),
        ),
      ]),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.c});
  final String title;
  final AppColorSet c;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Spacing.xs),
      child: Text(
        title.toUpperCase(),
        style: AppTextStyles.eyebrow.copyWith(fontSize: 10, color: c.textMuted),
      ),
    );
  }
}

void _showComingSoon(BuildContext context, String title) {
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (_) => _ComingSoonSheet(featureName: title),
  );
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.c,
    this.onTap,
    this.comingSoon = false,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final bool comingSoon;
  final AppColorSet c;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: comingSoon ? () => _showComingSoon(context, title) : onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: Spacing.xs),
        padding: const EdgeInsets.symmetric(
            horizontal: Spacing.md, vertical: Spacing.sm),
        decoration: BoxDecoration(
          color: comingSoon ? c.subtle : c.card,
          borderRadius: BorderRadius.circular(Spacing.radiusMd),
          border: Border.all(
            color: comingSoon ? c.border.withAlpha(120) : c.border,
          ),
        ),
        child: Row(children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              color: comingSoon ? c.border.withAlpha(80) : c.subtle,
              borderRadius: BorderRadius.circular(Spacing.radiusSm),
            ),
            child: Icon(
              icon,
              size: 18,
              color: comingSoon ? c.textMuted : c.textSecondary,
            ),
          ),
          const SizedBox(width: Spacing.sm),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                title,
                style: AppTextStyles.cardTitle.copyWith(
                  color: comingSoon ? c.textMuted : c.textPrimary,
                ),
              ),
              Text(subtitle,
                  style: AppTextStyles.meta.copyWith(color: c.textMuted)),
            ]),
          ),
          if (comingSoon)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: c.surface2,
                borderRadius: BorderRadius.circular(Spacing.radiusPill),
                border: Border.all(color: c.border),
              ),
              child: Text(
                'Soon',
                style: AppTextStyles.eyebrow.copyWith(
                    color: c.textMuted, fontSize: 10),
              ),
            )
          else
            Icon(Icons.chevron_right_rounded, size: 18, color: c.textMuted),
        ]),
      ),
    );
  }
}

class _ComingSoonSheet extends StatelessWidget {
  const _ComingSoonSheet({required this.featureName});
  final String featureName;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final bottom = MediaQuery.of(context).padding.bottom;
    return Container(
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(
          Spacing.screenH, Spacing.base, Spacing.screenH, Spacing.base + bottom),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 36, height: 4,
          decoration: BoxDecoration(
            color: c.border,
            borderRadius: BorderRadius.circular(99),
          ),
        ),
        const SizedBox(height: Spacing.xl),
        Container(
          width: 72, height: 72,
          decoration: BoxDecoration(
            color: AppColors.primary.withAlpha(18),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.rocket_launch_outlined,
              size: 32, color: AppColors.primary),
        ),
        const SizedBox(height: Spacing.base),
        Text(
          'Coming Soon',
          style: AppTextStyles.title.copyWith(fontSize: 20, color: c.textPrimary),
        ),
        const SizedBox(height: Spacing.xs),
        Text(
          '$featureName is currently under development\nand will be available in a future update.',
          style: AppTextStyles.body.copyWith(color: c.textSecondary),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: Spacing.xl),
        GestureDetector(
          onTap: () => Navigator.of(context).pop(),
          child: Container(
            width: double.infinity, height: 48,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(Spacing.radiusPill),
            ),
            alignment: Alignment.center,
            child: const Text('Got it', style: AppTextStyles.buttonLabel),
          ),
        ),
      ]),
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
    required this.c,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final void Function(bool) onChanged;
  final AppColorSet c;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: Spacing.xs),
      padding: const EdgeInsets.symmetric(
          horizontal: Spacing.md, vertical: Spacing.sm),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(Spacing.radiusMd),
        border: Border.all(color: c.border),
      ),
      child: Row(children: [
        Container(
          width: 36, height: 36,
          decoration: BoxDecoration(
            color: c.subtle,
            borderRadius: BorderRadius.circular(Spacing.radiusSm),
          ),
          child: Icon(icon, size: 18, color: c.textSecondary),
        ),
        const SizedBox(width: Spacing.sm),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title,
                style: AppTextStyles.cardTitle.copyWith(color: c.textPrimary)),
            Text(subtitle,
                style: AppTextStyles.meta.copyWith(color: c.textMuted)),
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
  const _SignOutButton({required this.onTap, required this.c});
  final VoidCallback onTap;
  final AppColorSet c;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: Spacing.md),
        decoration: BoxDecoration(
          color: c.dangerBg,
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
