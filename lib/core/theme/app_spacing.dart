import 'package:flutter/material.dart';

/// Grille d'espacement de 8 px du design system (base 4 px pour le détail).
abstract final class AppSpacing {
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;

  /// Marge horizontale standard des écrans.
  static const double screenHorizontal = md;

  /// Marge verticale standard des écrans.
  static const double screenVertical = lg;

  /// Padding complet d'un écran.
  static const EdgeInsets screenPadding = EdgeInsets.symmetric(
    horizontal: screenHorizontal,
    vertical: screenVertical,
  );

  /// Espace entre deux sections.
  static const SizedBox gapSm = SizedBox(height: sm);
  static const SizedBox gapMd = SizedBox(height: md);
  static const SizedBox gapLg = SizedBox(height: lg);
  static const SizedBox gapXl = SizedBox(height: xl);
}

/// Rayons d'arrondi du design system (feuilles de papier et étiquettes).
abstract final class AppRadius {
  static const double sm = 8;
  static const double md = 16;
  static const double card = 20;
  static const double lg = 24;
  static const double xl = 32;
  static const double pill = 999;

  static BorderRadius get smAll => BorderRadius.circular(sm);
  static BorderRadius get mdAll => BorderRadius.circular(md);
  static BorderRadius get cardAll => BorderRadius.circular(card);
  static BorderRadius get lgAll => BorderRadius.circular(lg);
  static BorderRadius get xlAll => BorderRadius.circular(xl);
  static BorderRadius get pillAll => BorderRadius.circular(pill);
}

/// Ombres douces et chaudes du design system (jamais de noir dur en clair).
abstract final class AppShadows {
  /// 0 3px 10px rgba(73,59,50,0.08)
  static const List<BoxShadow> soft = <BoxShadow>[
    BoxShadow(color: Color(0x14493B32), blurRadius: 10, offset: Offset(0, 3)),
  ];

  /// 0 5px 15px rgba(73,59,50,0.12)
  static const List<BoxShadow> medium = <BoxShadow>[
    BoxShadow(color: Color(0x1F493B32), blurRadius: 15, offset: Offset(0, 5)),
  ];

  static const List<BoxShadow> softDark = <BoxShadow>[
    BoxShadow(color: Color(0x45000000), blurRadius: 12, offset: Offset(0, 4)),
  ];

  static const List<BoxShadow> mediumDark = <BoxShadow>[
    BoxShadow(color: Color(0x59000000), blurRadius: 18, offset: Offset(0, 6)),
  ];

  static List<BoxShadow> card(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark ? softDark : soft;
  }

  static List<BoxShadow> lifted(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? mediumDark
        : medium;
  }
}
