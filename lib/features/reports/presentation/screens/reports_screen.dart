import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_colors_ext.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../app/theme/spacing.dart';
import '../../../../core/responsive/responsive_scaffold.dart';
import '../../../../shared/providers/branch_provider.dart';
import '../../../../shared/widgets/app_error_banner.dart';
import '../../../../shared/widgets/merchant_sidebar.dart';
import '../../../orders/domain/entities/merchant_order.dart';
import '../../../orders/presentation/providers/merchant_orders_provider.dart';

// ── Period ────────────────────────────────────────────────────────────────────

enum ReportPeriod { today, week, month, custom }

extension _PeriodExt on ReportPeriod {
  String get label {
    switch (this) {
      case ReportPeriod.today:  return 'Today';
      case ReportPeriod.week:   return 'This Week';
      case ReportPeriod.month:  return 'This Month';
      case ReportPeriod.custom: return 'Custom';
    }
  }

  int get days {
    switch (this) {
      case ReportPeriod.today:  return 1;
      case ReportPeriod.week:   return 7;
      case ReportPeriod.month:  return 30;
      case ReportPeriod.custom: return 0;
    }
  }
}

// ── Derived analytics ─────────────────────────────────────────────────────────

class _Analytics {
  _Analytics(List<MerchantOrder> allOrders, DateTime from, DateTime to) {
    final filtered = allOrders
        .where((o) =>
            !o.createdAt.isBefore(from) && !o.createdAt.isAfter(to))
        .toList();

    final span = to.difference(from).inDays + 1;
    const excluded = {'CANCELLED', 'MERCHANT_REJECTED', 'RIDER_REJECTED', 'FAILED'};
    orders     = filtered.length;
    delivered  = filtered.where((o) => o.status.toUpperCase() == 'DELIVERED').length;
    cancelled  = filtered.where((o) =>
        o.status.toUpperCase() == 'CANCELLED' ||
        o.status.toUpperCase() == 'MERCHANT_REJECTED').length;
    revenue    = filtered
        .where((o) => !excluded.contains(o.status.toUpperCase()))
        .fold(0.0, (sum, o) => sum + o.totalAmount);
    avgOrder   = orders > 0 ? revenue / orders : 0;
    cancelRate = orders > 0 ? (cancelled / orders) * 100 : 0;
    revenuePoints = _buildBuckets(filtered, from, span);
    xLabels       = _buildXLabels(from, span);
    topItems      = _buildTopItems(filtered);
  }

  late int orders;
  late int delivered;
  late int cancelled;
  late double revenue;
  late double avgOrder;
  late double cancelRate;
  late List<double> revenuePoints;
  late List<String> xLabels;
  late List<({String name, int count, double revenue})> topItems;

  static List<double> _buildBuckets(
      List<MerchantOrder> orders, DateTime from, int span) {
    const excluded = {'CANCELLED', 'MERCHANT_REJECTED', 'RIDER_REJECTED', 'FAILED'};
    if (span == 1) {
      final buckets = List<double>.filled(24, 0);
      for (final o in orders) {
        if (excluded.contains(o.status.toUpperCase())) continue;
        buckets[o.createdAt.hour] += o.totalAmount;
      }
      return buckets;
    }
    final buckets = List<double>.filled(span, 0);
    for (final o in orders) {
      if (excluded.contains(o.status.toUpperCase())) continue;
      final idx = o.createdAt.difference(from).inDays;
      if (idx >= 0 && idx < span) buckets[idx] += o.totalAmount;
    }
    return buckets;
  }

  static List<String> _buildXLabels(DateTime from, int span) {
    if (span == 1) {
      // show every 6 hours
      return List.generate(24, (i) {
        if (i % 6 == 0) return '${i.toString().padLeft(2, '0')}h';
        return '';
      });
    }
    if (span <= 7) {
      final dayFmt = DateFormat('E');
      return List.generate(
          span, (i) => dayFmt.format(from.add(Duration(days: i))));
    }
    if (span <= 31) {
      final dayFmt = DateFormat('d');
      return List.generate(span, (i) {
        final d = from.add(Duration(days: i));
        // show label every 5 days
        if (i % 5 == 0 || i == span - 1) return dayFmt.format(d);
        return '';
      });
    }
    // > 31 days: monthly buckets label
    return List.generate(span, (i) {
      final d = from.add(Duration(days: i));
      if (d.day == 1) return DateFormat('MMM').format(d);
      return '';
    });
  }

  static List<({String name, int count, double revenue})> _buildTopItems(
      List<MerchantOrder> orders) {
    final counts  = <String, int>{};
    final revenue = <String, double>{};
    for (final o in orders) {
      for (final item in o.items) {
        counts[item.name]  = (counts[item.name]  ?? 0) + item.quantity;
        revenue[item.name] = (revenue[item.name] ?? 0) +
            (item.unitPrice * item.quantity);
      }
    }
    final sorted = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return sorted.take(5).map((e) => (
          name:    e.key,
          count:   e.value,
          revenue: revenue[e.key] ?? 0,
        )).toList();
  }
}

// ── Screen ────────────────────────────────────────────────────────────────────

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  ReportPeriod _period = ReportPeriod.today;
  DateTime? _customFrom;
  DateTime? _customTo;

  DateTime get _fromDate {
    if (_period == ReportPeriod.custom && _customFrom != null) {
      return DateTime(_customFrom!.year, _customFrom!.month, _customFrom!.day);
    }
    final now = DateTime.now();
    if (_period == ReportPeriod.today) {
      return DateTime(now.year, now.month, now.day);
    }
    return DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: _period.days - 1));
  }

  DateTime get _toDate {
    if (_period == ReportPeriod.custom && _customTo != null) {
      return DateTime(
          _customTo!.year, _customTo!.month, _customTo!.day, 23, 59, 59);
    }
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day, 23, 59, 59);
  }

  Future<void> _pickCustomRange() async {
    final now = DateTime.now();
    final from = await showDatePicker(
      context: context,
      initialDate: _customFrom ?? now.subtract(const Duration(days: 6)),
      firstDate: DateTime(2024),
      lastDate: now,
      helpText: 'SELECT START DATE',
    );
    if (from == null || !mounted) return;
    final to = await showDatePicker(
      context: context,
      initialDate: _customTo ?? now,
      firstDate: from,
      lastDate: now,
      helpText: 'SELECT END DATE',
    );
    if (to == null || !mounted) return;
    setState(() {
      _customFrom = from;
      _customTo   = to;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ordersState  = ref.watch(merchantOrdersControllerProvider);
    final notifier     = ref.read(merchantOrdersControllerProvider.notifier);
    final branchState  = ref.watch(branchSelectorProvider);
    final branchName   = branchState.activeBranch?.name;
    final fmt          = NumberFormat('#,###', 'en');
    final dateFmt      = DateFormat('d MMM');

    if (ordersState.isLoading && ordersState.orders.isEmpty) {
      return const ResponsiveScaffold(
        title: 'Reports',
        sidebar: MerchantSidebar(),
        body: Center(
            child: CircularProgressIndicator(color: AppColors.primary)),
      );
    }

    final needsCustom = _period == ReportPeriod.custom &&
        (_customFrom == null || _customTo == null);
    final data = needsCustom
        ? null
        : _Analytics(ordersState.orders, _fromDate, _toDate);

    final spanDays = _period == ReportPeriod.custom && data != null
        ? _toDate.difference(_fromDate).inDays + 1
        : _period.days;

    return ResponsiveScaffold(
      title: 'Reports',
      sidebar: const MerchantSidebar(),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: notifier.load,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
              Spacing.screenH, Spacing.base, Spacing.screenH, Spacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Branch indicator
              if (branchName != null) ...[
                _BranchPill(name: branchName),
                const SizedBox(height: Spacing.sm),
              ],

              // Period selector
              _PeriodBar(
                selected: _period,
                onSelect: (p) async {
                  if (p == ReportPeriod.custom) {
                    setState(() => _period = p);
                    await _pickCustomRange();
                  } else {
                    setState(() => _period = p);
                  }
                },
              ),

              // Custom date range display
              if (_period == ReportPeriod.custom) ...[
                const SizedBox(height: Spacing.sm),
                _CustomRangeBanner(
                  from: _customFrom,
                  to: _customTo,
                  dateFmt: dateFmt,
                  onEdit: _pickCustomRange,
                ),
              ],

              const SizedBox(height: Spacing.base),

              if (ordersState.errorMessage != null)
                AppErrorBanner(message: ordersState.errorMessage!),

              if (needsCustom) ...[
                _EmptyCustomRange(onPick: _pickCustomRange),
              ] else if (data != null) ...[
                // Revenue hero
                _RevenueHero(revenue: data.revenue, fmt: fmt),
                const SizedBox(height: Spacing.md),

                // Stats grid
                LayoutBuilder(
                  builder: (context, constraints) {
                    final cols = constraints.maxWidth >= 900 ? 4 : 2;
                    return _StatsGrid(data: data, fmt: fmt, columns: cols);
                  },
                ),
                const SizedBox(height: Spacing.base),

                // Revenue chart
                _ChartHeader(
                  title: 'Revenue Trend',
                  subtitle: spanDays == 1 ? 'By hour' : 'By day',
                ),
                const SizedBox(height: Spacing.sm),
                _BarChart(
                  points: data.revenuePoints,
                  labels: data.xLabels,
                  fmt: fmt,
                ),
                const SizedBox(height: Spacing.base),

                // Order status breakdown
                const Text('Order Breakdown',
                    style: AppTextStyles.sectionHead),
                const SizedBox(height: Spacing.sm),
                _OrderBreakdown(data: data),
                const SizedBox(height: Spacing.base),

                // Top items
                if (data.topItems.isNotEmpty) ...[
                  const _ChartHeader(
                    title: 'Top Items',
                    subtitle: 'By quantity sold',
                  ),
                  const SizedBox(height: Spacing.sm),
                  _TopItemsList(
                    items: data.topItems,
                    fmt: fmt,
                  ),
                ] else
                  _EmptyTopItems(period: _period),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ── Branch pill ───────────────────────────────────────────────────────────────

class _BranchPill extends StatelessWidget {
  const _BranchPill({required this.name});
  final String name;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: Spacing.sm, vertical: 4),
            decoration: BoxDecoration(
              color: c.brandMuted,
              borderRadius: BorderRadius.circular(Spacing.radiusPill),
              border: Border.all(color: AppColors.primary.withAlpha(60)),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.store_outlined,
                  size: 11, color: AppColors.primary),
              const SizedBox(width: 4),
              Text(name,
                  style: AppTextStyles.eyebrow
                      .copyWith(color: AppColors.primary, fontSize: 10)),
            ]),
          ),
        ],
      );
  }
}

// ── Period bar ────────────────────────────────────────────────────────────────

class _PeriodBar extends StatelessWidget {
  const _PeriodBar({required this.selected, required this.onSelect});
  final ReportPeriod selected;
  final Future<void> Function(ReportPeriod) onSelect;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Container(
      height: 36,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: c.subtle,
        borderRadius: BorderRadius.circular(Spacing.radiusMd),
        border: Border.all(color: c.border),
      ),
      child: Row(
        children: ReportPeriod.values.map((p) {
          final sel = p == selected;
          return Expanded(
            child: GestureDetector(
              onTap: () => onSelect(p),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                decoration: BoxDecoration(
                  color: sel ? c.card : Colors.transparent,
                  borderRadius: BorderRadius.circular(Spacing.radiusSm),
                  boxShadow: sel
                      ? [
                          BoxShadow(
                            color: Colors.black.withAlpha(18),
                            blurRadius: 4,
                            offset: const Offset(0, 1),
                          ),
                        ]
                      : null,
                ),
                child: Center(
                  child: Text(
                    p.label,
                    style: AppTextStyles.eyebrow.copyWith(
                      color:
                          sel ? c.textPrimary : c.textMuted,
                      fontSize: 10,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ── Custom range banner ───────────────────────────────────────────────────────

class _CustomRangeBanner extends StatelessWidget {
  const _CustomRangeBanner({
    required this.from,
    required this.to,
    required this.dateFmt,
    required this.onEdit,
  });
  final DateTime? from;
  final DateTime? to;
  final DateFormat dateFmt;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onEdit,
        child: Container(
          padding: const EdgeInsets.symmetric(
              horizontal: Spacing.md, vertical: Spacing.sm),
          decoration: BoxDecoration(
            color: AppColors.primary.withAlpha(15),
            borderRadius: BorderRadius.circular(Spacing.radiusMd),
            border: Border.all(color: AppColors.primary.withAlpha(60)),
          ),
          child: Row(children: [
            const Icon(Icons.date_range_rounded,
                size: 14, color: AppColors.primary),
            const SizedBox(width: Spacing.sm),
            Expanded(
              child: Text(
                from == null || to == null
                    ? 'Tap to select date range'
                    : '${dateFmt.format(from!)} → ${dateFmt.format(to!)}',
                style: AppTextStyles.caption
                    .copyWith(color: AppColors.primary),
              ),
            ),
            const Icon(Icons.edit_rounded, size: 12, color: AppColors.primary),
          ]),
        ),
      );
}

// ── Revenue hero ──────────────────────────────────────────────────────────────

class _RevenueHero extends StatelessWidget {
  const _RevenueHero({required this.revenue, required this.fmt});
  final double revenue;
  final NumberFormat fmt;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(Spacing.base),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(Spacing.radiusLg),
      ),
      child: Row(children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('TOTAL REVENUE',
                  style: AppTextStyles.eyebrow
                      .copyWith(color: Colors.white.withAlpha(128))),
              const SizedBox(height: 4),
              Text(
                fmt.format(revenue),
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              Text('MMK',
                  style: AppTextStyles.meta
                      .copyWith(color: Colors.white.withAlpha(140))),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.all(Spacing.md),
          decoration: BoxDecoration(
            color: Colors.white.withAlpha(30),
            borderRadius: BorderRadius.circular(Spacing.radiusMd),
          ),
          child: const Icon(Icons.bar_chart_rounded,
              size: 32, color: Colors.white),
        ),
      ]),
    );
  }
}

// ── Stats grid ────────────────────────────────────────────────────────────────

class _StatsGrid extends StatelessWidget {
  const _StatsGrid(
      {required this.data, required this.fmt, required this.columns});
  final _Analytics data;
  final NumberFormat fmt;
  final int columns;

  @override
  Widget build(BuildContext context) {
    final tiles = [
      (label: 'ORDERS',      value: '${data.orders}',
          icon: Icons.receipt_long_rounded,         color: AppColors.primary),
      (label: 'AVG ORDER',   value: fmt.format(data.avgOrder),
          icon: Icons.payments_rounded,             color: AppColors.pickup),
      (label: 'CANCEL RATE', value: '${data.cancelRate.toStringAsFixed(1)}%',
          icon: Icons.cancel_rounded,               color: AppColors.danger),
      (label: 'DELIVERED',   value: '${data.delivered}',
          icon: Icons.check_circle_rounded,         color: AppColors.success),
    ];
    return GridView.count(
      crossAxisCount: columns,
      crossAxisSpacing: Spacing.sm,
      mainAxisSpacing: Spacing.sm,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: columns == 4 ? 2.2 : 2.4,
      children: tiles
          .map((t) => _StatTile(
                label: t.label,
                value: t.value,
                icon: t.icon,
                color: t.color,
              ))
          .toList(),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });
  final String label;
  final String value;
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
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: color.withAlpha(20),
            borderRadius: BorderRadius.circular(Spacing.radiusSm),
          ),
          child: Icon(icon, size: 14, color: color),
        ),
        const SizedBox(width: Spacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(label,
                  style: AppTextStyles.eyebrow.copyWith(fontSize: 9)),
              Text(value,
                  style: AppTextStyles.sectionHead
                      .copyWith(color: color, fontSize: 15),
                  overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
      ]),
    );
  }
}

// ── Chart header ──────────────────────────────────────────────────────────────

class _ChartHeader extends StatelessWidget {
  const _ChartHeader({required this.title, required this.subtitle});
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: AppTextStyles.sectionHead),
          Text(subtitle, style: AppTextStyles.meta),
        ],
      );
}

// ── Bar chart (with X labels + Y grid + tooltip) ──────────────────────────────

class _BarChart extends StatefulWidget {
  const _BarChart({
    required this.points,
    required this.labels,
    required this.fmt,
  });
  final List<double> points;
  final List<String> labels;
  final NumberFormat fmt;

  @override
  State<_BarChart> createState() => _BarChartState();
}

class _BarChartState extends State<_BarChart> {
  int? _hoveredIndex;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final nonZero = widget.points.where((p) => p > 0).toList();
    if (nonZero.isEmpty) {
      return Container(
        height: 160,
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: BorderRadius.circular(Spacing.radiusLg),
          border: Border.all(color: c.border),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.bar_chart_rounded,
                  size: 32, color: c.border),
              const SizedBox(height: Spacing.xs),
              const Text('No revenue data', style: AppTextStyles.meta),
            ],
          ),
        ),
      );
    }

    final max  = widget.points.reduce((a, b) => a > b ? a : b);
    final pts  = widget.points;
    final lbls = widget.labels;

    return Container(
      padding: const EdgeInsets.fromLTRB(
          Spacing.md, Spacing.md, Spacing.md, 0),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(Spacing.radiusLg),
        border: Border.all(color: c.border),
      ),
      child: Column(children: [
        // Tooltip
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 150),
          child: _hoveredIndex != null && pts[_hoveredIndex!] > 0
              ? Padding(
                  key: ValueKey(_hoveredIndex),
                  padding: const EdgeInsets.only(bottom: Spacing.xs),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${widget.fmt.format(pts[_hoveredIndex!])} MMK',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                )
              : const SizedBox(key: ValueKey('empty'), height: 20),
        ),

        // Y-grid + bars
        SizedBox(
          height: 100,
          child: CustomPaint(
            painter: _GridPainter(max: max, borderColor: c.border),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(pts.length, (i) {
                final ratio = max > 0 ? pts[i] / max : 0.0;
                final isHov = _hoveredIndex == i;
                return Expanded(
                  child: GestureDetector(
                    onTapDown: (_) => setState(() => _hoveredIndex = i),
                    onTapUp: (_) => setState(() => _hoveredIndex = null),
                    onTapCancel: () => setState(() => _hoveredIndex = null),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 1),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Flexible(
                            child: FractionallySizedBox(
                              heightFactor: ratio.clamp(0.02, 1.0),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 100),
                                decoration: BoxDecoration(
                                  color: pts[i] > 0
                                      ? (isHov
                                          ? AppColors.primary
                                          : AppColors.primary.withAlpha(160))
                                      : c.subtle,
                                  borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(3)),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),

        // X-axis labels
        const SizedBox(height: 4),
        Row(
          children: List.generate(lbls.length, (i) => Expanded(
            child: Center(
              child: Text(
                lbls[i],
                style: AppTextStyles.meta.copyWith(fontSize: 8),
                overflow: TextOverflow.visible,
              ),
            ),
          )),
        ),
        const SizedBox(height: Spacing.sm),
      ]),
    );
  }
}

class _GridPainter extends CustomPainter {
  const _GridPainter({required this.max, required this.borderColor});
  final double max;
  final Color borderColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (max <= 0) return;
    final paint = Paint()
      ..color = borderColor.withAlpha(120)
      ..strokeWidth = 0.5;
    // 3 horizontal grid lines at 25%, 50%, 75%
    for (final ratio in [0.25, 0.5, 0.75]) {
      final y = size.height * (1 - ratio);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_GridPainter old) => old.max != max;
}

// ── Order breakdown ───────────────────────────────────────────────────────────

class _OrderBreakdown extends StatelessWidget {
  const _OrderBreakdown({required this.data});
  final _Analytics data;

  @override
  Widget build(BuildContext context) {
    final live = math.max(0, data.orders - data.delivered - data.cancelled);
    final rows = [
      (label: 'Delivered',   count: data.delivered, color: AppColors.success),
      (label: 'Cancelled',   count: data.cancelled, color: AppColors.danger),
      (label: 'In Progress', count: live,            color: AppColors.pickup),
    ];
    final c = context.appColors;
    return Container(
      padding: const EdgeInsets.all(Spacing.md),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(Spacing.radiusLg),
        border: Border.all(color: c.border),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        // Mini donut
        SizedBox(
          width: 72,
          height: 72,
          child: CustomPaint(
            painter: _DonutPainter(
              delivered:   data.delivered,
              cancelled:   data.cancelled,
              inProgress:  live,
              total:       data.orders,
              borderColor: c.border,
            ),
            child: Center(
              child: Text(
                '${data.orders}',
                style: AppTextStyles.sectionHead.copyWith(fontSize: 14),
              ),
            ),
          ),
        ),
        const SizedBox(width: Spacing.base),
        Expanded(
          child: Column(
            children: rows.map((r) {
              final pct = data.orders > 0 ? r.count / data.orders : 0.0;
              return Padding(
                padding: const EdgeInsets.only(bottom: Spacing.sm),
                child: Row(children: [
                  Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                          color: r.color, shape: BoxShape.circle)),
                  const SizedBox(width: Spacing.sm),
                  Expanded(
                      child: Text(r.label, style: AppTextStyles.body)),
                  Text('${r.count}', style: AppTextStyles.cardTitle),
                  const SizedBox(width: Spacing.sm),
                  SizedBox(
                    width: 60,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: pct,
                        minHeight: 5,
                        backgroundColor: c.surface2,
                        valueColor:
                            AlwaysStoppedAnimation<Color>(r.color),
                      ),
                    ),
                  ),
                ]),
              );
            }).toList(),
          ),
        ),
      ]),
    );
  }
}

class _DonutPainter extends CustomPainter {
  const _DonutPainter({
    required this.delivered,
    required this.cancelled,
    required this.inProgress,
    required this.total,
    required this.borderColor,
  });
  final int delivered;
  final int cancelled;
  final int inProgress;
  final int total;
  final Color borderColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (total == 0) {
      final bg = Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10;
      canvas.drawCircle(
          Offset(size.width / 2, size.height / 2),
          (size.width - 10) / 2,
          bg);
      return;
    }
    final rect = Rect.fromCircle(
      center: Offset(size.width / 2, size.height / 2),
      radius: (size.width - 10) / 2,
    );
    const strokeW = 10.0;
    final segments = [
      (count: delivered,  color: AppColors.success),
      (count: cancelled,  color: AppColors.danger),
      (count: inProgress, color: AppColors.pickup),
    ];
    double startAngle = -math.pi / 2;
    for (final seg in segments) {
      if (seg.count == 0) continue;
      final sweep = (seg.count / total) * 2 * math.pi;
      canvas.drawArc(
        rect,
        startAngle,
        sweep,
        false,
        Paint()
          ..color = seg.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeW
          ..strokeCap = StrokeCap.butt,
      );
      startAngle += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) =>
      old.delivered != delivered ||
      old.cancelled != cancelled ||
      old.inProgress != inProgress;
}

// ── Top items list ────────────────────────────────────────────────────────────

class _TopItemsList extends StatelessWidget {
  const _TopItemsList({required this.items, required this.fmt});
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
                  // Rank badge
                  Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: i == 0
                          ? AppColors.primary
                          : c.surface2,
                      borderRadius:
                          BorderRadius.circular(Spacing.radiusSm),
                    ),
                    child: Center(
                      child: Text(
                        '${i + 1}',
                        style: AppTextStyles.eyebrow.copyWith(
                          fontSize: 9,
                          color: i == 0
                              ? Colors.white
                              : c.textMuted,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: Spacing.sm),
                  Expanded(
                      child: Text(item.name,
                          style: AppTextStyles.cardTitle,
                          overflow: TextOverflow.ellipsis)),
                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text('${item.count} sold',
                        style: AppTextStyles.meta),
                    Text('${fmt.format(item.revenue)} MMK',
                        style: AppTextStyles.caption
                            .copyWith(color: c.textMuted)),
                  ]),
                ]),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: ratio,
                    minHeight: 5,
                    backgroundColor: c.surface2,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      i == 0 ? AppColors.primary : AppColors.primary.withAlpha(120),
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

// ── Empty states ──────────────────────────────────────────────────────────────

class _EmptyTopItems extends StatelessWidget {
  const _EmptyTopItems({required this.period});
  final ReportPeriod period;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Container(
        padding: const EdgeInsets.all(Spacing.base),
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: BorderRadius.circular(Spacing.radiusLg),
          border: Border.all(color: c.border),
        ),
        child: Center(
          child: Text(
            'No delivered orders ${period.label.toLowerCase()}',
            style: AppTextStyles.meta,
          ),
        ),
      );
  }
}

class _EmptyCustomRange extends StatelessWidget {
  const _EmptyCustomRange({required this.onPick});
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: Spacing.xl),
            Icon(Icons.date_range_rounded,
                size: 48, color: c.border),
            const SizedBox(height: Spacing.md),
            const Text('Select a date range to view reports',
                style: AppTextStyles.meta),
            const SizedBox(height: Spacing.base),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(Spacing.radiusMd)),
              ),
              icon: const Icon(Icons.calendar_today_rounded, size: 16),
              label: const Text('Pick dates',
                  style: AppTextStyles.buttonLabel),
              onPressed: onPick,
            ),
            const SizedBox(height: Spacing.xl),
          ],
        ),
      );
  }
}
