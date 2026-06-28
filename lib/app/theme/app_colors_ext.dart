import 'package:flutter/material.dart';
import 'app_colors.dart';

/// Extension on BuildContext that returns the correct color for the current
/// theme mode. Use: context.appColors.card, context.appColors.border, etc.
extension AppColorsContext on BuildContext {
  AppColorSet get appColors {
    final dark = Theme.of(this).brightness == Brightness.dark;
    return AppColorSet(dark: dark);
  }
}

class AppColorSet {
  const AppColorSet({required this.dark});
  final bool dark;

  // ── Surfaces ───────────────────────────────────────────────────────────────
  Color get bg      => dark ? AppColors.darkBg      : AppColors.appBackground;
  Color get card    => dark ? AppColors.darkCard     : AppColors.cardWhite;
  Color get subtle  => dark ? AppColors.darkSurface1 : AppColors.surface1;
  Color get surface2 => dark ? AppColors.darkSurface2 : AppColors.surface2;
  Color get border  => dark ? AppColors.darkBorder   : AppColors.border;

  // ── Text ──────────────────────────────────────────────────────────────────
  Color get textPrimary   => dark ? AppColors.darkTextPrimary   : AppColors.textPrimary;
  Color get textSecondary => dark ? AppColors.darkTextSecondary : AppColors.textSecondary;
  Color get textMuted     => dark ? AppColors.darkTextMuted     : AppColors.textMuted;

  // ── Brand ─────────────────────────────────────────────────────────────────
  Color get brand       => AppColors.primary;
  Color get brandLight  => AppColors.primaryLight;
  Color get brandMuted  => dark ? AppColors.darkSurface2  : AppColors.primarySurface;
  Color get brandBorder => dark ? AppColors.darkBorder    : AppColors.primaryBorder;

  // ── Semantic ──────────────────────────────────────────────────────────────
  Color get success   => AppColors.success;
  Color get successBg => dark ? AppColors.successBgDark : AppColors.successBg;

  Color get warning   => AppColors.warning;
  Color get warningBg => dark ? AppColors.warningBgDark : AppColors.warningBg;

  Color get danger    => AppColors.danger;
  Color get dangerBg  => dark ? AppColors.dangerBgDark  : AppColors.dangerBg;

  Color get pickup    => AppColors.pickup;
  Color get pickupBg  => dark ? AppColors.pickupBgDark  : AppColors.pickupBg;

  // ── Order status ──────────────────────────────────────────────────────────
  Color get statusPendingColor    => AppColors.statusPending;
  Color get statusPendingBg       => dark ? AppColors.statusPendingBgDark    : AppColors.statusPendingBg;
  Color get statusConfirmedColor  => AppColors.statusConfirmed;
  Color get statusConfirmedBg     => dark ? AppColors.statusConfirmedBgDark  : AppColors.statusConfirmedBg;
  Color get statusPreparingColor  => AppColors.statusPreparing;
  Color get statusPreparingBg     => dark ? AppColors.statusPreparingBgDark  : AppColors.statusPreparingBg;
  Color get statusReadyColor      => AppColors.statusReady;
  Color get statusReadyBg         => dark ? AppColors.statusReadyBgDark      : AppColors.statusReadyBg;
  Color get statusDeliveringColor => AppColors.statusDelivering;
  Color get statusDeliveringBg    => dark ? AppColors.statusDeliveringBgDark : AppColors.statusDeliveringBg;
  Color get statusDeliveredColor  => AppColors.statusDelivered;
  Color get statusDeliveredBg     => dark ? AppColors.statusDeliveredBgDark  : AppColors.statusDeliveredBg;
  Color get statusCancelledColor  => AppColors.statusCancelled;
  Color get statusCancelledBg     => dark ? AppColors.statusCancelledBgDark  : AppColors.statusCancelledBg;
}
