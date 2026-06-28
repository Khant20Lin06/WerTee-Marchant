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
import '../../domain/entities/promotion.dart';
import '../providers/promotions_provider.dart';

class PromotionsScreen extends ConsumerWidget {
  const PromotionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final branchAsync = ref.watch(activeBranchIdProvider);
    return branchAsync.when(
      loading: () => const Scaffold(
        body: Center(
            child: CircularProgressIndicator(color: AppColors.primary)),
      ),
      error: (e, _) => Scaffold(
          body: Center(child: Text(e.toString()))),
      data: (branchId) => branchId.isEmpty
          ? const _NoBranch()
          : const _PromotionsBody(),
    );
  }
}

class _NoBranch extends StatelessWidget {
  const _NoBranch();
  @override
  Widget build(BuildContext context) {
    return ResponsiveScaffold(
      title: 'Promotions',
      sidebar: const MerchantSidebar(),
      body: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.local_offer_outlined,
              size: 56, color: context.appColors.textMuted),
          const SizedBox(height: Spacing.base),
          Text('No branch configured', style: context.tsSectionHead),
        ]),
      ),
    );
  }
}

// ── Main body ─────────────────────────────────────────────────────────────────

class _PromotionsBody extends ConsumerStatefulWidget {
  const _PromotionsBody();
  @override
  ConsumerState<_PromotionsBody> createState() => _PromotionsBodyState();
}

class _PromotionsBodyState extends ConsumerState<_PromotionsBody> {
  bool _showActive = true;

  @override
  Widget build(BuildContext context) {
    final state    = ref.watch(promotionsControllerProvider);
    final notifier = ref.read(promotionsControllerProvider.notifier);

    final promos = _showActive
        ? state.promotions.where((p) => p.isLive).toList()
        : state.promotions;

    return ResponsiveScaffold(
      title: 'Promotions',
      sidebar: const MerchantSidebar(),
      body: Column(children: [
        _Header(
          showActive: _showActive,
          onToggle: (v) => setState(() => _showActive = v),
          onAdd: () => _showAddSheet(context, notifier),
        ),
        Expanded(
          child: RefreshIndicator(
            color: AppColors.primary,
            onRefresh: notifier.load,
            child: _buildBody(context, state, promos, notifier),
          ),
        ),
      ]),
    );
  }

  Widget _buildBody(
    BuildContext context,
    PromotionsState state,
    List<Promotion> promos,
    PromotionsController notifier,
  ) {
    if (state.isLoading && state.promotions.isEmpty) {
      return const Center(
          child: CircularProgressIndicator(color: AppColors.primary));
    }
    if (state.errorMessage != null && state.promotions.isEmpty) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.wifi_off_rounded,
              size: 48, color: context.appColors.textMuted),
          const SizedBox(height: Spacing.md),
          Text(state.errorMessage!, style: context.tsBody),
          const SizedBox(height: Spacing.md),
          OutlinedButton(
              onPressed: notifier.load, child: const Text('Retry')),
        ]),
      );
    }
    if (promos.isEmpty) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.local_offer_outlined,
              size: 56, color: context.appColors.textMuted.withAlpha(120)),
          const SizedBox(height: Spacing.base),
          Text('No promotions', style: context.tsSectionHead),
          Text(
            _showActive
                ? 'No active promotions. Tap "+ Add" to create one.'
                : 'No promotions yet.',
            style: context.tsBody.copyWith(color: context.appColors.textMuted),
          ),
        ]),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(Spacing.screenH),
      itemCount: promos.length,
      separatorBuilder: (_, __) => const SizedBox(height: Spacing.sm),
      itemBuilder: (ctx, i) => _PromoCard(
        promo: promos[i],
        onToggle: (v) => notifier.toggle(promos[i].promotionId, v),
        onEdit: () => _showEditSheet(ctx, promos[i], notifier),
        onDelete: () => _confirmDelete(ctx, promos[i], notifier),
      ),
    );
  }

  void _showAddSheet(
      BuildContext context, PromotionsController notifier) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.appColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _AddPromoSheet(onCreate: notifier.create),
    );
  }

  void _showEditSheet(BuildContext context, Promotion promo,
      PromotionsController notifier) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.appColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _EditPromoSheet(promo: promo, onSave: notifier.edit),
    );
  }

  Future<void> _confirmDelete(BuildContext context, Promotion promo,
      PromotionsController notifier) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete promotion?'),
        content: Text(
          'Remove "${promo.name}" (${promo.code})? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: AppColors.danger),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final ok = await notifier.delete(promo.promotionId);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(ok ? '${promo.name} deleted' : 'Failed to delete'),
        backgroundColor: ok ? AppColors.success : AppColors.danger,
      ));
    }
  }
}

// ── Header ────────────────────────────────────────────────────────────────────

class _Header extends StatelessWidget {
  const _Header({
    required this.showActive,
    required this.onToggle,
    required this.onAdd,
  });
  final bool showActive;
  final void Function(bool) onToggle;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: Spacing.screenH, vertical: Spacing.sm),
      decoration: BoxDecoration(
        color: c.card,
        border: Border(bottom: BorderSide(color: c.border)),
      ),
      child: Row(children: [
        _Chip(
            label: 'Active',
            selected: showActive,
            onTap: () => onToggle(true)),
        const SizedBox(width: Spacing.xs),
        _Chip(
            label: 'All',
            selected: !showActive,
            onTap: () => onToggle(false)),
        const Spacer(),
        GestureDetector(
          onTap: onAdd,
          child: Container(
            padding: const EdgeInsets.symmetric(
                horizontal: Spacing.md, vertical: Spacing.xs),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(Spacing.radiusMd),
            ),
            child: const Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.add_rounded, size: 14, color: Colors.white),
              SizedBox(width: 4),
              Text('Add',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                  )),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(
      {required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(
            horizontal: Spacing.md, vertical: Spacing.xs),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : context.appColors.subtle,
          borderRadius: BorderRadius.circular(Spacing.radiusPill),
          border: Border.all(
              color: selected ? AppColors.primary : context.appColors.border),
        ),
        child: Text(label,
            style: context.tsEyebrow.copyWith(
              color: selected ? Colors.white : context.appColors.textSecondary,
              fontSize: 11,
            )),
      ),
    );
  }
}

// ── Promo card ────────────────────────────────────────────────────────────────

class _PromoCard extends StatelessWidget {
  const _PromoCard({
    required this.promo,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
  });
  final Promotion promo;
  final void Function(bool) onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  Color get _typeColor {
    switch (promo.discountType) {
      case PromotionDiscountType.percentage:
        return AppColors.primary;
      case PromotionDiscountType.freeDelivery:
        return AppColors.success;
      case PromotionDiscountType.fixed:
        return AppColors.pickup;
    }
  }

  String get _valueLabel {
    switch (promo.discountType) {
      case PromotionDiscountType.percentage:
        return '${promo.discountValue.toStringAsFixed(0)}% OFF';
      case PromotionDiscountType.freeDelivery:
        return 'Free Delivery';
      case PromotionDiscountType.fixed:
        return '${NumberFormat('#,###').format(promo.discountValue)} MMK OFF';
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final expired  = promo.isExpired;
    final daysLeft = promo.endsAt?.difference(DateTime.now()).inDays;

    return Container(
      padding: const EdgeInsets.all(Spacing.md),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(Spacing.radiusLg),
        border: Border.all(
            color: expired ? c.border : _typeColor.withAlpha(60)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            // Type badge
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: Spacing.sm, vertical: 3),
              decoration: BoxDecoration(
                color: _typeColor.withAlpha(25),
                borderRadius: BorderRadius.circular(Spacing.radiusPill),
              ),
              child: Text(_valueLabel,
                  style: context.tsEyebrow
                      .copyWith(color: _typeColor, fontSize: 9)),
            ),
            const SizedBox(width: Spacing.sm),
            Expanded(
              child: Text(promo.name,
                  style: context.tsCardTitle,
                  overflow: TextOverflow.ellipsis),
            ),
            // Active toggle
            Switch(
              value: promo.isActive && !expired,
              onChanged: expired ? null : onToggle,
              activeTrackColor: AppColors.primary,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ]),
          const SizedBox(height: Spacing.xs),
          // Code chip
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: Spacing.sm, vertical: 3),
            decoration: BoxDecoration(
              color: c.subtle,
              borderRadius: BorderRadius.circular(Spacing.radiusSm),
              border: Border.all(color: c.border),
            ),
            child: Text(promo.code,
                style: context.tsEyebrow
                    .copyWith(color: AppColors.primary, fontSize: 11)),
          ),
          if (promo.description != null &&
              promo.description!.isNotEmpty) ...[
            const SizedBox(height: Spacing.xs),
            Text(promo.description!,
                style: context.tsMeta,
                maxLines: 2,
                overflow: TextOverflow.ellipsis),
          ],
          const SizedBox(height: Spacing.sm),
          // Edit / Delete row
          Row(children: [
            GestureDetector(
              onTap: onEdit,
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: Spacing.sm, vertical: 4),
                decoration: BoxDecoration(
                  color: c.brandMuted,
                  borderRadius: BorderRadius.circular(Spacing.radiusSm),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.edit_rounded,
                      size: 11, color: AppColors.primary),
                  const SizedBox(width: 3),
                  Text('Edit',
                      style: context.tsEyebrow
                          .copyWith(color: AppColors.primary, fontSize: 10)),
                ]),
              ),
            ),
            const SizedBox(width: Spacing.xs),
            GestureDetector(
              onTap: onDelete,
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: Spacing.sm, vertical: 4),
                decoration: BoxDecoration(
                  color: c.dangerBg,
                  borderRadius: BorderRadius.circular(Spacing.radiusSm),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.delete_outline_rounded,
                      size: 11, color: AppColors.danger),
                  const SizedBox(width: 3),
                  Text('Delete',
                      style: context.tsEyebrow
                          .copyWith(color: AppColors.danger, fontSize: 10)),
                ]),
              ),
            ),
          ]),
          const SizedBox(height: Spacing.sm),
          // Expiry row
          Row(children: [
            Icon(Icons.access_time_rounded,
                size: 12, color: c.textMuted),
            const SizedBox(width: 4),
            Text(
              expired
                  ? 'Expired'
                  : daysLeft == null
                      ? 'No expiry'
                      : daysLeft == 0
                          ? 'Expires today'
                          : '$daysLeft days left',
              style: context.tsMeta.copyWith(
                color: expired || (daysLeft != null && daysLeft <= 1)
                    ? AppColors.danger
                    : c.textMuted,
              ),
            ),
            if (promo.minimumSubtotalAmount > 0) ...[
              const Spacer(),
              Text(
                'Min ${NumberFormat('#,###').format(promo.minimumSubtotalAmount)} MMK',
                style: context.tsMeta,
              ),
            ],
          ]),
        ],
      ),
    );
  }
}

// ── Add promo sheet ───────────────────────────────────────────────────────────

class _AddPromoSheet extends StatefulWidget {
  const _AddPromoSheet({required this.onCreate});
  final Future<void> Function(Map<String, dynamic>) onCreate;

  @override
  State<_AddPromoSheet> createState() => _AddPromoSheetState();
}

class _AddPromoSheetState extends State<_AddPromoSheet> {
  final _nameCtrl    = TextEditingController();
  final _descCtrl    = TextEditingController();
  final _codeCtrl    = TextEditingController();
  final _valueCtrl   = TextEditingController();
  final _minCtrl     = TextEditingController(text: '0');
  final _maxCtrl     = TextEditingController();
  final _limitCtrl   = TextEditingController();
  PromotionDiscountType _type = PromotionDiscountType.percentage;
  DateTime? _startsAt;
  DateTime? _endsAt;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _codeCtrl.dispose();
    _valueCtrl.dispose();
    _minCtrl.dispose();
    _maxCtrl.dispose();
    _limitCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate(bool isStart) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: isStart ? (_startsAt ?? now) : (_endsAt ?? now.add(const Duration(days: 7))),
      firstDate: now.subtract(const Duration(days: 1)),
      lastDate: now.add(const Duration(days: 365 * 2)),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _startsAt = picked;
      } else {
        _endsAt = picked;
      }
    });
  }

  Future<void> _submit() async {
    setState(() => _error = null);
    if (_nameCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Name is required');
      return;
    }
    if (_codeCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Promo code is required');
      return;
    }
    final rawValue = _valueCtrl.text.trim().replaceAll('%', '').replaceAll(',', '').trim();
    if (_type != PromotionDiscountType.freeDelivery &&
        (rawValue.isEmpty || double.tryParse(rawValue) == null)) {
      setState(() => _error = 'Enter a valid discount value');
      return;
    }

    setState(() => _submitting = true);
    try {
      await widget.onCreate({
        'name': _nameCtrl.text.trim(),
        'code': _codeCtrl.text.trim().toUpperCase(),
        if (_descCtrl.text.trim().isNotEmpty)
          'description': _descCtrl.text.trim(),
        'discountType': _typeString(_type),
        'discountValue': _type == PromotionDiscountType.freeDelivery
            ? 0
            : double.tryParse(rawValue) ?? 0,
        'minimumSubtotalAmount':
            double.tryParse(_minCtrl.text.trim()) ?? 0,
        if (_maxCtrl.text.trim().isNotEmpty)
          'maximumDiscountAmount':
              double.tryParse(_maxCtrl.text.trim()),
        if (_limitCtrl.text.trim().isNotEmpty)
          'perCustomerLimit': int.tryParse(_limitCtrl.text.trim()),
        'isActive': true,
        if (_startsAt != null) 'startsAt': _startsAt!.toIso8601String(),
        if (_endsAt != null) 'endsAt': _endsAt!.toIso8601String(),
      });
      if (mounted) Navigator.pop(context);
    } catch (_) {
      setState(() {
        _submitting = false;
        _error = 'Failed to create promotion. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateFmt = DateFormat('MMM d, yyyy');
    return DraggableScrollableSheet(
      initialChildSize: 0.92,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (_, ctrl) => Padding(
        padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Column(children: [
          // Handle + header
          const _SheetHeader(title: 'New Promotion'),
          // Scrollable fields
          Expanded(
            child: ListView(
              controller: ctrl,
              padding: const EdgeInsets.fromLTRB(
                  Spacing.base, 0, Spacing.base, Spacing.xl),
              children: [
                if (_error != null) ...[
                  _ErrorBanner(message: _error!),
                  const SizedBox(height: Spacing.sm),
                ],
                const _SLabel('Basic info'),
                _Field(controller: _nameCtrl, label: 'Promotion name'),
                const SizedBox(height: Spacing.sm),
                _Field(controller: _descCtrl, label: 'Description (optional)', maxLines: 2),
                const SizedBox(height: Spacing.sm),
                _Field(
                  controller: _codeCtrl,
                  label: 'Promo code',
                  hint: 'e.g. SUMMER20',
                  textCapitalization: TextCapitalization.characters,
                ),
                const SizedBox(height: Spacing.base),
                const _SLabel('Discount type'),
                Row(children: [
                  _TypeBtn(
                    label: '% OFF',
                    selected: _type == PromotionDiscountType.percentage,
                    onTap: () => setState(
                        () => _type = PromotionDiscountType.percentage),
                  ),
                  const SizedBox(width: Spacing.xs),
                  _TypeBtn(
                    label: 'Fixed',
                    selected: _type == PromotionDiscountType.fixed,
                    onTap: () =>
                        setState(() => _type = PromotionDiscountType.fixed),
                  ),
                  const SizedBox(width: Spacing.xs),
                  _TypeBtn(
                    label: 'Free Del.',
                    selected: _type == PromotionDiscountType.freeDelivery,
                    onTap: () => setState(
                        () => _type = PromotionDiscountType.freeDelivery),
                  ),
                ]),
                if (_type != PromotionDiscountType.freeDelivery) ...[
                  const SizedBox(height: Spacing.sm),
                  _Field(
                    controller: _valueCtrl,
                    label: _type == PromotionDiscountType.percentage
                        ? 'Discount % (e.g. 20)'
                        : 'Discount amount (MMK)',
                    keyboardType: TextInputType.number,
                  ),
                ],
                const SizedBox(height: Spacing.base),
                const _SLabel('Conditions'),
                _Field(
                  controller: _minCtrl,
                  label: 'Minimum order amount (MMK)',
                  keyboardType: TextInputType.number,
                ),
                if (_type == PromotionDiscountType.percentage) ...[
                  const SizedBox(height: Spacing.sm),
                  _Field(
                    controller: _maxCtrl,
                    label: 'Maximum discount cap (MMK, optional)',
                    keyboardType: TextInputType.number,
                  ),
                ],
                const SizedBox(height: Spacing.sm),
                _Field(
                  controller: _limitCtrl,
                  label: 'Per-customer use limit (optional, e.g. 1)',
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: Spacing.base),
                const _SLabel('Validity period'),
                Row(children: [
                  Expanded(
                    child: _DateChip(
                      label: 'Start date',
                      value: _startsAt != null
                          ? dateFmt.format(_startsAt!)
                          : 'Now',
                      onTap: () => _pickDate(true),
                    ),
                  ),
                  const SizedBox(width: Spacing.sm),
                  Expanded(
                    child: _DateChip(
                      label: 'End date',
                      value: _endsAt != null
                          ? dateFmt.format(_endsAt!)
                          : 'No expiry',
                      onTap: () => _pickDate(false),
                      onClear: _endsAt != null
                          ? () => setState(() => _endsAt = null)
                          : null,
                    ),
                  ),
                ]),
                const SizedBox(height: Spacing.lg),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(Spacing.radiusMd)),
                    ),
                    onPressed: _submitting ? null : _submit,
                    child: _submitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2),
                          )
                        : const Text('Create Promotion',
                            style: AppTextStyles.buttonLabel),
                  ),
                ),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}

String _typeString(PromotionDiscountType t) {
  switch (t) {
    case PromotionDiscountType.percentage:   return 'PERCENTAGE';
    case PromotionDiscountType.freeDelivery: return 'FREE_DELIVERY';
    case PromotionDiscountType.fixed:        return 'FIXED';
  }
}

// ── Shared sheet helpers ──────────────────────────────────────────────────────

class _SheetHeader extends StatelessWidget {
  const _SheetHeader({required this.title, this.onClose});
  final String title;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(
            Spacing.base, Spacing.md, Spacing.xs, Spacing.sm),
        child: Column(children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: context.appColors.border,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
          const SizedBox(height: Spacing.md),
          Row(children: [
            Expanded(
                child: Text(title, style: context.tsSectionHead)),
            if (onClose != null)
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: onClose,
                color: context.appColors.textMuted,
                iconSize: 20,
              ),
          ]),
        ]),
      );
}

class _SLabel extends StatelessWidget {
  const _SLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: Spacing.xs),
        child: Text(text,
            style: context.tsEyebrow
                .copyWith(color: context.appColors.textMuted, fontSize: 10)),
      );
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(Spacing.sm),
        decoration: BoxDecoration(
          color: context.appColors.dangerBg,
          borderRadius: BorderRadius.circular(Spacing.radiusMd),
          border: Border.all(color: AppColors.danger.withAlpha(60)),
        ),
        child: Row(children: [
          const Icon(Icons.error_outline_rounded,
              size: 14, color: AppColors.danger),
          const SizedBox(width: Spacing.xs),
          Expanded(
            child: Text(message,
                style: context.tsMeta.copyWith(color: AppColors.danger)),
          ),
        ]),
      );
}

class _DateChip extends StatelessWidget {
  const _DateChip({
    required this.label,
    required this.value,
    required this.onTap,
    this.onClear,
  });
  final String label;
  final String value;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
              horizontal: Spacing.sm, vertical: Spacing.sm),
          decoration: BoxDecoration(
            color: c.subtle,
            borderRadius: BorderRadius.circular(Spacing.radiusMd),
            border: Border.all(color: c.border),
          ),
          child: Row(children: [
            const Icon(Icons.calendar_today_rounded,
                size: 12, color: AppColors.primary),
            const SizedBox(width: 4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: context.tsMeta),
                  Text(value,
                      style: context.tsCaption.copyWith(
                        color: c.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                      overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
            if (onClear != null)
              GestureDetector(
                onTap: onClear,
                child: Icon(Icons.close_rounded,
                    size: 14, color: c.textMuted),
              ),
          ]),
        ),
      );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    required this.label,
    this.hint,
    this.keyboardType,
    this.maxLines = 1,
    this.textCapitalization = TextCapitalization.none,
  });
  final TextEditingController controller;
  final String label;
  final String? hint;
  final TextInputType? keyboardType;
  final int maxLines;
  final TextCapitalization textCapitalization;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      textCapitalization: textCapitalization,
      style: context.tsBody,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        labelStyle: context.tsMeta,
        hintStyle: context.tsMeta,
        filled: true,
        fillColor: context.appColors.subtle,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Spacing.radiusMd),
          borderSide: BorderSide(color: context.appColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Spacing.radiusMd),
          borderSide: BorderSide(color: context.appColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Spacing.radiusMd),
          borderSide:
              const BorderSide(color: AppColors.primary, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
            horizontal: Spacing.md, vertical: Spacing.sm),
      ),
    );
  }
}

class _TypeBtn extends StatelessWidget {
  const _TypeBtn(
      {required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding:
              const EdgeInsets.symmetric(vertical: Spacing.sm),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : context.appColors.subtle,
            borderRadius: BorderRadius.circular(Spacing.radiusMd),
            border: Border.all(
                color: selected ? AppColors.primary : context.appColors.border),
          ),
          child: Center(
            child: Text(label,
                style: context.tsEyebrow.copyWith(
                  color: selected ? Colors.white : context.appColors.textSecondary,
                  fontSize: 11,
                )),
          ),
        ),
      ),
    );
  }
}

// ── Edit promo sheet ──────────────────────────────────────────────────────────

class _EditPromoSheet extends StatefulWidget {
  const _EditPromoSheet({required this.promo, required this.onSave});
  final Promotion promo;
  final Future<void> Function(String promotionId, Map<String, dynamic>) onSave;

  @override
  State<_EditPromoSheet> createState() => _EditPromoSheetState();
}

class _EditPromoSheetState extends State<_EditPromoSheet> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _valueCtrl;
  late final TextEditingController _minCtrl;
  late final TextEditingController _maxCtrl;
  late final TextEditingController _limitCtrl;
  late PromotionDiscountType _type;
  late bool _isActive;
  DateTime? _startsAt;
  DateTime? _endsAt;
  String? _error;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final p = widget.promo;
    _nameCtrl  = TextEditingController(text: p.name);
    _descCtrl  = TextEditingController(text: p.description ?? '');
    _valueCtrl = TextEditingController(
        text: p.discountValue.toStringAsFixed(0));
    _minCtrl   = TextEditingController(
        text: p.minimumSubtotalAmount == 0
            ? ''
            : p.minimumSubtotalAmount.toStringAsFixed(0));
    _maxCtrl   = TextEditingController(
        text: p.maximumDiscountAmount != null
            ? p.maximumDiscountAmount!.toStringAsFixed(0)
            : '');
    _limitCtrl = TextEditingController(
        text: p.perCustomerLimit != null
            ? p.perCustomerLimit.toString()
            : '');
    _type     = p.discountType;
    _isActive = p.isActive;
    _startsAt = p.startsAt;
    _endsAt   = p.endsAt;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _valueCtrl.dispose();
    _minCtrl.dispose();
    _maxCtrl.dispose();
    _limitCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate(bool isStart) async {
    final initial = (isStart ? _startsAt : _endsAt) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _startsAt = picked;
      } else {
        _endsAt = picked;
      }
    });
  }

  String _fmtDate(DateTime? d) =>
      d == null ? 'Not set' : '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _submit() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Name is required');
      return;
    }
    final val = double.tryParse(_valueCtrl.text.trim());
    if (val == null || val < 0) {
      setState(() => _error = 'Enter a valid discount value');
      return;
    }
    if (_endsAt != null && _startsAt != null && _endsAt!.isBefore(_startsAt!)) {
      setState(() => _error = 'End date must be after start date');
      return;
    }
    setState(() { _error = null; _submitting = true; });

    try {
      await widget.onSave(widget.promo.promotionId, {
        'name': name,
        'description': _descCtrl.text.trim().isEmpty
            ? null
            : _descCtrl.text.trim(),
        'discountType': _typeString(_type),
        'discountValue': val,
        'minimumSubtotalAmount':
            double.tryParse(_minCtrl.text.trim()),
        'maximumDiscountAmount':
            double.tryParse(_maxCtrl.text.trim()),
        'perCustomerLimit':
            _limitCtrl.text.trim().isEmpty
                ? null
                : int.tryParse(_limitCtrl.text.trim()),
        'isActive': _isActive,
        if (_startsAt != null) 'startsAt': _startsAt!.toIso8601String(),
        if (_endsAt != null)   'endsAt':   _endsAt!.toIso8601String(),
      });
      if (mounted) Navigator.pop(context);
    } catch (e) {
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _submitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.92,
      minChildSize: 0.5,
      maxChildSize: 0.97,
      expand: false,
      builder: (ctx, scroll) => Column(children: [
        _SheetHeader(
          title: 'Edit Promotion',
          onClose: () => Navigator.pop(context),
        ),
        Expanded(
          child: ListView(
            controller: scroll,
            padding: const EdgeInsets.fromLTRB(
                Spacing.base, 0, Spacing.base, Spacing.xl),
            children: [
              if (_error != null) ...[
                _ErrorBanner(message: _error!),
                const SizedBox(height: Spacing.sm),
              ],

              // Promo code (read-only)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                    horizontal: Spacing.md, vertical: Spacing.sm),
                decoration: BoxDecoration(
                  color: context.appColors.subtle,
                  borderRadius: BorderRadius.circular(Spacing.radiusMd),
                  border: Border.all(color: context.appColors.border),
                ),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Promo code', style: context.tsMeta),
                      Text(widget.promo.code,
                          style: context.tsCardTitle
                              .copyWith(color: AppColors.primary)),
                    ]),
              ),
              const SizedBox(height: Spacing.base),

              // ── Basic info ──
              const _SLabel('Basic info'),
              _Field(
                controller: _nameCtrl,
                label: 'Promotion name',
                textCapitalization: TextCapitalization.words,
              ),
              const SizedBox(height: Spacing.sm),
              _Field(
                controller: _descCtrl,
                label: 'Description (optional)',
                hint: 'e.g. Get 20% off on orders above 5,000 Ks',
                maxLines: 2,
                textCapitalization: TextCapitalization.sentences,
              ),
              const SizedBox(height: Spacing.base),

              // ── Discount ──
              const _SLabel('Discount'),
              Row(children: [
                _TypeBtn(
                  label: '% OFF',
                  selected: _type == PromotionDiscountType.percentage,
                  onTap: () => setState(
                      () => _type = PromotionDiscountType.percentage),
                ),
                const SizedBox(width: Spacing.xs),
                _TypeBtn(
                  label: 'Fixed',
                  selected: _type == PromotionDiscountType.fixed,
                  onTap: () =>
                      setState(() => _type = PromotionDiscountType.fixed),
                ),
                const SizedBox(width: Spacing.xs),
                _TypeBtn(
                  label: 'Free Del.',
                  selected: _type == PromotionDiscountType.freeDelivery,
                  onTap: () => setState(
                      () => _type = PromotionDiscountType.freeDelivery),
                ),
              ]),
              const SizedBox(height: Spacing.sm),
              _Field(
                controller: _valueCtrl,
                label: _type == PromotionDiscountType.freeDelivery
                    ? 'Value (0 for free delivery)'
                    : _type == PromotionDiscountType.percentage
                        ? 'Percentage (e.g. 20)'
                        : 'Fixed amount (Ks)',
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: Spacing.base),

              // ── Limits ──
              const _SLabel('Limits (optional)'),
              Row(children: [
                Expanded(
                  child: _Field(
                    controller: _minCtrl,
                    label: 'Min. order (Ks)',
                    hint: '0',
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: Spacing.sm),
                Expanded(
                  child: _Field(
                    controller: _maxCtrl,
                    label: 'Max. discount (Ks)',
                    hint: 'No limit',
                    keyboardType: TextInputType.number,
                  ),
                ),
              ]),
              const SizedBox(height: Spacing.sm),
              _Field(
                controller: _limitCtrl,
                label: 'Per-customer use limit (optional)',
                hint: 'e.g. 1',
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: Spacing.base),

              // ── Validity ──
              const _SLabel('Validity'),
              Row(children: [
                Expanded(
                  child: _DateChip(
                    label: 'Starts',
                    value: _fmtDate(_startsAt),
                    onTap: () => _pickDate(true),
                    onClear: _startsAt != null
                        ? () => setState(() => _startsAt = null)
                        : null,
                  ),
                ),
                const SizedBox(width: Spacing.sm),
                Expanded(
                  child: _DateChip(
                    label: 'Ends',
                    value: _fmtDate(_endsAt),
                    onTap: () => _pickDate(false),
                    onClear: _endsAt != null
                        ? () => setState(() => _endsAt = null)
                        : null,
                  ),
                ),
              ]),
              const SizedBox(height: Spacing.base),

              // ── Active toggle ──
              Row(children: [
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Active',
                            style: context.tsCardTitle),
                        Text('Show to customers',
                            style: context.tsMeta
                                .copyWith(color: context.appColors.textMuted)),
                      ]),
                ),
                Switch.adaptive(
                  value: _isActive,
                  activeTrackColor: AppColors.primary,
                  onChanged: (v) => setState(() => _isActive = v),
                ),
              ]),
              const SizedBox(height: Spacing.base),

              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(Spacing.radiusMd)),
                  ),
                  onPressed: _submitting ? null : _submit,
                  child: _submitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2),
                        )
                      : const Text('Save changes',
                          style: AppTextStyles.buttonLabel),
                ),
              ),
            ],
          ),
        ),
      ]),
    );
  }
}
