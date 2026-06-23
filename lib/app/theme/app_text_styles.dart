import 'package:flutter/material.dart';
import 'app_colors.dart';

class AppTextStyles {
  const AppTextStyles._();

  static const heading = TextStyle(
    fontFamily: 'Inter', fontSize: 22, fontWeight: FontWeight.w800,
    color: AppColors.textPrimary, letterSpacing: -0.66, height: 1.2,
  );
  static const title = TextStyle(
    fontFamily: 'Inter', fontSize: 18, fontWeight: FontWeight.w800,
    color: AppColors.textPrimary, letterSpacing: -0.54, height: 1.25,
  );
  static const sectionHead = TextStyle(
    fontFamily: 'Inter', fontSize: 15, fontWeight: FontWeight.w700,
    color: AppColors.textPrimary, height: 1.3,
  );
  static const cardTitle = TextStyle(
    fontFamily: 'Inter', fontSize: 13, fontWeight: FontWeight.w700,
    color: AppColors.textPrimary, height: 1.3,
  );
  static const body = TextStyle(
    fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w500,
    color: AppColors.textSecondary, height: 1.5,
  );
  static const meta = TextStyle(
    fontFamily: 'Inter', fontSize: 11, fontWeight: FontWeight.w500,
    color: AppColors.textMuted, height: 1.4,
  );
  static const price = TextStyle(
    fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w800,
    color: AppColors.textPrimary,
  );
  static const eyebrow = TextStyle(
    fontFamily: 'Inter', fontSize: 10, fontWeight: FontWeight.w700,
    color: AppColors.textMuted, letterSpacing: 1.0, height: 1.4,
  );
  static const caption = TextStyle(
    fontFamily: 'Inter', fontSize: 12, fontWeight: FontWeight.w500,
    color: AppColors.textSecondary, height: 1.4,
  );
  static const buttonLabel = TextStyle(
    fontFamily: 'Inter', fontSize: 15, fontWeight: FontWeight.w700,
    color: AppColors.cardWhite, letterSpacing: 0.15,
  );
}
