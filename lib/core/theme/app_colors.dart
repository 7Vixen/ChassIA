import 'package:flutter/material.dart';

/// Palette de l'identité visuelle ChassIA.
///
/// Toutes les couleurs de l'application doivent venir de cette classe ou du
/// [ColorScheme] du thème : aucune couleur en dur dans les écrans.
abstract final class AppColors {
  /// Couleur d'accent principale (teal), utilisée comme graine Material 3.
  static const Color seed = Color(0xFF0E7C66);

  /// Accent secondaire corail.
  static const Color accent = Color(0xFFFF6B4A);

  /// Couleurs sémantiques.
  static const Color success = Color(0xFF22C55E);
  static const Color error = Color(0xFFEF4444);
  static const Color warning = Color(0xFFF59E0B);

  /// Fonds des thèmes clair et sombre.
  static const Color lightBackground = Color(0xFFF7F8F5);
  static const Color darkBackground = Color(0xFF0D1513);

  /// Surfaces des cartes.
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color darkSurface = Color(0xFF16211E);

  /// Surfaces secondaires (champs, tuiles).
  static const Color lightSurfaceMuted = Color(0xFFEFF1EC);
  static const Color darkSurfaceMuted = Color(0xFF1D2A26);

  /// Couleur du texte sur les surfaces colorées.
  static const Color onDark = Color(0xFFF4F7F5);
}
