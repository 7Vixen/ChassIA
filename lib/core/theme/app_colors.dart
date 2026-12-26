import 'package:flutter/material.dart';

/// Palette de l'identité visuelle ChassIA — « journal botanique vintage ».
///
/// Toutes les couleurs de l'application doivent venir de cette classe ou du
/// [ColorScheme] du thème : aucune couleur en dur dans les écrans.
///
/// Les noms historiques (`seed`, `accent`, `lightBackground`…) sont conservés
/// pour ne pas casser les appels existants ; ils pointent vers la nouvelle
/// palette papier / rose poudré / vert sauge.
abstract final class AppColors {
  // --- Papier -----------------------------------------------------------------
  static const Color paper = Color(0xFFF5F0E6); // fond principal
  static const Color paperSecondary = Color(0xFFEDE5D7); // fond secondaire
  static const Color paperCard = Color(0xFFFAF7F0); // cartes / feuilles
  static const Color paperDeep = Color(0xFFE4D9C8); // papier plus soutenu
  static const Color paperTextureBase = Color(0xFFF3EBDD);

  // --- Rose poudré (accent principal) ----------------------------------------
  static const Color pink = Color(0xFFE99AB5);
  static const Color blush = Color(0xFFF4D5DE);
  static const Color deepPink = Color(0xFFC96F91);
  static const Color palePink = Color(0xFFF8E7EC);

  // --- Vert botanique ---------------------------------------------------------
  static const Color sage = Color(0xFFA8B99D);
  static const Color lightSage = Color(0xFFDCE5D6);
  static const Color forest = Color(0xFF526B50);
  static const Color deepForest = Color(0xFF405840);

  // --- Neutres chauds ----------------------------------------------------------
  static const Color brown = Color(0xFF765C49);
  static const Color darkBrown = Color(0xFF493B32);
  static const Color ink = Color(0xFF302C2A);
  static const Color muted = Color(0xFF8C8175);
  static const Color paperBorder = Color(0xFFD8CCBA);
  static const Color divider = Color(0xFFDDD3C5);

  // --- Couleurs fonctionnelles -------------------------------------------------
  static const Color success = Color(0xFF78966B);
  static const Color error = Color(0xFFC66B70);
  static const Color warning = Color(0xFFD5A45F);
  static const Color info = Color(0xFF8297A7);

  // --- Nuit (« journal du soir ») ---------------------------------------------
  static const Color nightBackground = Color(0xFF211A16);
  static const Color nightSurface = Color(0xFF2C2420);
  static const Color nightSurfaceMuted = Color(0xFF362C27);
  static const Color nightElevated = Color(0xFF3E322B);
  static const Color nightInk = Color(0xFFF2E8D8);
  static const Color nightMuted = Color(0xFFBFB09D);
  static const Color nightOutline = Color(0xFF5C4D42);

  // --- Alias historiques (compatibilité) --------------------------------------
  /// Ancienne graine Material : désormais le rose poudré.
  static const Color seed = pink;

  /// Ancien accent secondaire : désormais le rose profond.
  static const Color accent = deepPink;

  static const Color lightBackground = paper;
  static const Color darkBackground = nightBackground;
  static const Color lightSurface = paperCard;
  static const Color darkSurface = nightSurface;
  static const Color lightSurfaceMuted = paperSecondary;
  static const Color darkSurfaceMuted = nightSurfaceMuted;

  /// Texte / icônes clairs posés sur les zones sombres (caméra, onboarding).
  static const Color onDark = paperCard;
}
