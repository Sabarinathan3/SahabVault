import 'package:flutter/material.dart';

/// Central color palette for Sahab Vault.
/// All UI components must reference these — never use raw hex literals in screen files.
class AppColors {
  AppColors._();

  // ── Brand ────────────────────────────────────────────────────────
  static const Color primary    = Color(0xFF2563EB);
  static const Color accent     = Color(0xFF6366F1);

  // ── Backgrounds ──────────────────────────────────────────────────
  static const Color bgWhite    = Color(0xFFFFFFFF);
  static const Color surface    = Color(0xFFF5F7FA);
  static const Color surfaceAlt = Color(0xFFEFF6FF);

  // ── Text ─────────────────────────────────────────────────────────
  static const Color textPrimary   = Color(0xFF111827);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textDisabled  = Color(0xFF9CA3AF);

  // ── Border ───────────────────────────────────────────────────────
  static const Color border        = Color(0xFFE5E7EB);
  static const Color borderLight   = Color(0xFFF3F4F6);

  // ── Risk ─────────────────────────────────────────────────────────
  static const Color riskHigh   = Color(0xFFEF4444);
  static const Color riskMedium = Color(0xFFF59E0B);
  static const Color riskLow    = Color(0xFF10B981);

  // ── Utility ──────────────────────────────────────────────────────
  static const Color shadow     = Color(0x08000000); // 3% black

  static Color riskColor(String level) {
    switch (level.toUpperCase()) {
      case 'HIGH':   return riskHigh;
      case 'MEDIUM': return riskMedium;
      case 'LOW':    return riskLow;
      default:       return textDisabled;
    }
  }
}
