import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../app/theme/spacing.dart';
import '../../../../core/responsive/responsive_scaffold.dart';
import '../../../../shared/widgets/merchant_sidebar.dart';
import '../providers/store_profile_provider.dart';

class StoreProfileScreen extends ConsumerWidget {
  const StoreProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(storeProfileControllerProvider);

    if (state.isLoading) {
      return const ResponsiveScaffold(
        title: 'Store Profile',
        sidebar: MerchantSidebar(),
        body: Center(
            child: CircularProgressIndicator(color: AppColors.primary)),
      );
    }

    if (state.profile == null) {
      return ResponsiveScaffold(
        title: 'Store Profile',
        sidebar: const MerchantSidebar(),
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.storefront_outlined,
                size: 48, color: AppColors.textMuted),
            const SizedBox(height: Spacing.md),
            Text(state.errorMessage ?? 'Could not load profile',
                style: AppTextStyles.body),
            const SizedBox(height: Spacing.md),
            OutlinedButton(
              onPressed: () =>
                  ref.read(storeProfileControllerProvider.notifier).load(),
              child: const Text('Retry'),
            ),
          ]),
        ),
      );
    }

    return ResponsiveScaffold(
      title: 'Store Profile',
      sidebar: const MerchantSidebar(),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () =>
            ref.read(storeProfileControllerProvider.notifier).load(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
              Spacing.screenH, Spacing.base, Spacing.screenH, Spacing.xl),
          child: _ProfileForm(profile: state.profile!),
        ),
      ),
    );
  }
}

// ── Form ──────────────────────────────────────────────────────────────────────

class _ProfileForm extends ConsumerStatefulWidget {
  const _ProfileForm({required this.profile});
  final dynamic profile;

  @override
  ConsumerState<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends ConsumerState<_ProfileForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _supportPhone;
  late final TextEditingController _storeType;

  @override
  void initState() {
    super.initState();
    _name         = TextEditingController(text: widget.profile.name);
    _supportPhone = TextEditingController(text: widget.profile.supportPhone ?? '');
    _storeType    = TextEditingController(text: widget.profile.storeType);
  }

  @override
  void dispose() {
    _name.dispose();
    _supportPhone.dispose();
    _storeType.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final ok = await ref
        .read(storeProfileControllerProvider.notifier)
        .save(
          name: _name.text.trim(),
          supportPhone: _supportPhone.text.trim(),
          storeType: _storeType.text.trim(),
        );
    if (ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile updated'),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(storeProfileControllerProvider);
    final p     = state.profile ?? widget.profile;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Status card
          _StatusCard(profile: p),
          const SizedBox(height: Spacing.base),

          // Error banner
          if (state.errorMessage != null)
            _Banner(message: state.errorMessage!, isError: true),

          // Section: Business info
          const _SectionLabel('Business Information'),
          _Field(
            controller: _name,
            label: 'Store name *',
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Store name is required' : null,
          ),
          const SizedBox(height: Spacing.sm),
          _Field(
            controller: _storeType,
            label: 'Store type *',
            hint: 'e.g. restaurant, cafe, bakery',
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Store type is required' : null,
          ),
          const SizedBox(height: Spacing.base),

          // Section: Contact
          const _SectionLabel('Contact'),
          _ReadOnlyField(label: 'Phone number', value: p.phone),
          const SizedBox(height: Spacing.sm),
          _Field(
            controller: _supportPhone,
            label: 'Support phone',
            hint: 'Customer support number (optional)',
            keyboardType: TextInputType.phone,
          ),
          const SizedBox(height: Spacing.xl),

          // Save button
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton(
              onPressed: state.isSaving ? null : _save,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(Spacing.radiusMd)),
              ),
              child: state.isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Save changes', style: AppTextStyles.buttonLabel),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Status card ───────────────────────────────────────────────────────────────

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.profile});
  final dynamic profile;

  @override
  Widget build(BuildContext context) {
    final Color color;
    final Color bg;
    final String label;
    if (profile.isActive) {
      color = AppColors.success; bg = AppColors.successBg; label = 'Active';
    } else if (profile.isSuspended) {
      color = AppColors.danger; bg = AppColors.dangerBg; label = 'Suspended';
    } else {
      color = AppColors.warning; bg = AppColors.warningBg; label = 'Pending review';
    }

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
              profile.name.isNotEmpty
                  ? profile.name[0].toUpperCase()
                  : 'M',
              style: AppTextStyles.title.copyWith(color: AppColors.primary),
            ),
          ),
        ),
        const SizedBox(width: Spacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(profile.name, style: AppTextStyles.cardTitle),
              const SizedBox(height: 2),
              Text(profile.phone, style: AppTextStyles.meta),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(
              horizontal: Spacing.sm, vertical: 4),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(Spacing.radiusPill),
          ),
          child: Text(label,
              style: AppTextStyles.eyebrow.copyWith(color: color, fontSize: 9)),
        ),
      ]),
    );
  }
}

// ── Helpers ───────────────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: Spacing.sm),
        child: Text(text.toUpperCase(),
            style: AppTextStyles.eyebrow.copyWith(fontSize: 10)),
      );
}

class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    required this.label,
    this.hint,
    this.validator,
    this.keyboardType,
  });
  final TextEditingController controller;
  final String label;
  final String? hint;
  final FormFieldValidator<String>? validator;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) => TextFormField(
        controller: controller,
        validator: validator,
        keyboardType: keyboardType,
        style: AppTextStyles.body,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          labelStyle: AppTextStyles.meta,
          hintStyle: AppTextStyles.meta,
          filled: true,
          fillColor: AppColors.cardWhite,
          contentPadding: const EdgeInsets.symmetric(
              horizontal: Spacing.md, vertical: Spacing.sm),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(Spacing.radiusMd),
            borderSide: const BorderSide(color: AppColors.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(Spacing.radiusMd),
            borderSide: const BorderSide(color: AppColors.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(Spacing.radiusMd),
            borderSide:
                const BorderSide(color: AppColors.primary, width: 1.5),
          ),
        ),
      );
}

class _ReadOnlyField extends StatelessWidget {
  const _ReadOnlyField({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(
            horizontal: Spacing.md, vertical: Spacing.sm),
        decoration: BoxDecoration(
          color: AppColors.surface1,
          borderRadius: BorderRadius.circular(Spacing.radiusMd),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: AppTextStyles.meta),
            const SizedBox(height: 2),
            Text(value, style: AppTextStyles.body),
          ],
        ),
      );
}

class _Banner extends StatelessWidget {
  const _Banner({required this.message, required this.isError});
  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: Spacing.md),
        padding: const EdgeInsets.all(Spacing.sm),
        decoration: BoxDecoration(
          color: isError ? AppColors.dangerBg : AppColors.successBg,
          borderRadius: BorderRadius.circular(Spacing.radiusMd),
          border: Border.all(
              color: (isError ? AppColors.danger : AppColors.success)
                  .withAlpha(60)),
        ),
        child: Row(children: [
          Icon(
            isError
                ? Icons.error_outline_rounded
                : Icons.check_circle_outline_rounded,
            size: 14,
            color: isError ? AppColors.danger : AppColors.success,
          ),
          const SizedBox(width: Spacing.xs),
          Expanded(
            child: Text(message,
                style: AppTextStyles.meta.copyWith(
                    color: isError ? AppColors.danger : AppColors.success)),
          ),
        ]),
      );
}
