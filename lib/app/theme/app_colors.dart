import 'package:flutter/material.dart';

class AppColors {
  const AppColors._();

  // ── Brand ────────────────────────────────────────────────────────────────
  static const primary        = Color(0xFF5B4FE9);
  static const primaryLight   = Color(0xFF7B70F0);
  static const primarySurface = Color(0xFFEEF0FF);
  static const primaryBorder  = Color(0xFFC8C4F8);

  // ── Light surfaces ────────────────────────────────────────────────────────
  static const appBackground  = Color(0xFFF0EFFB);
  static const cardWhite      = Color(0xFFFFFFFF);
  static const surface1       = Color(0xFFF6F5FF);
  static const surface2       = Color(0xFFEEEEFF);
  static const border         = Color(0xFFE8E6F8);

  // ── Light text ────────────────────────────────────────────────────────────
  static const textPrimary    = Color(0xFF1A1730);
  static const textSecondary  = Color(0xFF4A4770);
  static const textMuted      = Color(0xFF8A88A8);

  // ── Dark surfaces ─────────────────────────────────────────────────────────
  static const darkBg         = Color(0xFF0F0D1A);  // page background
  static const darkCard       = Color(0xFF1A1730);  // card / drawer
  static const darkSurface1   = Color(0xFF221F38);  // input, subtle bg
  static const darkSurface2   = Color(0xFF2C2848);  // slightly elevated
  static const darkBorder     = Color(0xFF2E2B4A);  // dividers

  // ── Dark text ─────────────────────────────────────────────────────────────
  static const darkTextPrimary   = Color(0xFFF0EEFF);
  static const darkTextSecondary = Color(0xFFB8B4D8);
  static const darkTextMuted     = Color(0xFF6E6B8A);

  // ── Semantic ──────────────────────────────────────────────────────────────
  static const success        = Color(0xFF16A660);
  static const successBg      = Color(0xFFE8FAF2);
  static const successBgDark  = Color(0xFF0D2E1E);

  static const warning        = Color(0xFFD4820A);
  static const warningBg      = Color(0xFFFFF8E8);
  static const warningBgDark  = Color(0xFF2A1E04);

  static const danger         = Color(0xFFD84040);
  static const dangerBg       = Color(0xFFFFF0F0);
  static const dangerBgDark   = Color(0xFF2A0D0D);

  static const pickup         = Color(0xFFE06520);
  static const pickupBg       = Color(0xFFFFF3EC);
  static const pickupBgDark   = Color(0xFF2A1408);

  // ── Order status ──────────────────────────────────────────────────────────
  static const statusPending      = Color(0xFFD4820A);
  static const statusPendingBg    = Color(0xFFFFF8E8);
  static const statusPendingBgDark= Color(0xFF2A1E04);

  static const statusConfirmed    = Color(0xFF3B82F6);
  static const statusConfirmedBg  = Color(0xFFDBEAFE);
  static const statusConfirmedBgDark = Color(0xFF0D1E3A);

  static const statusPreparing    = Color(0xFF8B5CF6);
  static const statusPreparingBg  = Color(0xFFEDE9FE);
  static const statusPreparingBgDark = Color(0xFF1A1030);

  static const statusReady        = Color(0xFF16A660);
  static const statusReadyBg      = Color(0xFFE8FAF2);
  static const statusReadyBgDark  = Color(0xFF0D2E1E);

  static const statusDelivering   = Color(0xFF06B6D4);
  static const statusDeliveringBg = Color(0xFFCFFAFE);
  static const statusDeliveringBgDark = Color(0xFF052028);

  static const statusDelivered    = Color(0xFF16A660);
  static const statusDeliveredBg  = Color(0xFFE8FAF2);
  static const statusDeliveredBgDark = Color(0xFF0D2E1E);

  static const statusCancelled    = Color(0xFFD84040);
  static const statusCancelledBg  = Color(0xFFFFF0F0);
  static const statusCancelledBgDark = Color(0xFF2A0D0D);
}
