import 'package:flutter/material.dart';

import '../core/theme/app_spacing.dart';

/// Logo de ChassIA (sceau « loupe & feuille ») depuis `assets/images/logo_mark.png`.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 96});

  final double size;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: AppShadows.soft,
      ),
      child: Image.asset(
        'assets/images/logo_mark.png',
        width: size,
        height: size,
        fit: BoxFit.contain,
        errorBuilder: (BuildContext context, Object error, StackTrace? stack) {
          return Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              shape: BoxShape.circle,
              border: Border.all(color: scheme.secondary, width: 2),
            ),
            child: Icon(
              Icons.local_florist_outlined,
              size: size * 0.5,
              color: scheme.tertiary,
            ),
          );
        },
      ),
    );
  }
}
