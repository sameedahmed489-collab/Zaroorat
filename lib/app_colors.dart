import 'package:flutter/material.dart';

class AppColors {
  // ── Core palette ──────────────────────────────────────
  static const Color primary        = Color(0xFF000000); // Black
  static const Color accent         = Color(0xFFA3E635); // Vibrant Lime Green
  static const Color background     = Color(0xFFFFFFFF); // White
  static const Color surface        = Color(0xFFF5F5F5);
  static const Color surfaceBright  = Color(0xFFEEEEEE);

  // ── Text ──────────────────────────────────────────────
  static const Color textPrimary    = Color(0xFF0D0D0D);
  static const Color textSecondary  = Color(0xFF757575);
  static const Color textOnDark     = Color(0xFFFFFFFF);
  static const Color textMuted      = Color(0xFFBDBDBD);

  // ── Status ────────────────────────────────────────────
  static const Color success        = Color(0xFF4CAF50);
  static const Color error          = Color(0xFFE53935);
  static const Color warning        = Color(0xFFFF9800);
  static const Color info           = Color(0xFF2196F3);

  // ── Misc ──────────────────────────────────────────────
  static const Color divider        = Color(0xFFE0E0E0);
  static const Color cardShadow     = Color(0x1A000000);

  // ── Dark Mode ─────────────────────────────────────────
  static const Color backgroundDark = Color(0xFF222222);
  static const Color surfaceDark    = Color(0xFF2C2C2C);
  static const Color cardDark       = Color(0xFF383838);
  static const Color textPrimaryDark = Color(0xFFF5F5F5);
  static const Color textSecondaryDark = Color(0xFFB0B0B0);
  static const Color dividerDark    = Color(0xFF444444);

  // ── Aliases for backward compat ───────────────────────
  static const Color secondaryLime      = accent;
  static const Color onSurface          = textPrimary;
  static const Color onSurfaceVariant   = textSecondary;
  static const Color glassBorder        = divider;
  static const Color glassBackground    = surface;
  static const Color primaryTeal        = accent;
  static const Color primaryTealLight   = Color(0xFF81C784);
}
