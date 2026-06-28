import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_colors_ext.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../app/theme/spacing.dart';
import '../../../../shared/services/image_upload_service.dart';
import '../../../../shared/widgets/app_form_field.dart';
import '../../domain/entities/menu_item.dart';
import '../providers/menu_provider.dart';

Future<bool> showMenuItemForm(
  BuildContext context, {
  required String branchId,
  MenuItem? existing,
}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _MenuItemFormSheet(
      branchId: branchId,
      existing: existing,
    ),
  );
  return result ?? false;
}

class _MenuItemFormSheet extends ConsumerStatefulWidget {
  const _MenuItemFormSheet({required this.branchId, this.existing});
  final String branchId;
  final MenuItem? existing;

  @override
  ConsumerState<_MenuItemFormSheet> createState() =>
      _MenuItemFormSheetState();
}

class _MenuItemFormSheetState extends ConsumerState<_MenuItemFormSheet> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _name;
  late final TextEditingController _price;
  late final TextEditingController _description;
  late final TextEditingController _imageUrl;
  late final TextEditingController _sku;
  late final TextEditingController _barcode;
  late final TextEditingController _brand;
  late final TextEditingController _stockQty;
  late final TextEditingController _lowStock;

  String? _selectedCategoryId;
  bool _isAvailable = true;
  bool _isStockTracked = false;
  bool _saving = false;
  bool _uploading = false;
  XFile? _pickedImage;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _name        = TextEditingController(text: e?.name ?? '');
    _price       = TextEditingController(text: e != null ? e.basePrice.toStringAsFixed(0) : '');
    _description = TextEditingController(text: e?.description ?? '');
    _imageUrl    = TextEditingController(text: e?.imageUrl ?? '');
    _sku         = TextEditingController(text: e?.sku ?? '');
    _barcode     = TextEditingController(text: e?.barcode ?? '');
    _brand       = TextEditingController(text: e?.brand ?? '');
    _stockQty    = TextEditingController(text: e?.stockQuantity?.toString() ?? '');
    _lowStock    = TextEditingController(text: e?.lowStockThreshold?.toString() ?? '');
    _selectedCategoryId = e?.categoryId;
    _isAvailable    = e?.isAvailable    ?? true;
    _isStockTracked = e?.isStockTracked ?? false;
  }

  @override
  void dispose() {
    for (final c in [
      _name, _price, _description, _imageUrl,
      _sku, _barcode, _brand, _stockQty, _lowStock,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1200,
      maxHeight: 1200,
      imageQuality: 85,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _pickedImage = picked;
      _imageUrl.clear();
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    try {
      // Upload picked image first if any
      String? finalImageUrl = _imageUrl.text.trim().isEmpty
          ? null
          : _imageUrl.text.trim();

      if (_pickedImage != null) {
        setState(() => _uploading = true);
        finalImageUrl = await ref
            .read(imageUploadServiceProvider)
            .uploadMenuItemImage(_pickedImage!, widget.branchId);
        if (mounted) setState(() => _uploading = false);
      }

      await ref.read(menuControllerProvider(widget.branchId).notifier).saveItem(
        existing: widget.existing,
        name: _name.text.trim(),
        basePrice: double.parse(_price.text.trim()),
        categoryId: _selectedCategoryId,
        description: _description.text.trim().isEmpty ? null : _description.text.trim(),
        imageUrl: finalImageUrl,
        sku: _sku.text.trim().isEmpty ? null : _sku.text.trim(),
        barcode: _barcode.text.trim().isEmpty ? null : _barcode.text.trim(),
        brand: _brand.text.trim().isEmpty ? null : _brand.text.trim(),
        isAvailable: _isAvailable,
        isStockTracked: _isStockTracked,
        stockQuantity: _isStockTracked && _stockQty.text.isNotEmpty
            ? int.tryParse(_stockQty.text)
            : null,
        lowStockThreshold: _isStockTracked && _lowStock.text.isNotEmpty
            ? int.tryParse(_lowStock.text)
            : null,
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _uploading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: AppColors.danger,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = ref
        .watch(menuControllerProvider(widget.branchId))
        .categories;
    final isEdit = widget.existing != null;

    return Padding(
      // Shifts the sheet up when keyboard appears
      padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
      margin: const EdgeInsets.only(top: 60),
      decoration: BoxDecoration(
        color: context.appColors.bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          // Drag handle
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 12, bottom: 4),
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: context.appColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          // Header
          Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: Spacing.screenH, vertical: Spacing.sm),
            child: Row(
              children: [
                Text(
                  isEdit ? 'Edit Item' : 'Add Menu Item',
                  style: context.tsSectionHead,
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(false),
                  color: context.appColors.textMuted,
                  iconSize: 20,
                ),
              ],
            ),
          ),
          Divider(height: 1, color: context.appColors.border),
          // Form
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                Spacing.screenH,
                Spacing.base,
                Spacing.screenH,
                Spacing.xxl,
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Name
                    const AppFieldLabel('Item name *'),
                    AppFormField(
                      controller: _name,
                      hint: 'e.g. Mohinga',
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Name is required' : null,
                    ),
                    _gap(),

                    // Price
                    const AppFieldLabel('Base price (MMK) *'),
                    AppFormField(
                      controller: _price,
                      hint: 'e.g. 3500',
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return 'Price is required';
                        if (double.tryParse(v.trim()) == null) return 'Enter a valid number';
                        return null;
                      },
                    ),
                    _gap(),

                    // Category
                    const AppFieldLabel('Category'),
                    _CategoryDropdown(
                      categories: categories,
                      selectedId: _selectedCategoryId,
                      onChanged: (id) => setState(() => _selectedCategoryId = id),
                    ),
                    _gap(),

                    // Description
                    const AppFieldLabel('Description'),
                    AppFormField(
                      controller: _description,
                      hint: 'Short description...',
                      maxLines: 3,
                    ),
                    _gap(),

                    // Image
                    const AppFieldLabel('Image'),
                    _ImagePicker(
                      pickedImage: _pickedImage,
                      existingUrl: widget.existing?.imageUrl,
                      urlController: _imageUrl,
                      uploading: _uploading,
                      onPick: _pickImage,
                      onClear: () => setState(() {
                        _pickedImage = null;
                        _imageUrl.clear();
                      }),
                    ),
                    _gap(),

                    // SKU / Barcode / Brand row
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const AppFieldLabel('SKU'),
                              AppFormField(controller: _sku, hint: 'ITEM-001'),
                            ],
                          ),
                        ),
                        const SizedBox(width: Spacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const AppFieldLabel('Barcode'),
                              AppFormField(controller: _barcode, hint: '1234567890'),
                            ],
                          ),
                        ),
                      ],
                    ),
                    _gap(),
                    const AppFieldLabel('Brand'),
                    AppFormField(controller: _brand, hint: 'Optional brand name'),
                    _gap(),

                    // Divider
                    Divider(color: context.appColors.border),
                    const SizedBox(height: Spacing.sm),

                    // Availability toggle
                    _SwitchRow(
                      label: 'Available',
                      subtitle: 'Show this item to customers',
                      value: _isAvailable,
                      onChanged: (v) => setState(() => _isAvailable = v),
                    ),
                    _gap(),

                    // Stock tracking toggle
                    _SwitchRow(
                      label: 'Track stock',
                      subtitle: 'Manage inventory quantity',
                      value: _isStockTracked,
                      onChanged: (v) => setState(() => _isStockTracked = v),
                    ),

                    // Stock fields (conditional)
                    if (_isStockTracked) ...[
                      _gap(),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const AppFieldLabel('Stock quantity'),
                                AppFormField(
                                  controller: _stockQty,
                                  hint: '0',
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: Spacing.sm),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const AppFieldLabel('Low stock alert'),
                                AppFormField(
                                  controller: _lowStock,
                                  hint: '5',
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],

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
                            borderRadius: BorderRadius.circular(Spacing.radiusMd),
                          ),
                        ),
                        child: _saving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                isEdit ? 'Save changes' : 'Add item',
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
    ),  // Container
    );  // Padding
  }
}

// ── Small helpers ─────────────────────────────────────────────────────────────

SizedBox _gap() => const SizedBox(height: Spacing.base);

// ── Image picker widget ───────────────────────────────────────────────────────

class _ImagePicker extends StatelessWidget {
  const _ImagePicker({
    required this.pickedImage,
    required this.existingUrl,
    required this.urlController,
    required this.uploading,
    required this.onPick,
    required this.onClear,
  });

  final XFile? pickedImage;
  final String? existingUrl;
  final TextEditingController urlController;
  final bool uploading;
  final VoidCallback onPick;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    // Determine what to show as preview
    final hasPickedFile = pickedImage != null;
    final hasExistingUrl =
        existingUrl != null && existingUrl!.isNotEmpty && !hasPickedFile;
    final hasTypedUrl = urlController.text.trim().isNotEmpty && !hasPickedFile;
    final showPreview = hasPickedFile || hasExistingUrl || hasTypedUrl;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Preview area
        if (showPreview) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(Spacing.radiusMd),
            child: Stack(
              children: [
                hasPickedFile
                    ? Image.file(
                        File(pickedImage!.path),
                        width: double.infinity,
                        height: 160,
                        fit: BoxFit.cover,
                        errorBuilder: (ctx, __, ___) => _placeholder(ctx),
                      )
                    : Image.network(
                        hasExistingUrl
                            ? existingUrl!
                            : urlController.text.trim(),
                        width: double.infinity,
                        height: 160,
                        fit: BoxFit.cover,
                        errorBuilder: (ctx, __, ___) => _placeholder(ctx),
                      ),
                if (uploading)
                  const Positioned.fill(
                    child: ColoredBox(
                      color: Color(0x88000000),
                      child: Center(
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2),
                      ),
                    ),
                  ),
                Positioned(
                  top: 6,
                  right: 6,
                  child: GestureDetector(
                    onTap: onClear,
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: const BoxDecoration(
                        color: Color(0xCC000000),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.close_rounded,
                          color: Colors.white, size: 16),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: Spacing.sm),
        ],
        // Buttons row
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: uploading ? null : onPick,
                icon: const Icon(Icons.photo_library_outlined, size: 16),
                label:
                    Text(showPreview ? 'Change photo' : 'Choose from gallery'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: BorderSide(color: context.appColors.brandBorder),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(Spacing.radiusMd),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                ),
              ),
            ),
          ],
        ),
        // URL fallback field
        if (!hasPickedFile) ...[
          const SizedBox(height: Spacing.sm),
          AppFormField(
            controller: urlController,
            hint: 'Or paste image URL…',
            keyboardType: TextInputType.url,
          ),
        ],
      ],
    );
  }

  Widget _placeholder(BuildContext ctx) {
    final c = ctx.appColors;
    return Container(
      width: double.infinity,
      height: 160,
      color: c.subtle,
      child: Icon(Icons.broken_image_outlined, color: c.textMuted, size: 40),
    );
  }
}


class _CategoryDropdown extends StatelessWidget {
  const _CategoryDropdown({
    required this.categories,
    required this.selectedId,
    required this.onChanged,
  });

  final List<MenuCategory> categories;
  final String? selectedId;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Container(
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(Spacing.radiusMd),
        border: Border.all(color: c.border),
      ),
      padding: const EdgeInsets.symmetric(horizontal: Spacing.md),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String?>(
          value: selectedId,
          isExpanded: true,
          hint: Text('No category', style: context.tsMeta),
          style: context.tsBody,
          items: [
            const DropdownMenuItem<String?>(
              value: null,
              child: Text('No category'),
            ),
            ...categories.map(
              (c) => DropdownMenuItem<String?>(
                value: c.categoryId,
                child: Text(c.name),
              ),
            ),
          ],
          onChanged: onChanged,
        ),
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.label,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: context.tsCardTitle),
              Text(subtitle, style: context.tsMeta),
            ],
          ),
        ),
        Switch.adaptive(
          value: value,
          activeTrackColor: AppColors.primary,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
