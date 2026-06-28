import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_colors_ext.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../app/theme/spacing.dart';
import '../../../../core/responsive/responsive_scaffold.dart';
import '../../../../shared/providers/branch_provider.dart';
import '../../../../shared/widgets/merchant_sidebar.dart';
import '../../../orders/domain/entities/merchant_order.dart';
import '../../../orders/presentation/providers/merchant_orders_provider.dart';
import '../../../auth/presentation/providers/auth_controller.dart';

// â”€â”€ Dashboard analytics â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class _DashData {
  _DashData(List<MerchantOrder> all) {
    final now   = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final week  = today.subtract(const Duration(days: 6));

    final todayOrders = all.where((o) => !o.createdAt.isBefore(today)).toList();
    final weekOrders  = all.where((o) => !o.createdAt.isBefore(week)).toList();

    todayRevenue  = _revenue(todayOrders);
    todayCount    = todayOrders.length;
    weekRevenue   = _revenue(weekOrders);
    delivered     = todayOrders.where((o) => o.status.toUpperCase() == 'DELIVERED').length;
    cancelled     = todayOrders.where((o) => o.status.toUpperCase() == 'CANCELLED').length;
    live          = all.where((o) {
      final s = o.status.toUpperCase();
      return s == 'PLACED' || s == 'MERCHANT_ACCEPTED' || s == 'PREPARING' || s == 'READY';
    }).length;

    // 7-day daily revenue buckets (index 0 = 6 days ago, 6 = today)
    weekBuckets = List.generate(7, (i) {
      final day = today.subtract(Duration(days: 6 - i));
      final next = day.add(const Duration(days: 1));
      return _revenue(all.where((o) =>
          !o.createdAt.isBefore(day) && o.createdAt.isBefore(next)).toList());
    });
    weekDayLabels = List.generate(7, (i) {
      final d = today.subtract(Duration(days: 6 - i));
      return DateFormat('E').format(d)[0]; // M T W T F S S
    });

    // Hourly buckets for today (0-23)
    hourBuckets = List.generate(24, (h) => _revenue(
        todayOrders.where((o) =>
            o.status.toUpperCase() == 'DELIVERED' && o.createdAt.hour == h).toList()));

    // Top items today
    final counts  = <String, int>{};
    final revMap  = <String, double>{};
    for (final o in todayOrders) {
      for (final item in o.items) {
        counts[item.name]  = (counts[item.name]  ?? 0) + item.quantity;
        revMap[item.name]  = (revMap[item.name]  ?? 0) + item.unitPrice * item.quantity;
      }
    }
    final sorted = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    topItems = sorted.take(5).map((e) => (
          name:    e.key,
          count:   e.value,
          revenue: revMap[e.key] ?? 0,
        )).toList();
  }

  late double todayRevenue;
  late int    todayCount;
  late double weekRevenue;
  late int    delivered;
  late int    cancelled;
  late int    live;
  late List<double> weekBuckets;
  late List<String> weekDayLabels;
  late List<double> hourBuckets;
  late List<({String name, int count, double revenue})> topItems;

  static double _revenue(List<MerchantOrder> orders) {
    const excluded = {'CANCELLED', 'MERCHANT_REJECTED', 'RIDER_REJECTED', 'FAILED'};
    return orders
        .where((o) => !excluded.contains(o.status.toUpperCase()))
        .fold(0.0, (s, o) => s + o.totalAmount);
  }
}

// â”€â”€ Screen â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state      = ref.watch(merchantOrdersControllerProvider);
    final session    = ref.watch(authControllerProvider).session;
    final storeName  = session?.displayName ?? 'My Store';
    final branchState = ref.watch(branchSelectorProvider);
    final branchName  = branchState.activeBranch?.name;
    final data       = _DashData(state.orders);

    return ResponsiveScaffold(
      title: 'Dashboard',
      sidebar: const MerchantSidebar(),
      topBarBuilder: (onMenuTap) => _DashboardTopBar(
          storeName: storeName, pendingCount: data.live, onMenuTap: onMenuTap),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () =>
            ref.read(merchantOrdersControllerProvider.notifier).load(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                    Spacing.screenH, Spacing.base, Spacing.screenH, Spacing.xl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
              // Revenue hero + mini sparkline
              _RevenueCard(data: data, branchName: branchName),
              const SizedBox(height: Spacing.md),

              // Stats grid
              LayoutBuilder(
                builder: (context, constraints) {
                  final cols = constraints.maxWidth >= 900 ? 4 : 2;
                  return _StatsGrid(data: data, columns: cols);
                },
              ),
              const SizedBox(height: Spacing.base),

              // 7-day revenue trend
              _SectionHeader(
                title: 'Revenue Trend',
                subtitle: '7-day',
                onSeeAll: () => context.go(RouteNames.reports),
              ),
              const SizedBox(height: Spacing.sm),
              _WeekBarChart(
                buckets: data.weekBuckets,
                labels:  data.weekDayLabels,
              ),
              const SizedBox(height: Spacing.base),

              // Top items today
              if (data.topItems.isNotEmpty) ...[
                _SectionHeader(
                  title: 'Top Items',
                  subtitle: 'Today',
                  onSeeAll: () => context.go(RouteNames.reports),
                ),
                const SizedBox(height: Spacing.sm),
                _TopItemsCard(
                  items: data.topItems,
                  fmt: NumberFormat('#,###', 'en'),
                ),
                const SizedBox(height: Spacing.base),
              ],

              // Live orders
              _SectionHeader(
                title: 'Live Orders',
                onSeeAll: () => context.go(RouteNames.orders),
              ),
              const SizedBox(height: Spacing.sm),
              if (state.isLoading && state.orders.isEmpty)
                const _Skeleton()
              else if (state.errorMessage != null && state.orders.isEmpty)
                _ErrorView(message: state.errorMessage!)
              else ...[
                ...state.orders
                    .where((o) {
                      final s = o.status.toUpperCase();
                      return s == 'PLACED' ||
                          s == 'MERCHANT_ACCEPTED' ||
                          s == 'PREPARING' ||
                          s == 'READY';
                    })
                    .take(3)
                    .map((o) => Padding(
                          padding:
                              const EdgeInsets.only(bottom: Spacing.sm),
                          child: _LiveOrderCard(order: o),
                        )),
                if (!state.orders.any((o) {
                  final s = o.status.toUpperCase();
                  return s == 'PLACED' ||
                      s == 'MERCHANT_ACCEPTED' ||
                      s == 'PREPARING' ||
                      s == 'READY';
                }))
                  const _EmptyLive(),
              ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
// â”€â”€ Custom top bar â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class _DashboardTopBar extends StatelessWidget implements PreferredSizeWidget {
  const _DashboardTopBar({
    required this.storeName,
    required this.pendingCount,
    required this.onMenuTap,
  });
  final String storeName;
  final int pendingCount;
  final VoidCallback onMenuTap;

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
        GestureDetector(
          onTap: onMenuTap,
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
        ),
        const SizedBox(width: Spacing.sm),
        Expanded(
          child: Text(storeName,
              style: context.tsCardTitle,
              overflow: TextOverflow.ellipsis),
        ),
        _TopBarBtn(
          icon: Icons.notifications_outlined,
          badgeCount: pendingCount,
          onTap: () => context.go(RouteNames.notifications),
        ),
        const SizedBox(width: Spacing.xs),
        _TopBarBtn(
          icon: Icons.settings_outlined,
          onTap: () => context.go(RouteNames.settings),
        ),
      ]),
    );
  }
}

class _TopBarBtn extends StatelessWidget {
  const _TopBarBtn(
      {required this.icon, required this.onTap, this.badgeCount = 0});
  final IconData icon;
  final VoidCallback onTap;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: c.subtle,
          borderRadius: BorderRadius.circular(Spacing.radiusSm),
        ),
        child: Stack(children: [
          Center(child: Icon(icon, size: 18, color: c.textSecondary)),
          if (badgeCount > 0)
            Positioned(
              top: 6,
              right: 6,
              child: Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                    color: AppColors.danger, shape: BoxShape.circle),
              ),
            ),
        ]),
      ),
    );
  }
}

// â”€â”€ Revenue hero card â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class _RevenueCard extends StatelessWidget {
  const _RevenueCard({required this.data, this.branchName});
  final _DashData data;
  final String? branchName;

  @override
  Widget build(BuildContext context) {
    final fmt    = NumberFormat('#,###', 'en');
    final today  = DateFormat('d MMM yyyy').format(DateTime.now());
    final maxH   = data.hourBuckets.reduce(math.max);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(Spacing.base),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(Spacing.radiusLg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(
              child: Text("TODAY'S REVENUE",
                  style: AppTextStyles.eyebrow
                      .copyWith(color: Colors.white.withAlpha(128))),
            ),
            if (branchName != null)
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: Spacing.sm, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(30),
                  borderRadius: BorderRadius.circular(Spacing.radiusPill),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.store_outlined,
                      size: 10, color: Colors.white),
                  const SizedBox(width: 3),
                  Text(branchName!,
                      style: AppTextStyles.eyebrow.copyWith(
                          color: Colors.white, fontSize: 9)),
                ]),
              ),
          ]),
          const SizedBox(height: Spacing.xs),
          Text(
            fmt.format(data.todayRevenue),
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 32,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              height: 1.1,
            ),
          ),
          Text('MMK · $today',
              style: AppTextStyles.meta
                  .copyWith(color: Colors.white.withAlpha(140))),
          const SizedBox(height: Spacing.sm),
          Row(children: [
            _PillChip(
              icon: Icons.receipt_long_rounded,
              label: '${data.todayCount} orders',
            ),
            const SizedBox(width: Spacing.xs),
            _PillChip(
              icon: Icons.check_circle_rounded,
              label: '${data.delivered} delivered',
            ),
            if (data.cancelled > 0) ...[
              const SizedBox(width: Spacing.xs),
              _PillChip(
                icon: Icons.cancel_rounded,
                label: '${data.cancelled} cancelled',
                danger: true,
              ),
            ],
          ]),
          // Hourly sparkline
          if (maxH > 0) ...[
            const SizedBox(height: Spacing.md),
            _HourlySparkline(buckets: data.hourBuckets, max: maxH),
          ],
        ],
      ),
    );
  }
}

class _PillChip extends StatelessWidget {
  const _PillChip({
    required this.icon,
    required this.label,
    this.danger = false,
  });
  final IconData icon;
  final String label;
  final bool danger;

  @override
  Widget build(BuildContext context) => Container(
        padding:
            const EdgeInsets.symmetric(horizontal: Spacing.sm, vertical: 4),
        decoration: BoxDecoration(
          color: danger
              ? Colors.red.withAlpha(60)
              : Colors.white.withAlpha(40),
          borderRadius: BorderRadius.circular(Spacing.radiusPill),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 11, color: Colors.white),
          const SizedBox(width: 3),
          Text(label,
              style: AppTextStyles.eyebrow.copyWith(
                  color: Colors.white, letterSpacing: 0.3, fontSize: 9)),
        ]),
      );
}

// â”€â”€ Hourly sparkline (inside revenue card) â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class _HourlySparkline extends StatelessWidget {
  const _HourlySparkline({required this.buckets, required this.max});
  final List<double> buckets;
  final double max;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now().hour;
    return SizedBox(
      height: 36,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(buckets.length, (i) {
          final ratio  = max > 0 ? buckets[i] / max : 0.0;
          final isNow  = i == now;
          final future = i > now;
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 0.5),
              child: FractionallySizedBox(
                heightFactor: future
                    ? 0.08
                    : ratio.clamp(0.06, 1.0),
                child: Container(
                  decoration: BoxDecoration(
                    color: future
                        ? Colors.white.withAlpha(20)
                        : isNow
                            ? Colors.white
                            : Colors.white.withAlpha(
                                (ratio * 180 + 40).clamp(40, 200).toInt()),
                    borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(2)),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

// â”€â”€ Stats grid â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class _StatsGrid extends StatelessWidget {
  const _StatsGrid({required this.data, required this.columns});
  final _DashData data;
  final int columns;

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,###', 'en');
    final avgOrder = data.todayCount > 0
        ? data.todayRevenue / data.todayCount
        : 0.0;

    final tiles = [
      (
        label: 'LIVE',
        value: '${data.live}',
        sub: 'active orders',
        icon: Icons.local_fire_department_outlined,
        color: AppColors.danger,
      ),
      (
        label: 'DELIVERED',
        value: '${data.delivered}',
        sub: 'today',
        icon: Icons.check_circle_outline_rounded,
        color: AppColors.success,
      ),
      (
        label: 'AVG ORDER',
        value: fmt.format(avgOrder),
        sub: 'MMK',
        icon: Icons.payments_outlined,
        color: AppColors.pickup,
      ),
      (
        label: 'WEEK REV',
        value: _shortFmt(data.weekRevenue),
        sub: 'last 7 days MMK',
        icon: Icons.bar_chart_rounded,
        color: AppColors.primary,
      ),
    ];

    return GridView.count(
      crossAxisCount: columns,
      crossAxisSpacing: Spacing.sm,
      mainAxisSpacing: Spacing.sm,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: columns == 4 ? 1.8 : 1.9,
      children: tiles
          .map((t) => _StatTile(
                label: t.label,
                value: t.value,
                sub: t.sub,
                icon: t.icon,
                color: t.color,
              ))
          .toList(),
    );
  }

  static String _shortFmt(double v) {
    if (v >= 1000000) return '${(v / 1000000).toStringAsFixed(1)}M';
    if (v >= 1000)    return '${(v / 1000).toStringAsFixed(0)}K';
    return v.toStringAsFixed(0);
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.sub,
    required this.icon,
    required this.color,
  });
  final String label;
  final String value;
  final String sub;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Container(
      padding: const EdgeInsets.all(Spacing.md),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(Spacing.radiusMd),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: color.withAlpha(20),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Icon(icon, size: 12, color: color),
            ),
            const SizedBox(width: Spacing.xs),
            Text(label,
                style: context.tsEyebrow.copyWith(fontSize: 9)),
          ]),
          Text(value,
              style: context.tsSectionHead
                  .copyWith(fontSize: 18, color: color)),
          Text(sub,
              style: context.tsMeta
                  .copyWith(fontSize: 9, color: c.textMuted),
              overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}

// â”€â”€ Section header â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    this.subtitle,
    this.onSeeAll,
  });
  final String title;
  final String? subtitle;
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) => Row(children: [
        Text(title, style: context.tsSectionHead),
        if (subtitle != null) ...[
          const SizedBox(width: Spacing.xs),
          Text(subtitle!,
              style: context.tsMeta
                  .copyWith(color: context.appColors.textMuted)),
        ],
        const Spacer(),
        if (onSeeAll != null)
          GestureDetector(
            onTap: onSeeAll,
            child: Text('See all',
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                )),
          ),
      ]);
}

// â”€â”€ 7-day bar chart â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class _WeekBarChart extends StatefulWidget {
  const _WeekBarChart({required this.buckets, required this.labels});
  final List<double> buckets;
  final List<String> labels;

  @override
  State<_WeekBarChart> createState() => _WeekBarChartState();
}

class _WeekBarChartState extends State<_WeekBarChart> {
  int? _tapped;

  @override
  Widget build(BuildContext context) {
    final max = widget.buckets.isEmpty
        ? 0.0
        : widget.buckets.reduce(math.max);
    final fmt = NumberFormat('#,###', 'en');
    final hasData = max > 0;
    final todayIdx = widget.buckets.length - 1;

    final c = context.appColors;
    return Container(
      padding: const EdgeInsets.fromLTRB(
          Spacing.md, Spacing.md, Spacing.md, 0),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(Spacing.radiusLg),
        border: Border.all(color: c.border),
      ),
      child: Column(children: [
        // Tooltip row
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 120),
          child: _tapped != null
              ? Padding(
                  key: ValueKey(_tapped),
                  padding: const EdgeInsets.only(bottom: Spacing.xs),
                  child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle)),
                        const SizedBox(width: 4),
                        Text(
                          widget.buckets[_tapped!] > 0
                              ? '${fmt.format(widget.buckets[_tapped!])} MMK'
                              : 'No revenue',
                          style: AppTextStyles.caption.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(width: 4),
                        Text('· ${widget.labels[_tapped!]}',
                            style: AppTextStyles.meta),
                      ]),
                )
              : const SizedBox(key: ValueKey('idle'), height: 20),
        ),

        if (!hasData)
          Container(
            height: 80,
            alignment: Alignment.center,
            child: const Text('No revenue this week',
                style: AppTextStyles.meta),
          )
        else
          SizedBox(
            height: 80,
            child: CustomPaint(
              painter: _GridLines(borderColor: c.border),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(widget.buckets.length, (i) {
                  final ratio = max > 0 ? widget.buckets[i] / max : 0.0;
                  final isToday = i == todayIdx;
                  final isTapped = _tapped == i;
                  return Expanded(
                    child: GestureDetector(
                      onTapDown: (_) => setState(() => _tapped = i),
                      onTapUp: (_) =>
                          Future.delayed(const Duration(milliseconds: 800),
                              () { if (mounted) setState(() => _tapped = null); }),
                      onTapCancel: () =>
                          setState(() => _tapped = null),
                      child: Padding(
                        padding:
                            const EdgeInsets.symmetric(horizontal: 3),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          height: (80 * ratio.clamp(0.04, 1.0)),
                          decoration: BoxDecoration(
                            color: isTapped
                                ? AppColors.primary
                                : isToday
                                    ? AppColors.primary.withAlpha(200)
                                    : AppColors.primary.withAlpha(100),
                            borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(4)),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),

        // X labels
        const SizedBox(height: 4),
        Row(
          children: List.generate(
            widget.labels.length,
            (i) => Expanded(
              child: Center(
                child: Text(
                  widget.labels[i],
                  style: AppTextStyles.meta.copyWith(
                    fontSize: 9,
                    fontWeight: i == widget.labels.length - 1
                        ? FontWeight.w700
                        : FontWeight.normal,
                    color: i == widget.labels.length - 1
                        ? AppColors.primary
                        : c.textMuted,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: Spacing.sm),
      ]),
    );
  }
}

class _GridLines extends CustomPainter {
  const _GridLines({required this.borderColor});
  final Color borderColor;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = borderColor.withAlpha(100)
      ..strokeWidth = 0.5;
    for (final r in [0.33, 0.66]) {
      final y = size.height * (1 - r);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_GridLines old) => old.borderColor != borderColor;
}

// â”€â”€ Top items card â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class _TopItemsCard extends StatelessWidget {
  const _TopItemsCard({required this.items, required this.fmt});
  final List<({String name, int count, double revenue})> items;
  final NumberFormat fmt;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final maxCount = items.first.count;
    return Container(
      padding: const EdgeInsets.all(Spacing.md),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(Spacing.radiusLg),
        border: Border.all(color: c.border),
      ),
      child: Column(
        children: List.generate(items.length, (i) {
          final item  = items[i];
          final ratio = maxCount > 0 ? item.count / maxCount : 0.0;
          return Padding(
            padding: EdgeInsets.only(
                bottom: i < items.length - 1 ? Spacing.md : 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  // rank badge
                  Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: i == 0
                          ? AppColors.primary
                          : c.surface2,
                      borderRadius:
                          BorderRadius.circular(Spacing.radiusSm - 2),
                    ),
                    child: Center(
                      child: Text('${i + 1}',
                          style: AppTextStyles.eyebrow.copyWith(
                            fontSize: 9,
                            color: i == 0
                                ? Colors.white
                                : c.textMuted,
                          )),
                    ),
                  ),
                  const SizedBox(width: Spacing.sm),
                  Expanded(
                    child: Text(item.name,
                        style: context.tsCardTitle,
                        overflow: TextOverflow.ellipsis),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('${item.count}×',
                          style: context.tsCaption.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          )),
                      Text('${fmt.format(item.revenue)} MMK',
                          style: context.tsMeta
                              .copyWith(color: c.textMuted)),
                    ],
                  ),
                ]),
                const SizedBox(height: 5),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: ratio,
                    minHeight: 4,
                    backgroundColor: c.surface2,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      i == 0
                          ? AppColors.primary
                          : AppColors.primary.withAlpha(130),
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}

// â”€â”€ Live order card â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class _LiveOrderCard extends ConsumerWidget {
  const _LiveOrderCard({required this.order});
  final MerchantOrder order;

  static Color _statusColor(String s) {
    switch (s.toUpperCase()) {
      case 'PLACED':            return AppColors.warning;
      case 'MERCHANT_ACCEPTED': return AppColors.primary;
      case 'PREPARING':         return AppColors.pickup;
      case 'READY':             return AppColors.success;
      default:                  return AppColors.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final color    = _statusColor(order.status);
    final itemsText = order.items.isEmpty
        ? 'No items'
        : order.items.map((i) => '${i.name} ×${i.quantity}').join(', ');
    final fmt = NumberFormat('#,###', 'en');

    final c = context.appColors;
    return Container(
      padding: const EdgeInsets.all(Spacing.md),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(Spacing.radiusMd),
        border: Border.all(color: c.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(order.orderCode,
              style: AppTextStyles.eyebrow
                  .copyWith(color: AppColors.primary, fontSize: 11)),
          const SizedBox(width: Spacing.sm),
          _StatusPill(status: order.displayStatus, color: color),
          const Spacer(),
          Text(_timeAgo(order.createdAt), style: context.tsMeta),
        ]),
        const SizedBox(height: Spacing.xs),
        Text(order.customer.fullName, style: context.tsCardTitle),
        const SizedBox(height: 2),
        Text(itemsText,
            style: context.tsMeta,
            maxLines: 1,
            overflow: TextOverflow.ellipsis),
        const SizedBox(height: Spacing.sm),
        Divider(height: 1, color: c.border),
        const SizedBox(height: Spacing.sm),
        Row(children: [
          Text('${fmt.format(order.totalAmount)} MMK',
              style: context.tsPrice),
          const Spacer(),
          ..._actions(order, ref, context),
        ]),
      ]),
    );
  }

  List<Widget> _actions(MerchantOrder o, WidgetRef ref, BuildContext ctx) {
    final n = ref.read(merchantOrdersControllerProvider.notifier);
    switch (o.status.toUpperCase()) {
      case 'PLACED':
        return [
          _ActionChip(
              label: 'Accept',
              color: AppColors.primary,
              onTap: () => n.accept(o.orderId)),
          const SizedBox(width: Spacing.xs),
          _ActionChip(
              label: 'Reject',
              color: AppColors.danger,
              outline: true,
              onTap: () => n.reject(o.orderId)),
        ];
      case 'MERCHANT_ACCEPTED':
        return [
          _ActionChip(
              label: 'Preparing',
              color: AppColors.pickup,
              onTap: () => n.markPreparing(o.orderId)),
        ];
      case 'PREPARING':
        return [
          _ActionChip(
              label: 'Ready',
              color: AppColors.success,
              onTap: () => n.markReady(o.orderId)),
        ];
      case 'READY':
        if (o.isPickup) {
          return [
            _ActionChip(
                label: 'Picked Up',
                color: AppColors.success,
                onTap: () => n.confirmPickup(o.orderId)),
          ];
        }
        return [
          _ActionChip(
              label: 'Awaiting Rider',
              color: ctx.appColors.textMuted,
              outline: true,
              onTap: () {}),
        ];
      default:
        return [];
    }
  }

  static String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1)  return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    return '${diff.inHours}h ago';
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status, required this.color});
  final String status;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(
            horizontal: Spacing.sm, vertical: 3),
        decoration: BoxDecoration(
          color: color.withAlpha(25),
          borderRadius: BorderRadius.circular(Spacing.radiusPill),
        ),
        child: Text(status,
            style:
                AppTextStyles.eyebrow.copyWith(color: color, fontSize: 9)),
      );
}

class _ActionChip extends StatelessWidget {
  const _ActionChip({
    required this.label,
    required this.color,
    required this.onTap,
    this.outline = false,
  });
  final String label;
  final Color color;
  final VoidCallback onTap;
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
                color: outline ? color : Colors.white,
                fontSize: 10,
              )),
        ),
      );
}

// â”€â”€ Skeleton / empty / error â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class _Skeleton extends StatelessWidget {
  const _Skeleton();
  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Column(
        children: List.generate(
          2,
          (_) => Container(
            margin: const EdgeInsets.only(bottom: Spacing.sm),
            height: 100,
            decoration: BoxDecoration(
              color: c.subtle,
              borderRadius: BorderRadius.circular(Spacing.radiusMd),
            ),
          ),
        ),
      );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message});
  final String message;
  @override
  Widget build(BuildContext context) => Center(
        child: Text(message,
            style: context.tsBody, textAlign: TextAlign.center),
      );
}

class _EmptyLive extends StatelessWidget {
  const _EmptyLive();
  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(Spacing.xl),
        decoration: BoxDecoration(
          color: c.successBg,
          borderRadius: BorderRadius.circular(Spacing.radiusMd),
          border: Border.all(color: AppColors.success.withAlpha(60)),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.check_circle_outline_rounded,
              size: 32, color: AppColors.success),
          const SizedBox(height: Spacing.sm),
          Text('All caught up!', style: context.tsSectionHead),
          Text('No live orders right now.',
              style: context.tsBody.copyWith(color: c.textMuted)),
        ]),
      );
  }
}

