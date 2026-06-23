import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text_styles.dart';
import '../../app/theme/spacing.dart';

/// Small eyebrow label above a form field.
class AppFieldLabel extends StatelessWidget {
  const AppFieldLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Text(text, style: AppTextStyles.eyebrow.copyWith(fontSize: 10)),
      );
}

/// Styled TextFormField consistent with the merchant app design system.
class AppFormField extends StatelessWidget {
  const AppFormField({
    super.key,
    required this.controller,
    this.hint,
    this.validator,
    this.keyboardType,
    this.inputFormatters,
    this.maxLines = 1,
    this.suffixText,
    this.prefixText,
    this.enabled = true,
  });

  final TextEditingController controller;
  final String? hint;
  final FormFieldValidator<String>? validator;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final int maxLines;
  final String? suffixText;
  final String? prefixText;
  final bool enabled;

  @override
  Widget build(BuildContext context) => TextFormField(
        controller: controller,
        validator: validator,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        maxLines: maxLines,
        enabled: enabled,
        style: AppTextStyles.body,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: AppTextStyles.meta,
          suffixText: suffixText,
          prefixText: prefixText,
          contentPadding: const EdgeInsets.symmetric(
              horizontal: Spacing.md, vertical: 10),
          filled: true,
          fillColor: enabled ? AppColors.surface1 : AppColors.appBackground,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(Spacing.radiusMd),
            borderSide: const BorderSide(color: AppColors.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(Spacing.radiusMd),
            borderSide: const BorderSide(color: AppColors.border),
          ),
          disabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(Spacing.radiusMd),
            borderSide: BorderSide(color: AppColors.border.withAlpha(120)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(Spacing.radiusMd),
            borderSide:
                const BorderSide(color: AppColors.primary, width: 1.5),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(Spacing.radiusMd),
            borderSide: const BorderSide(color: AppColors.danger),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(Spacing.radiusMd),
            borderSide: const BorderSide(color: AppColors.danger, width: 1.5),
          ),
        ),
      );
}
