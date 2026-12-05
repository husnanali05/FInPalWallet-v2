import 'package:flutter/material.dart';

/// NectarTheme — Premium Midnight Design System for FinPal Wallet.
///
/// Supports dark/light mode with optional animated color interpolation
/// during theme transitions.
class NectarTheme {
  final bool isDark;
  final double? animValue;
  final bool? targetIsDark;

  const NectarTheme(this.isDark, {this.animValue, this.targetIsDark});

  Color _lerp(Color cDark, Color cLight) {
    if (animValue != null && targetIsDark != null) {
      final oldColor = isDark ? cDark : cLight;
      final newColor = targetIsDark! ? cDark : cLight;
      return Color.lerp(oldColor, newColor, animValue!)!;
    }
    return isDark ? cDark : cLight;
  }

  Color lerpColor(Color cDark, Color cLight) => _lerp(cDark, cLight);

  // ── Surfaces ─────────────────────────────────────
  Color get bg => _lerp(const Color(0xFF0D0E15), const Color(0xFFF4F6F9));
  Color get card => _lerp(const Color(0xFF141620), const Color(0xFFFFFFFF));
  Color get elevatedCard => _lerp(const Color(0xFF1C1E2B), const Color(0xFFE9EDF5));
  Color get subBg => _lerp(const Color(0xFF10121A), const Color(0xFFF0F3F7));

  // ── Typography ────────────────────────────────────
  Color get text => _lerp(const Color(0xFFF1F5F9), const Color(0xFF0F172A));
  Color get textSub => _lerp(const Color(0xFF94A3B8), const Color(0xFF475569));
  Color get textMuted => _lerp(const Color(0xFF4B5563), const Color(0xFF9CA3AF));

  // ── Semantic — Cyber-Pastel palette ──────────────
  Color get green => const Color(0xFF10B981);    // vibrant emerald
  Color get red => const Color(0xFFFF4757);       // vibrant coral red
  Color get accent => const Color(0xFF7C3AED);    // vibrant violet
  Color get accentLight => const Color(0xFFA78BFA);
  Color get amber => const Color(0xFFF59E0B);     // vibrant amber

  // ── Structure ─────────────────────────────────────
  Color get border => _lerp(const Color(0xFF24283B), const Color(0xFFE2E8F0));
  Color get divider => _lerp(const Color(0xFF1E2132), const Color(0xFFE2E8F0));

  // ── Legacy aliases (used by painters) ────────────
  Color get pink => red;
  Color get cyan => accentLight;
  Color get purple => accent;
  Color get yellow => amber;
  Color get orange => const Color(0xFFF97316);
}
