import 'package:flutter/material.dart';

import '../core/theme/app_spacing.dart';

/// Logo de ChassIA depuis `assets/images/logo_mark.png`.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 96});

  final double size;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return ClipRRect(
      borderRadius: AppRadius.lgAll,
      child: Image.asset(
        'assets/images/logo_mark.png',
        width: size,
        height: size,
        fit: BoxFit.contain,
        errorBuilder: (BuildContext context, Object error, StackTrace? stack) {
          return Icon(
            Icons.photo_camera_outlined,
            size: size * 0.6,
            color: scheme.primary,
          );
        },
      ),
    );
  }
}
