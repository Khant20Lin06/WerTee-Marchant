import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_colors_ext.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../app/theme/spacing.dart';
import '../../../../shared/widgets/app_error_banner.dart';
import '../../../../shared/widgets/app_form_field.dart';
import '../../../item_options/domain/entities/item_option_group.dart';
import '../../domain/entities/variant_combination.dart';
import '../providers/variant_combinations_provider.dart';

class VariantCombinationsScreen extends ConsumerWidget {
  const VariantCombinationsScreen({
    super.key,
    required this.branchId,
    required this.itemId,
    required this.itemName,
    required this.variantGroups,
  });

  final String branchId;
  final String itemId;
  final String itemName;
  // Only VARIANT_SELECTOR groups — passed in from ItemOptionsScreen
  final List<ItemOptionGroup> variantGroups;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = (branchId: branchId, itemId: itemId);
    final state = ref.watch(variantCombinationsControllerProvider(key));
    final notifier =
        ref.read(variantCombinationsControllerProvider(key).notifier);

    // Build a flat lookup: optionId → option name
    final optionNames = <String, String>{};
    for (final g in variantGroups) {
      for (final o in g.options) {
        optionNames[o.optionId] = o.name;
      }
    }

    // All options from variant groups — for the create/edit sheet
    final allVariantOptions = variantGroups
        .expand((g) => g.options.map((o) => (group: g, option: o)))
        .toList();

    final c = context.appColors;

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        backgroundColor: c.card,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: c.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(itemName, style: AppTextStyles.cardTitle),
            const Text('Variant Combinations', style: AppTextStyles.meta),
          ],
        ),
        actions: [
          if (state.isSaving)
            const Padding(
              padding: EdgeInsets.only(right: Spacing.md),
              child: Center(
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                      color: AppColors.primary, strokeWidth: 2),
                ),
              ),
            ),
        ],
      ),
      body: state.isLoading && state.combinations.isEmpty
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary))
          : RefreshIndicator(
              color: AppColors.primary,
              onRefresh: notifier.load,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  if (state.errorMessage != null)
                    SliverToBoxAdapter(
                      child: AppErrorBanner(message: state.errorMessage!),
                    ),
                  // Info banner when no variant groups exist
                  if (variantGroups.isEmpty)
                    const SliverToBoxAdapter(
                      child: _InfoBanner(
                        message:
                            'This item has no Variant option groups yet. '
                            'Go back and add a "Variant" group first.',
                      ),
                    ),
                  if (state.combinations.isEmpty && !state.isLoading)
                    SliverFillRemaining(
                      child: _EmptyState(
                        canAdd: variantGroups.isNotEmpty,
                        onAdd: variantGroups.isEmpty
                            ? null
                            : () => _showSheet(context, notifier,
                                allVariantOptions, optionNames, null),
                      ),
                    )
                  else ...[
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(
                          Spacing.screenH,
                          Spacing.base,
                          Spacing.screenH,
                          Spacing.xs),
                      sliver: SliverToBoxAdapter(
                        child: Text(
                          '${state.combinations.length} combination'
                          '${state.combinations.length == 1 ? '' : 's'}',
                          style: AppTextStyles.meta
                              .copyWith(color: c.textMuted),
                        ),
                      ),
                    ),
                    SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (_, i) => _CombinationCard(
                          combination: state.combinations[i],
                          optionNames: optionNames,
                          notifier: notifier,
                          onEdit: () => _showSheet(
                            context,
                            notifier,
                            allVariantOptions,
                            optionNames,
                            state.combinations[i],
                          ),
                        ),
                        childCount: state.combinations.length,
                      ),
                    ),
                    const SliverToBoxAdapter(
                        child: SizedBox(height: 96)),
                  ],
                ],
              ),
            ),
      floatingActionButton: variantGroups.isNotEmpty
          ? FloatingActionButton.extended(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add Combination'),
              onPressed: () => _showSheet(
                  context, notifier, allVariantOptions, optionNames, null),
            )
          : null,
    );
  }

  void _showSheet(
    BuildContext context,
    VariantCombinationsController notifier,
    List<({ItemOptionGroup group, ItemOption option})> allVariantOptions,
    Map<String, String> optionNames,
    VariantCombination? existing,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CombinationSheet(
        variantGroups: variantGroups,
        allVariantOptions: allVariantOptions,
        existing: existing,
        onSave: (body) async {
          final ok = existing == null
              ? await notifier.create(body)
              : await notifier.update(existing.combinationId, body);
          if (ok && context.mounted) Navigator.of(context).pop();
        },
      ),
    );
  }
}

// ── Combination card ──────────────────────────────────────────────────────────

class _CombinationCard extends StatelessWidget {
  const _CombinationCard({
    required this.combination,
    required this.optionNames,
    required this.notifier,
    required this.onEdit,
  });

  final VariantCombination combination;
  final Map<String, String> optionNames;
  final VariantCombinationsController notifier;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final label = combination.name?.isNotEmpty == true
        ? combination.name!
        : combination.selectedOptionIds
            .map((id) => optionNames[id] ?? id)
            .join(' / ');

    return Container(
      margin: const EdgeInsets.fromLTRB(
          Spacing.screenH, Spacing.sm, Spacing.screenH, 0),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(Spacing.radiusMd),
        border: Border.all(color: c.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Header row
        Padding(
          padding: const EdgeInsets.fromLTRB(
              Spacing.md, Spacing.md, Spacing.sm, Spacing.xs),
          child: Row(children: [
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: AppTextStyles.sectionHead),
                    if (combination.sku != null)
                      Text('SKU: ${combination.sku}',
                          style: AppTextStyles.meta
                              .copyWith(color: c.textMuted)),
                  ]),
            ),
            Switch(
              value: combination.isActive,
              activeThumbColor: AppColors.primary,
              onChanged: (v) =>
                  notifier.toggle(combination.combinationId, v),
            ),
            IconButton(
              icon: Icon(Icons.edit_outlined, size: 18, color: c.textMuted),
              onPressed: onEdit,
              padding: EdgeInsets.zero,
              constraints:
                  const BoxConstraints(minWidth: 32, minHeight: 32),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded,
                  size: 18, color: AppColors.danger),
              onPressed: () => _confirmDelete(context),
              padding: EdgeInsets.zero,
              constraints:
                  const BoxConstraints(minWidth: 32, minHeight: 32),
            ),
          ]),
        ),
        // Option chips
        Padding(
          padding: const EdgeInsets.fromLTRB(
              Spacing.md, 0, Spacing.md, Spacing.sm),
          child: Wrap(
            spacing: Spacing.xs.toDouble(),
            runSpacing: Spacing.xs.toDouble(),
            children: combination.selectedOptionIds.map((id) {
              final name = optionNames[id] ?? id;
              return Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: Spacing.sm, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primarySurface,
                  borderRadius:
                      BorderRadius.circular(Spacing.radiusPill),
                ),
                child: Text(name,
                    style: AppTextStyles.eyebrow.copyWith(
                        color: AppColors.primary, fontSize: 10)),
              );
            }).toList(),
          ),
        ),
        // Stock row (if tracked)
        if (combination.isStockTracked) ...[
          Divider(height: 1, color: c.border),
          Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: Spacing.md, vertical: Spacing.sm),
            child: Row(children: [
              Icon(Icons.inventory_2_outlined,
                  size: 14, color: c.textMuted),
              const SizedBox(width: Spacing.xs),
              Text(
                'Stock: ${combination.stockQuantity ?? 0}',
                style:
                    AppTextStyles.meta.copyWith(color: c.textMuted),
              ),
              if (combination.lowStockThreshold != null) ...[
                const SizedBox(width: Spacing.sm),
                Text(
                  '· Low at ${combination.lowStockThreshold}',
                  style: AppTextStyles.meta
                      .copyWith(color: c.textMuted),
                ),
              ],
            ]),
          ),
        ],
        // Inactive badge
        if (!combination.isActive)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: Spacing.xs),
            decoration: BoxDecoration(
              color: c.dangerBg,
              borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(Spacing.radiusMd)),
            ),
            child: Text(
              'Inactive — customers cannot order this combination',
              textAlign: TextAlign.center,
              style:
                  AppTextStyles.eyebrow.copyWith(color: AppColors.danger),
            ),
          ),
      ]),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete combination?'),
        content: const Text(
            'Customers will no longer be able to order this '
            'combination. This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await notifier.delete(combination.combinationId);
  }
}

// ── Combination sheet ─────────────────────────────────────────────────────────

class _CombinationSheet extends StatefulWidget {
  const _CombinationSheet({
    required this.variantGroups,
    required this.allVariantOptions,
    required this.existing,
    required this.onSave,
  });

  final List<ItemOptionGroup> variantGroups;
  final List<({ItemOptionGroup group, ItemOption option})> allVariantOptions;
  final VariantCombination? existing;
  final Future<void> Function(Map<String, dynamic>) onSave;

  @override
  State<_CombinationSheet> createState() => _CombinationSheetState();
}

class _CombinationSheetState extends State<_CombinationSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _sku;
  late final TextEditingController _stock;
  late final TextEditingController _lowStock;
  late Map<String, String?> _selectedPerGroup; // groupId → optionId
  late bool _isActive;
  late bool _isStockTracked;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _name = TextEditingController(text: e?.name ?? '');
    _sku = TextEditingController(text: e?.sku ?? '');
    _stock = TextEditingController(
        text: e?.stockQuantity?.toString() ?? '');
    _lowStock = TextEditingController(
        text: e?.lowStockThreshold?.toString() ?? '');
    _isActive = e?.isActive ?? true;
    _isStockTracked = e?.isStockTracked ?? false;

    // Pre-select: for each variant group, pick the matching existing option (or null)
    _selectedPerGroup = {};
    for (final g in widget.variantGroups) {
      final match = e?.selectedOptionIds.where(
        (id) => g.options.any((o) => o.optionId == id),
      ).firstOrNull;
      _selectedPerGroup[g.groupId] = match;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _sku.dispose();
    _stock.dispose();
    _lowStock.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final ids = _selectedPerGroup.values.whereType<String>().toList();
    if (ids.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Select at least one variant option.'),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }
    setState(() => _saving = true);
    final body = <String, dynamic>{
      'selectedOptionIds': ids,
      'isActive': _isActive,
      'isStockTracked': _isStockTracked,
      if (_name.text.trim().isNotEmpty) 'name': _name.text.trim(),
      if (_sku.text.trim().isNotEmpty) 'sku': _sku.text.trim(),
      if (_isStockTracked && _stock.text.isNotEmpty)
        'stockQuantity': int.tryParse(_stock.text) ?? 0,
      if (_isStockTracked && _lowStock.text.isNotEmpty)
        'lowStockThreshold': int.tryParse(_lowStock.text),
    };
    await widget.onSave(body);
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    final c = context.appColors;

    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: const BorderRadius.vertical(
              top: Radius.circular(Spacing.radiusLg)),
        ),
        child: Form(
          key: _formKey,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            // Handle + header
            Container(
              margin: const EdgeInsets.only(top: Spacing.sm),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: c.border,
                borderRadius: BorderRadius.circular(Spacing.radiusPill),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  Spacing.lg, Spacing.md, Spacing.sm, 0),
              child: Row(children: [
                Text(
                    isEdit ? 'Edit Combination' : 'New Combination',
                    style: AppTextStyles.title),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ]),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                    Spacing.lg, Spacing.md, Spacing.lg, Spacing.lg),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  // Per-group option selector
                  ...widget.variantGroups.map((g) => Padding(
                        padding:
                            const EdgeInsets.only(bottom: Spacing.md),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          AppFieldLabel(g.name),
                          const SizedBox(height: Spacing.xs),
                          Wrap(
                            spacing: Spacing.xs.toDouble(),
                            runSpacing: Spacing.xs.toDouble(),
                            children: g.options
                                .where((o) => o.isActive)
                                .map((o) {
                              final selected =
                                  _selectedPerGroup[g.groupId] ==
                                      o.optionId;
                              return GestureDetector(
                                onTap: () => setState(() =>
                                    _selectedPerGroup[g.groupId] =
                                        o.optionId),
                                child: Container(
                                  padding:
                                      const EdgeInsets.symmetric(
                                          horizontal: Spacing.md,
                                          vertical: Spacing.sm),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? AppColors.primary
                                        : c.subtle,
                                    borderRadius: BorderRadius.circular(
                                        Spacing.radiusMd),
                                    border: Border.all(
                                      color: selected
                                          ? AppColors.primary
                                          : c.border,
                                    ),
                                  ),
                                  child: Text(
                                    o.name,
                                    style: AppTextStyles.body.copyWith(
                                      color: selected
                                          ? Colors.white
                                          : c.textSecondary,
                                      fontWeight: selected
                                          ? FontWeight.w600
                                          : FontWeight.normal,
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ]),
                      )),

                  // Optional label
                  const AppFieldLabel('Label (optional)'),
                  const SizedBox(height: Spacing.xs),
                  AppFormField(
                    hint: 'e.g. Large / Spicy',
                    controller: _name,
                  ),
                  const SizedBox(height: Spacing.md),

                  // SKU
                  const AppFieldLabel('SKU (optional)'),
                  const SizedBox(height: Spacing.xs),
                  AppFormField(
                    hint: 'e.g. MOHINGA-L',
                    controller: _sku,
                  ),
                  const SizedBox(height: Spacing.md),

                  // Active toggle
                  Row(children: [
                    const Expanded(
                        child: Text('Active',
                            style: AppTextStyles.body)),
                    Switch(
                      value: _isActive,
                      activeThumbColor: AppColors.primary,
                      onChanged: (v) =>
                          setState(() => _isActive = v),
                    ),
                  ]),

                  // Stock tracking toggle
                  Row(children: [
                    const Expanded(
                        child: Text('Track stock',
                            style: AppTextStyles.body)),
                    Switch(
                      value: _isStockTracked,
                      activeThumbColor: AppColors.primary,
                      onChanged: (v) =>
                          setState(() => _isStockTracked = v),
                    ),
                  ]),

                  if (_isStockTracked) ...[
                    const SizedBox(height: Spacing.md),
                    Row(children: [
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          const AppFieldLabel('Stock qty'),
                          const SizedBox(height: Spacing.xs),
                          AppFormField(
                            hint: '0',
                            controller: _stock,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly
                            ],
                          ),
                        ]),
                      ),
                      const SizedBox(width: Spacing.md),
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          const AppFieldLabel('Low-stock alert'),
                          const SizedBox(height: Spacing.xs),
                          AppFormField(
                            hint: '5',
                            controller: _lowStock,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly
                            ],
                          ),
                        ]),
                      ),
                    ]),
                  ],

                  const SizedBox(height: Spacing.lg),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            vertical: Spacing.md),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                                Spacing.radiusMd)),
                      ),
                      onPressed: _saving ? null : _save,
                      child: _saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                  color: Colors.white, strokeWidth: 2))
                          : Text(isEdit
                              ? 'Save Changes'
                              : 'Create Combination'),
                    ),
                  ),
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

// ── Info banner ───────────────────────────────────────────────────────────────

class _InfoBanner extends StatelessWidget {
  const _InfoBanner({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(Spacing.base),
      padding: const EdgeInsets.all(Spacing.md),
      decoration: BoxDecoration(
        color: AppColors.primarySurface,
        borderRadius: BorderRadius.circular(Spacing.radiusMd),
        border: Border.all(color: AppColors.primaryBorder),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Icon(Icons.info_outline_rounded,
            size: 18, color: AppColors.primary),
        const SizedBox(width: Spacing.sm),
        Expanded(
          child: Text(message,
              style: AppTextStyles.body
                  .copyWith(color: AppColors.primary)),
        ),
      ]),
    );
  }
}

// ── Empty state ───────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.canAdd, required this.onAdd});
  final bool canAdd;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Spacing.xl),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.grid_view_rounded,
              size: 56,
              color: context.appColors.textMuted.withAlpha(120)),
          const SizedBox(height: Spacing.base),
          const Text('No combinations yet',
              style: AppTextStyles.sectionHead),
          const SizedBox(height: Spacing.xs),
          Text(
            canAdd
                ? 'Define which variant combinations\ncustomers can order (e.g. Size L).'
                : 'Add a "Variant" option group first,\nthen come back to define combinations.',
            textAlign: TextAlign.center,
            style: AppTextStyles.body
                .copyWith(color: context.appColors.textMuted),
          ),
          if (canAdd && onAdd != null) ...[
            const SizedBox(height: Spacing.lg),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              onPressed: onAdd,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add First Combination'),
            ),
          ],
        ]),
      ),
    );
  }
}
