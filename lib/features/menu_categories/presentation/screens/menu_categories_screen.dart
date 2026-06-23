import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../app/theme/spacing.dart';
import '../../../../core/responsive/responsive_scaffold.dart';
import '../../../../shared/providers/active_branch_provider.dart';
import '../../../../shared/widgets/merchant_sidebar.dart';
import '../../../../shared/widgets/app_error_banner.dart';
import '../../../../shared/widgets/app_form_field.dart';
import '../../domain/entities/menu_category_detail.dart';
import '../providers/menu_categories_provider.dart';

class MenuCategoriesScreen extends ConsumerWidget {
  const MenuCategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final branchAsync = ref.watch(activeBranchIdProvider);
    return branchAsync.when(
      loading: () => const Scaffold(
        body: Center(
            child: CircularProgressIndicator(color: AppColors.primary)),
      ),
      error: (e, _) => Scaffold(
        body: Center(child: Text(e.toString(), style: AppTextStyles.body)),
      ),
      data: (branchId) => branchId.isEmpty
          ? const _NoBranch()
          : _CategoriesBody(branchId: branchId),
    );
  }
}

class _NoBranch extends StatelessWidget {
  const _NoBranch();

  @override
  Widget build(BuildContext context) => const ResponsiveScaffold(
        title: 'Menu Categories',
        sidebar: MerchantSidebar(),
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.category_outlined,
                size: 56, color: AppColors.textMuted),
            SizedBox(height: Spacing.base),
            Text('No branch configured', style: AppTextStyles.sectionHead),
          ]),
        ),
      );
}

// ── Body ──────────────────────────────────────────────────────────────────────

class _CategoriesBody extends ConsumerWidget {
  const _CategoriesBody({required this.branchId});
  final String branchId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state    = ref.watch(menuCategoriesControllerProvider(branchId));
    final notifier = ref.read(menuCategoriesControllerProvider(branchId).notifier);

    return ResponsiveScaffold(
      title: 'Menu Categories',
      sidebar: const MerchantSidebar(),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primary,
        onPressed: () => _showForm(context, branchId, null),
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: notifier.load,
        child: _buildBody(context, state, notifier),
      ),
    );
  }

  Widget _buildBody(BuildContext context, MenuCategoriesState state,
      MenuCategoriesController notifier) {
    if (state.isLoading && state.categories.isEmpty) {
      return const Center(
          child: CircularProgressIndicator(color: AppColors.primary));
    }
    if (state.errorMessage != null && state.categories.isEmpty) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.wifi_off_rounded,
              size: 48, color: AppColors.textMuted),
          const SizedBox(height: Spacing.md),
          Text(state.errorMessage!, style: AppTextStyles.body),
          const SizedBox(height: Spacing.md),
          OutlinedButton(
              onPressed: notifier.load, child: const Text('Retry')),
        ]),
      );
    }
    if (state.categories.isEmpty) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.category_outlined,
              size: 56, color: AppColors.textMuted),
          const SizedBox(height: Spacing.base),
          const Text('No categories', style: AppTextStyles.sectionHead),
          const SizedBox(height: Spacing.xs),
          Text('Tap + to add your first category.',
              style: AppTextStyles.body.copyWith(color: AppColors.textMuted)),
          const SizedBox(height: Spacing.base),
          FilledButton.icon(
            onPressed: () => _showForm(context, branchId, null),
            icon: const Icon(Icons.add, size: 16),
            label: const Text('Add category'),
            style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary),
          ),
        ]),
      );
    }

    return Column(
      children: [
        if (state.errorMessage != null)
          AppErrorBanner(message: state.errorMessage!),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.all(Spacing.screenH),
            itemCount: state.categories.length,
            separatorBuilder: (_, __) =>
                const SizedBox(height: Spacing.sm),
            itemBuilder: (ctx, i) => _CategoryCard(
              category: state.categories[i],
              onEdit: () =>
                  _showForm(ctx, branchId, state.categories[i]),
              onToggle: () =>
                  notifier.toggleActive(state.categories[i]),
              onDelete: () =>
                  _confirmDelete(ctx, state.categories[i], notifier),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    MenuCategoryDetail cat,
    MenuCategoriesController notifier,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete category?'),
        content: Text(
            'Delete "${cat.name}"? Items in this category will become uncategorized.'),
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
    final ok = await notifier.delete(cat);
    if (context.mounted && !ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Failed to delete "${cat.name}"'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  void _showForm(
      BuildContext context, String branchId, MenuCategoryDetail? existing) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CategoryFormSheet(
        branchId: branchId,
        existing: existing,
      ),
    );
  }
}

// ── Category card ─────────────────────────────────────────────────────────────

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.category,
    required this.onEdit,
    required this.onToggle,
    required this.onDelete,
  });
  final MenuCategoryDetail category;
  final VoidCallback onEdit;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: Spacing.md, vertical: Spacing.sm),
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(Spacing.radiusLg),
        border: Border.all(
          color: category.isActive ? AppColors.border : AppColors.border,
        ),
      ),
      child: Row(children: [
        // Sort order badge
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: AppColors.primarySurface,
            borderRadius: BorderRadius.circular(Spacing.radiusSm),
          ),
          child: Center(
            child: Text(
              '${category.sortOrder}',
              style: AppTextStyles.cardTitle
                  .copyWith(color: AppColors.primary, fontSize: 12),
            ),
          ),
        ),
        const SizedBox(width: Spacing.md),
        // Name + description
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(category.name, style: AppTextStyles.cardTitle),
              if (category.description != null &&
                  category.description!.isNotEmpty)
                Text(
                  category.description!,
                  style: AppTextStyles.meta,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
            ],
          ),
        ),
        // Edit button
        GestureDetector(
          onTap: onEdit,
          child: Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: AppColors.surface1,
              borderRadius: BorderRadius.circular(Spacing.radiusSm),
            ),
            child: const Icon(Icons.edit_rounded,
                size: 14, color: AppColors.textSecondary),
          ),
        ),
        const SizedBox(width: Spacing.xs),
        // Delete button
        GestureDetector(
          onTap: onDelete,
          child: Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: AppColors.dangerBg,
              borderRadius: BorderRadius.circular(Spacing.radiusSm),
            ),
            child: const Icon(Icons.delete_outline_rounded,
                size: 14, color: AppColors.danger),
          ),
        ),
        const SizedBox(width: Spacing.sm),
        // Active toggle
        Switch.adaptive(
          value: category.isActive,
          activeTrackColor: AppColors.primary,
          onChanged: (_) => onToggle(),
        ),
      ]),
    );
  }
}

// ── Form sheet ────────────────────────────────────────────────────────────────

class _CategoryFormSheet extends ConsumerStatefulWidget {
  const _CategoryFormSheet({required this.branchId, this.existing});
  final String branchId;
  final MenuCategoryDetail? existing;

  @override
  ConsumerState<_CategoryFormSheet> createState() =>
      _CategoryFormSheetState();
}

class _CategoryFormSheetState
    extends ConsumerState<_CategoryFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _description;
  late final TextEditingController _sortOrder;
  late bool _isActive;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _name        = TextEditingController(text: e?.name ?? '');
    _description = TextEditingController(text: e?.description ?? '');
    _sortOrder   = TextEditingController(
        text: e?.sortOrder.toString() ?? '0');
    _isActive    = e?.isActive ?? true;
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _sortOrder.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final result = await ref
        .read(menuCategoriesControllerProvider(widget.branchId).notifier)
        .save(
          existing:    widget.existing,
          name:        _name.text.trim(),
          description: _description.text.trim().isEmpty
              ? null
              : _description.text.trim(),
          sortOrder:   int.tryParse(_sortOrder.text.trim()) ?? 0,
          isActive:    _isActive,
        );
    if (!mounted) return;
    setState(() => _saving = false);
    if (result != null) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.existing == null
              ? 'Category created'
              : 'Category updated'),
          backgroundColor: AppColors.success,
        ),
      );
    } else {
      final err = ref
          .read(menuCategoriesControllerProvider(widget.branchId))
          .errorMessage;
      if (err != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(err),
              backgroundColor: AppColors.danger),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    final bottom = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      margin: const EdgeInsets.only(top: 80),
      decoration: const BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          // Handle
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 12, bottom: 4),
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          // Header
          Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: Spacing.screenH, vertical: Spacing.sm),
            child: Row(children: [
              Text(
                isEdit ? 'Edit Category' : 'New Category',
                style: AppTextStyles.sectionHead,
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.of(context).pop(),
                color: AppColors.textMuted,
                iconSize: 20,
              ),
            ]),
          ),
          const Divider(height: 1, color: AppColors.border),
          // Form body
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                Spacing.screenH,
                Spacing.base,
                Spacing.screenH,
                Spacing.base + bottom,
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Name
                    const AppFieldLabel('Category name *'),
                    AppFormField(
                      controller: _name,
                      hint: 'e.g. Popular, Drinks, Snacks',
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Name is required'
                          : null,
                    ),
                    const SizedBox(height: Spacing.base),

                    // Description
                    const AppFieldLabel('Description'),
                    AppFormField(
                      controller: _description,
                      hint: 'Optional short description',
                      maxLines: 2,
                    ),
                    const SizedBox(height: Spacing.base),

                    // Sort order
                    const AppFieldLabel('Sort order'),
                    AppFormField(
                      controller: _sortOrder,
                      hint: '0',
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                    ),
                    const SizedBox(height: Spacing.base),

                    // Active toggle
                    Row(children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Active', style: AppTextStyles.cardTitle),
                            Text('Show in menu catalog',
                                style: AppTextStyles.meta),
                          ],
                        ),
                      ),
                      Switch.adaptive(
                        value: _isActive,
                        activeTrackColor: AppColors.primary,
                        onChanged: (v) => setState(() => _isActive = v),
                      ),
                    ]),

                    const SizedBox(height: Spacing.xl),

                    // Save button
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: FilledButton(
                        onPressed: _saving ? null : _submit,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(Spacing.radiusMd),
                          ),
                        ),
                        child: _saving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white),
                              )
                            : Text(
                                isEdit ? 'Save changes' : 'Create category',
                                style: AppTextStyles.buttonLabel,
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

