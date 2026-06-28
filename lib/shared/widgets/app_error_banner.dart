import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_colors_ext.dart';
import '../../app/theme/app_text_styles.dart';
import '../../app/theme/spacing.dart';

class AppErrorBanner extends StatelessWidget {
  const AppErrorBanner({super.key, required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Container(
      margin: const EdgeInsets.fromLTRB(
          Spacing.screenH, Spacing.sm, Spacing.screenH, 0),
      padding: const EdgeInsets.all(Spacing.sm),
      decoration: BoxDecoration(
        color: c.dangerBg,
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
}
