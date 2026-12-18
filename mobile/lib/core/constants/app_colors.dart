import 'package:flutter/material.dart';

/// AppColors — Palette vert médical & blanc HealthMonitor
///
/// Couleur primaire : Vert médical (médecine, santé, confiance)
/// Couleur secondaire : Blanc pur (propreté, clarté)
/// Accent : Vert foncé pour les états actifs
class AppColors {
  // ══════════════════════════════════════════════════════════════
  // PRIMARY — Vert médical
  // ══════════════════════════════════════════════════════════════
  static const Color primary = Color(0xFF16A34A); // Vert médical principal
  static const Color primaryDark = Color(
    0xFF15803D,
  ); // Vert foncé (header, gradient)
  static const Color primaryLight = Color(
    0xFF22C55E,
  ); // Vert clair (hover, highlight)
  static const Color primaryContainer = Color(
    0xFFDCFCE7,
  ); // Fond vert très clair

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primaryDark, primary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient splashGradient = LinearGradient(
    colors: [
      Color(0xFF15803D), // Vert foncé
      Color(0xFF16A34A), // Vert médical
      Color(0xFF4ADE80), // Vert clair
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // ══════════════════════════════════════════════════════════════
  // STATUS — Couleurs sémantiques (inchangées, standard médical)
  // ══════════════════════════════════════════════════════════════
  static const Color success = Color(0xFF16A34A); // = primary (cohérence)
  static const Color successLight = Color(0xFFDCFCE7);
  static const Color danger = Color(0xFFDC2626); // Rouge urgence
  static const Color dangerLight = Color(0xFFFEE2E2);
  static const Color warning = Color(0xFFF59E0B); // Orange avertissement
  static const Color warningLight = Color(0xFFFEF3C7);
  static const Color ai = Color(0xFF8B5CF6); // Violet IA

  // ══════════════════════════════════════════════════════════════
  // LIGHT THEME
  // ══════════════════════════════════════════════════════════════
  static const Color background = Color(0xFFF0FDF4); // Blanc légèrement vert
  static const Color surface = Colors.white;
  static const Color border = Color(0xFFBBF7D0); // Bordure verte légère
  static const Color borderLight = Color(0xFFE5E7EB); // Bordure grise standard

  static const Color textPrimary = Color(0xFF111827);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textTertiary = Color(0xFF9CA3AF);
  static const Color textOnPrimary = Colors.white;

  // ══════════════════════════════════════════════════════════════
  // DARK THEME
  // ══════════════════════════════════════════════════════════════
  static const Color darkBackground = Color(0xFF0F1F14); // Fond très foncé vert
  static const Color darkSurface = Color(0xFF1A2E1F); // Surface foncée vert
  static const Color darkBorder = Color(0xFF2D4A35); // Bordure foncée verte
  static const Color darkText = Colors.white;

  // ══════════════════════════════════════════════════════════════
  // SPÉCIFIQUES MÉDICAL
  // ══════════════════════════════════════════════════════════════
  static const Color normalVital = Color(0xFF16A34A); // Paramètre normal (vert)
  static const Color warningVital = Color(0xFFF59E0B); // Avertissement (orange)
  static const Color urgenceVital = Color(0xFFDC2626); // Urgence (rouge)
}
