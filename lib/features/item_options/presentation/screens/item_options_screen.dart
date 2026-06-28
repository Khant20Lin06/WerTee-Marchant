import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_colors_ext.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../app/theme/spacing.dart';
import '../../../../shared/widgets/app_error_banner.dart';
import '../../../../shared/widgets/app_form_field.dart';
import '../../domain/entities/item_option_group.dart';
import '../providers/item_options_provider.dart';

class ItemOptionsScreen extends ConsumerWidget {
  const ItemOptionsScreen({
    super.key,
    required this.branchId,
    required this.itemId,
    required this.itemName,
  });

  final String branchId;
  final String itemId;
  final String itemName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = (branchId: branchId, itemId: itemId);
    final state = ref.watch(itemOptionsControllerProvider(key));
    final notifier =
        ref.read(itemOptionsControllerProvider(key).notifier);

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
            const Text('Variants & Add-ons',
                style: AppTextStyles.meta),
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
          // Show Combinations button only when variant groups exist
          if (state.groups
              .any((g) => g.kind == OptionGroupKind.variantSelector))
            TextButton.icon(
              onPressed: () {
                final variantGroups = state.groups
                    .where(
                        (g) => g.kind == OptionGroupKind.variantSelector)
                    .toList();
                context.push(
                  '${RouteNames.variantCombinations}'
                  '?branchId=$branchId'
                  '&itemId=$itemId'
                  '&itemName=${Uri.encodeComponent(itemName)}',
                  extra: variantGroups,
                );
              },
              icon: const Icon(Icons.grid_view_rounded,
                  size: 16, color: AppColors.primary),
              label: const Text('Combinations',
                  style: TextStyle(
                      color: AppColors.primary, fontSize: 12)),
            ),
        ],
      ),
      body: state.isLoading && state.groups.isEmpty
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
                  if (state.groups.isEmpty && !state.isLoading)
                    SliverFillRemaining(
                      child: _EmptyState(
                        onAdd: () =>
                            _showGroupSheet(context, notifier, null),
                      ),
                    )
                  else
                    SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (_, i) => _GroupCard(
                          group: state.groups[i],
                          branchId: branchId,
                          itemId: itemId,
                          notifier: notifier,
                        ),
                        childCount: state.groups.length,
                      ),
                    ),
                ],
              ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Group'),
        onPressed: () => _showGroupSheet(context, notifier, null),
      ),
    );
  }

  void _showGroupSheet(
    BuildContext context,
    ItemOptionsController notifier,
    ItemOptionGroup? existing,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _GroupSheet(
        existing: existing,
        onSave: (body) async {
          final ok = existing == null
              ? await notifier.createGroup(body)
              : await notifier.updateGroup(existing.groupId, body);
          if (ok && context.mounted) Navigator.of(context).pop();
        },
      ),
    );
  }
}

// ── Group card ────────────────────────────────────────────────────────────────

class _GroupCard extends StatelessWidget {
  const _GroupCard({
    required this.group,
    required this.branchId,
    required this.itemId,
    required this.notifier,
  });

  final ItemOptionGroup group;
  final String branchId;
  final String itemId;
  final ItemOptionsController notifier;

  @override
  Widget build(BuildContext context) {
    final kindLabel = group.kind == OptionGroupKind.variantSelector
        ? 'Variant'
        : 'Add-on';
    final kindColor = group.kind == OptionGroupKind.variantSelector
        ? AppColors.primary
        : AppColors.pickup;
    final selLabel = group.minSelect == group.maxSelect
        ? 'Pick ${group.minSelect}'
        : 'Pick ${group.minSelect}–${group.maxSelect}';

    return Container(
      margin: const EdgeInsets.fromLTRB(
          Spacing.screenH, Spacing.sm, Spacing.screenH, 0),
      decoration: BoxDecoration(
        color: context.appColors.card,
        borderRadius: BorderRadius.circular(Spacing.radiusMd),
        border: Border.all(color: context.appColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Group header
          Padding(
            padding: const EdgeInsets.fromLTRB(
                Spacing.md, Spacing.md, Spacing.sm, Spacing.xs),
            child: Row(children: [
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: Spacing.sm, vertical: 2),
                decoration: BoxDecoration(
                  color: kindColor.withAlpha(25),
                  borderRadius:
                      BorderRadius.circular(Spacing.radiusPill),
                ),
                child: Text(kindLabel,
                    style: AppTextStyles.eyebrow
                        .copyWith(color: kindColor, fontSize: 9)),
              ),
              const SizedBox(width: Spacing.sm),
              Expanded(
                child: Text(group.name, style: AppTextStyles.sectionHead),
              ),
              // Toggle active
              Switch(
                value: group.isActive,
                activeThumbColor: AppColors.primary,
                onChanged: (v) =>
                    notifier.toggleGroup(group.groupId, v),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline_rounded,
                    size: 18, color: AppColors.danger),
                onPressed: () =>
                    _confirmDeleteGroup(context),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(
                    minWidth: 32, minHeight: 32),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
                Spacing.md, 0, Spacing.md, Spacing.xs),
            child: Row(children: [
              Text(selLabel, style: AppTextStyles.meta),
              if (group.isRequired) ...[
                const SizedBox(width: Spacing.xs),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: context.appColors.dangerBg,
                    borderRadius:
                        BorderRadius.circular(Spacing.radiusPill),
                  ),
                  child: Text('Required',
                      style: AppTextStyles.eyebrow.copyWith(
                          color: AppColors.danger, fontSize: 9)),
                ),
              ],
              const Spacer(),
              TextButton.icon(
                onPressed: () => _showGroupSheet(context),
                icon: const Icon(Icons.edit_outlined,
                    size: 14, color: AppColors.primary),
                label: const Text('Edit',
                    style: TextStyle(
                        color: AppColors.primary, fontSize: 12)),
                style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: Spacing.xs)),
              ),
            ]),
          ),
          Divider(height: 1, color: context.appColors.border),
          // Options list
          ...group.options.map((opt) => _OptionRow(
                option: opt,
                groupId: group.groupId,
                notifier: notifier,
              )),
          // Add option button
          InkWell(
            onTap: () => _showOptionSheet(context, null),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: Spacing.md, vertical: Spacing.sm),
              child: Row(children: [
                const Icon(Icons.add_circle_outline_rounded,
                    size: 16, color: AppColors.primary),
                const SizedBox(width: Spacing.xs),
                Text('Add option',
                    style: AppTextStyles.body
                        .copyWith(color: AppColors.primary)),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDeleteGroup(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete group?'),
        content: Text(
            'Delete "${group.name}" and all its options? This cannot be undone.'),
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
    await notifier.deleteGroup(group.groupId);
  }

  void _showGroupSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _GroupSheet(
        existing: group,
        onSave: (body) async {
          final ok = await notifier.updateGroup(group.groupId, body);
          if (ok && context.mounted) Navigator.of(context).pop();
        },
      ),
    );
  }

  void _showOptionSheet(BuildContext context, ItemOption? existing) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _OptionSheet(
        existing: existing,
        onSave: (body) async {
          final ok = existing == null
              ? await notifier.createOption(group.groupId, body)
              : await notifier.updateOption(
                  group.groupId, existing.optionId, body);
          if (ok && context.mounted) Navigator.of(context).pop();
        },
      ),
    );
  }
}

// ── Option row ────────────────────────────────────────────────────────────────

class _OptionRow extends StatelessWidget {
  const _OptionRow({
    required this.option,
    required this.groupId,
    required this.notifier,
  });

  final ItemOption option;
  final String groupId;
  final ItemOptionsController notifier;

  @override
  Widget build(BuildContext context) {
    final delta = option.priceDelta == 0
        ? 'Free'
        : '+${option.priceDelta.toStringAsFixed(0)} Ks';

    final c = context.appColors;
    return Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.border, width: 0.5)),
      ),
      child: ListTile(
        dense: true,
        contentPadding: const EdgeInsets.symmetric(
            horizontal: Spacing.md, vertical: 0),
        title: Text(
          option.name,
          style: AppTextStyles.body.copyWith(
            color: option.isActive ? c.textPrimary : c.textMuted,
          ),
        ),
        subtitle: Row(children: [
          Text(delta,
              style: AppTextStyles.meta
                  .copyWith(color: AppColors.primary)),
          if (option.isStockTracked) ...[
            const SizedBox(width: Spacing.sm),
            Icon(
              option.isLowStock
                  ? Icons.warning_amber_rounded
                  : Icons.inventory_2_outlined,
              size: 12,
              color: option.isLowStock
                  ? AppColors.warning
                  : c.textMuted,
            ),
            const SizedBox(width: 2),
            Text(
              '${option.stockQuantity ?? 0} in stock',
              style: AppTextStyles.meta.copyWith(
                color: option.isLowStock ? AppColors.warning : c.textMuted,
              ),
            ),
          ],
        ]),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          Switch(
            value: option.isActive,
            activeThumbColor: AppColors.primary,
            onChanged: (v) =>
                notifier.toggleOption(groupId, option.optionId, v),
          ),
          IconButton(
            icon: Icon(Icons.edit_outlined,
                size: 16, color: c.textMuted),
            onPressed: () => _showOptionSheet(context),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded,
                size: 16, color: AppColors.danger),
            onPressed: () => _confirmDeleteOption(context),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          ),
        ]),
      ),
    );
  }

  Future<void> _confirmDeleteOption(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete option?'),
        content: Text('Delete "${option.name}"? This cannot be undone.'),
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
    await notifier.deleteOption(groupId, option.optionId);
  }

  void _showOptionSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _OptionSheet(
        existing: option,
        onSave: (body) async {
          final ok = await notifier.updateOption(
              groupId, option.optionId, body);
          if (ok && context.mounted) Navigator.of(context).pop();
        },
      ),
    );
  }
}

// ── Group sheet ───────────────────────────────────────────────────────────────

class _GroupSheet extends StatefulWidget {
  const _GroupSheet({required this.existing, required this.onSave});
  final ItemOptionGroup? existing;
  final Future<void> Function(Map<String, dynamic>) onSave;

  @override
  State<_GroupSheet> createState() => _GroupSheetState();
}

class _GroupSheetState extends State<_GroupSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late OptionGroupKind _kind;
  late int _minSelect;
  late int _maxSelect;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final g = widget.existing;
    _name = TextEditingController(text: g?.name ?? '');
    _kind = g?.kind ?? OptionGroupKind.addOn;
    _minSelect = g?.minSelect ?? 0;
    _maxSelect = g?.maxSelect ?? 1;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    await widget.onSave({
      'name': _name.text.trim(),
      'kind': _kind == OptionGroupKind.variantSelector
          ? 'VARIANT_SELECTOR'
          : 'ADD_ON',
      'minSelect': _minSelect,
      'maxSelect': _maxSelect,
    });
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    return Padding(
      padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: BoxDecoration(
          color: context.appColors.card,
          borderRadius: const BorderRadius.vertical(
              top: Radius.circular(Spacing.radiusLg)),
        ),
        padding: const EdgeInsets.all(Spacing.lg),
        child: Form(
          key: _formKey,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              Text(isEdit ? 'Edit Group' : 'New Option Group',
                  style: AppTextStyles.title),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ]),
            const SizedBox(height: Spacing.md),
            AppFormField(
              hint: 'e.g. Choose Size, Add-ons',
              controller: _name,
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: Spacing.md),
            const AppFieldLabel('Type'),
            Row(children: [
              _KindChip(
                label: 'Add-on',
                selected: _kind == OptionGroupKind.addOn,
                onTap: () =>
                    setState(() => _kind = OptionGroupKind.addOn),
              ),
              const SizedBox(width: Spacing.sm),
              _KindChip(
                label: 'Variant',
                selected: _kind == OptionGroupKind.variantSelector,
                onTap: () => setState(
                    () => _kind = OptionGroupKind.variantSelector),
              ),
            ]),
            const SizedBox(height: Spacing.md),
            const AppFieldLabel('Selection Range'),
            Row(children: [
              Expanded(
                child: _CountStepper(
                  heading: 'Min',
                  value: _minSelect,
                  min: 0,
                  onChanged: (v) {
                    setState(() {
                      _minSelect = v;
                      if (_maxSelect < v) _maxSelect = v;
                    });
                  },
                ),
              ),
              const SizedBox(width: Spacing.md),
              Expanded(
                child: _CountStepper(
                  heading: 'Max',
                  value: _maxSelect,
                  min: _minSelect > 0 ? _minSelect : 1,
                  onChanged: (v) => setState(() => _maxSelect = v),
                ),
              ),
            ]),
            const SizedBox(height: Spacing.lg),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(vertical: Spacing.md),
                  shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(Spacing.radiusMd)),
                ),
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : Text(isEdit ? 'Save Changes' : 'Create Group'),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

// ── Option sheet ──────────────────────────────────────────────────────────────

class _OptionSheet extends StatefulWidget {
  const _OptionSheet({required this.existing, required this.onSave});
  final ItemOption? existing;
  final Future<void> Function(Map<String, dynamic>) onSave;

  @override
  State<_OptionSheet> createState() => _OptionSheetState();
}

class _OptionSheetState extends State<_OptionSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _price;
  late bool _isActive;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final o = widget.existing;
    _name = TextEditingController(text: o?.name ?? '');
    _price = TextEditingController(
        text: o == null || o.priceDelta == 0
            ? '0'
            : o.priceDelta.toStringAsFixed(0));
    _isActive = o?.isActive ?? true;
  }

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    await widget.onSave({
      'name': _name.text.trim(),
      'priceDelta': double.tryParse(_price.text) ?? 0,
      'isActive': _isActive,
    });
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    return Padding(
      padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: BoxDecoration(
          color: context.appColors.card,
          borderRadius: const BorderRadius.vertical(
              top: Radius.circular(Spacing.radiusLg)),
        ),
        padding: const EdgeInsets.all(Spacing.lg),
        child: Form(
          key: _formKey,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              Text(isEdit ? 'Edit Option' : 'New Option',
                  style: AppTextStyles.title),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ]),
            const SizedBox(height: Spacing.md),
            AppFormField(
              hint: 'e.g. Large, Extra Cheese',
              controller: _name,
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: Spacing.md),
            AppFormField(
              hint: '0 = free',
              controller: _price,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              suffixText: 'Ks',
            ),
            const SizedBox(height: Spacing.md),
            Row(children: [
              const Expanded(
                  child: Text('Active', style: AppTextStyles.body)),
              Switch(
                value: _isActive,
                activeThumbColor: AppColors.primary,
                onChanged: (v) => setState(() => _isActive = v),
              ),
            ]),
            const SizedBox(height: Spacing.lg),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(vertical: Spacing.md),
                  shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(Spacing.radiusMd)),
                ),
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : Text(isEdit ? 'Save Changes' : 'Add Option'),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

// ── Helper widgets ────────────────────────────────────────────────────────────

class _KindChip extends StatelessWidget {
  const _KindChip(
      {required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
            horizontal: Spacing.md, vertical: Spacing.sm),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : context.appColors.subtle,
          borderRadius: BorderRadius.circular(Spacing.radiusMd),
          border: Border.all(
            color: selected ? AppColors.primary : context.appColors.border,
          ),
        ),
        child: Text(
          label,
          style: AppTextStyles.body.copyWith(
            color: selected ? Colors.white : context.appColors.textSecondary,
            fontWeight:
                selected ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}

class _CountStepper extends StatelessWidget {
  const _CountStepper({
    required this.heading,
    required this.value,
    required this.min,
    required this.onChanged,
  });
  final String heading;
  final int value;
  final int min;
  final void Function(int) onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      AppFieldLabel(heading),
      Row(children: [
        _StepBtn(
          icon: Icons.remove_rounded,
          onTap: value > min ? () => onChanged(value - 1) : null,
        ),
        const SizedBox(width: Spacing.sm),
        Text('$value',
            style: AppTextStyles.sectionHead.copyWith(fontSize: 18)),
        const SizedBox(width: Spacing.sm),
        _StepBtn(
          icon: Icons.add_rounded,
          onTap: () => onChanged(value + 1),
        ),
      ]),
    ]);
  }
}

class _StepBtn extends StatelessWidget {
  const _StepBtn({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: onTap == null ? context.appColors.subtle : context.appColors.brandMuted,
          borderRadius: BorderRadius.circular(Spacing.radiusSm),
          border: Border.all(color: context.appColors.border),
        ),
        child: Icon(icon,
            size: 16,
            color: onTap == null ? context.appColors.textMuted : AppColors.primary),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onAdd});
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.tune_rounded,
            size: 56, color: context.appColors.textMuted.withAlpha(120)),
        const SizedBox(height: Spacing.base),
        const Text('No option groups yet',
            style: AppTextStyles.sectionHead),
        Text(
          'Add sizes, variants, or add-ons\ncustomers can choose from.',
          textAlign: TextAlign.center,
          style: AppTextStyles.body.copyWith(color: context.appColors.textMuted),
        ),
        const SizedBox(height: Spacing.lg),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
          ),
          onPressed: onAdd,
          icon: const Icon(Icons.add_rounded),
          label: const Text('Add First Group'),
        ),
      ]),
    );
  }
}
