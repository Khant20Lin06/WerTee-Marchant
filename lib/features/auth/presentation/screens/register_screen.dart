import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_colors_ext.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../app/theme/spacing.dart';
import '../../../../shared/widgets/app_error_banner.dart';
import '../providers/auth_controller.dart';

const _storeTypes = [
  ('restaurant', 'Restaurant'),
  ('grocery', 'Grocery'),
  ('pharmacy', 'Pharmacy'),
  ('beauty', 'Beauty'),
  ('fashion', 'Fashion'),
];

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey       = GlobalKey<FormState>();
  final _nameCt        = TextEditingController();
  final _phoneCt       = TextEditingController();
  final _passwordCt    = TextEditingController();
  final _confirmCt     = TextEditingController();
  String _storeType    = 'restaurant';
  bool _obscure        = true;
  bool _obscureConfirm = true;

  @override
  void dispose() {
    _nameCt.dispose();
    _phoneCt.dispose();
    _passwordCt.dispose();
    _confirmCt.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    await ref.read(authControllerProvider.notifier).register(
          phone: _phoneCt.text.trim(),
          password: _passwordCt.text,
          name: _nameCt.text.trim(),
          storeType: _storeType,
        );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(authControllerProvider);

    final c = context.appColors;
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Spacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Logo(),
                    const SizedBox(height: Spacing.xxl),
                    const Text('Create Account', style: AppTextStyles.heading),
                    const SizedBox(height: Spacing.xs),
                    const Text(
                      'Register your merchant store',
                      style: AppTextStyles.body,
                    ),
                    const SizedBox(height: Spacing.xxl),

                    // Business name
                    _buildField(
                      controller: _nameCt,
                      label: 'Business Name',
                      hint: 'e.g. Tea House',
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Enter your business name'
                          : null,
                    ),
                    const SizedBox(height: Spacing.md),

                    // Phone
                    _buildField(
                      controller: _phoneCt,
                      label: 'Phone Number',
                      hint: '+959XXXXXXXXX',
                      keyboardType: TextInputType.phone,
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'Enter phone number';
                        }
                        if (!RegExp(r'^\+?[0-9]{7,15}$')
                            .hasMatch(v.trim())) {
                          return 'Invalid phone number';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: Spacing.md),

                    // Store type
                    _buildLabel('Store Type'),
                    const SizedBox(height: Spacing.xs),
                    // ignore: deprecated_member_use
                    DropdownButtonFormField<String>(
                      value: _storeType,
                      decoration: _inputDecoration(hint: ''),
                      items: _storeTypes
                          .map((t) => DropdownMenuItem(
                                value: t.$1,
                                child: Text(t.$2),
                              ))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _storeType = v);
                      },
                    ),
                    const SizedBox(height: Spacing.md),

                    // Password
                    _buildField(
                      controller: _passwordCt,
                      label: 'Password',
                      hint: '••••••••',
                      obscure: _obscure,
                      suffix: IconButton(
                        icon: Icon(
                          _obscure
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          size: 20,
                          color: c.textMuted,
                        ),
                        onPressed: () =>
                            setState(() => _obscure = !_obscure),
                      ),
                      validator: (v) {
                        if (v == null || v.length < 6) {
                          return 'Minimum 6 characters';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: Spacing.md),

                    // Confirm password
                    _buildField(
                      controller: _confirmCt,
                      label: 'Confirm Password',
                      hint: '••••••••',
                      obscure: _obscureConfirm,
                      suffix: IconButton(
                        icon: Icon(
                          _obscureConfirm
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          size: 20,
                          color: c.textMuted,
                        ),
                        onPressed: () =>
                            setState(() => _obscureConfirm = !_obscureConfirm),
                      ),
                      validator: (v) {
                        if (v != _passwordCt.text) {
                          return 'Passwords do not match';
                        }
                        return null;
                      },
                    ),

                    if (state.errorMessage != null) ...[
                      const SizedBox(height: Spacing.md),
                      AppErrorBanner(message: state.errorMessage!),
                    ],
                    const SizedBox(height: Spacing.xl),

                    // Submit
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: state.isLoading ? null : _submit,
                        child: state.isLoading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Create Account'),
                      ),
                    ),
                    const SizedBox(height: Spacing.lg),

                    // Back to login
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Already have an account? ',
                          style: AppTextStyles.body
                              .copyWith(color: c.textSecondary),
                        ),
                        GestureDetector(
                          onTap: () => context.go(RouteNames.login),
                          child: Text(
                            'Sign in',
                            style: AppTextStyles.body.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String label) =>
      Text(label, style: AppTextStyles.caption);

  InputDecoration _inputDecoration({required String hint}) {
    final c = context.appColors;
    return InputDecoration(
      hintText: hint,
      hintStyle: AppTextStyles.body.copyWith(color: c.textMuted),
      filled: true,
      fillColor: c.card,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: Spacing.base,
        vertical: Spacing.md,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Spacing.radiusMd),
        borderSide: BorderSide(color: c.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Spacing.radiusMd),
        borderSide: BorderSide(color: c.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Spacing.radiusMd),
        borderSide: const BorderSide(color: AppColors.primary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Spacing.radiusMd),
        borderSide: const BorderSide(color: AppColors.danger),
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required String hint,
    TextInputType? keyboardType,
    bool obscure = false,
    Widget? suffix,
    String? Function(String?)? validator,
  }) {
    final c = context.appColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel(label),
        const SizedBox(height: Spacing.xs),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          obscureText: obscure,
          validator: validator,
          style: AppTextStyles.body.copyWith(color: c.textPrimary),
          decoration: _inputDecoration(hint: hint).copyWith(suffixIcon: suffix),
        ),
      ],
    );
  }
}

class _Logo extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(Spacing.radiusMd),
        ),
        child: const Icon(Icons.storefront_rounded,
            color: Colors.white, size: 28),
      );
}
