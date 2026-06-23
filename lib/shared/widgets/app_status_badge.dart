import 'package:flutter/material.dart';

import '../../app/theme/app_text_styles.dart';
import '../../app/theme/spacing.dart';

/// Generic pill-shaped status badge.
class AppStatusBadge extends StatelessWidget {
  const AppStatusBadge({
    super.key,
    required this.label,
    required this.color,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(
            horizontal: Spacing.sm, vertical: 2),
        decoration: BoxDecoration(
          color: color.withAlpha(25),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: color.withAlpha(80)),
        ),
        child: Text(
          label,
          style: AppTextStyles.meta.copyWith(
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
}
