import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Typographie éditoriale de ChassIA :
/// - **Fraunces** : titres, noms de jeux, grands chiffres ;
/// - **Nunito Sans** : textes, descriptions, boutons ;
/// - **IBM Plex Mono** : petits labels, catégories, scores, dates.
abstract final class AppTypography {
  /// Style « tampon / label » en majuscules espacées (IBM Plex Mono).
  static TextStyle monoLabel(
    TextTheme textTheme, {
    Color? color,
    double? fontSize,
  }) {
    return (textTheme.labelMedium ?? const TextStyle()).copyWith(
      color: color,
      fontSize: fontSize,
      letterSpacing: 1.1,
      fontWeight: FontWeight.w600,
    );
  }

  static TextTheme textTheme({required Brightness brightness}) {
    final bool isDark = brightness == Brightness.dark;
    final Color primary = isDark ? AppColors.nightInk : AppColors.ink;
    final Color secondary = isDark ? AppColors.nightMuted : AppColors.muted;

    // Base neutre du bon brightness : les couleurs par défaut restent lisibles.
    final TextTheme base = ThemeData(brightness: brightness).textTheme;
    final TextTheme serif = GoogleFonts.frauncesTextTheme(base);
    final TextTheme sans = GoogleFonts.nunitoSansTextTheme(base);
    final TextTheme mono = GoogleFonts.ibmPlexMonoTextTheme(base);

    return base.copyWith(
      // --- Fraunces : titres & grands nombres --------------------------------
      displayLarge: serif.displayLarge?.copyWith(
        fontSize: 40,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.6,
        height: 1.06,
        color: primary,
      ),
      displayMedium: serif.displayMedium?.copyWith(
        fontSize: 34,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.4,
        height: 1.1,
        color: primary,
      ),
      displaySmall: serif.displaySmall?.copyWith(
        fontSize: 28,
        fontWeight: FontWeight.w600,
        height: 1.15,
        color: primary,
      ),
      headlineLarge: serif.headlineLarge?.copyWith(
        fontSize: 28,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.3,
        height: 1.15,
        color: primary,
      ),
      headlineMedium: serif.headlineMedium?.copyWith(
        fontSize: 24,
        fontWeight: FontWeight.w600,
        height: 1.2,
        color: primary,
      ),
      headlineSmall: serif.headlineSmall?.copyWith(
        fontSize: 21,
        fontWeight: FontWeight.w600,
        height: 1.2,
        color: primary,
      ),
      titleLarge: serif.titleLarge?.copyWith(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        height: 1.2,
        color: primary,
      ),
      // --- Nunito Sans : interface & lecture ---------------------------------
      titleMedium: sans.titleMedium?.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: primary,
      ),
      titleSmall: sans.titleSmall?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: primary,
      ),
      bodyLarge: sans.bodyLarge?.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        height: 1.5,
        color: primary,
      ),
      bodyMedium: sans.bodyMedium?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.5,
        color: primary,
      ),
      bodySmall: sans.bodySmall?.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        height: 1.45,
        color: secondary,
      ),
      labelLarge: sans.labelLarge?.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.2,
        color: primary,
      ),
      // --- IBM Plex Mono : labels, chiffres, métadonnées ---------------------
      labelMedium: mono.labelMedium?.copyWith(
        fontSize: 11,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.9,
        color: secondary,
      ),
      labelSmall: mono.labelSmall?.copyWith(
        fontSize: 10,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.8,
        color: secondary,
      ),
    );
  }
}
