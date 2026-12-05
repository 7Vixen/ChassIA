import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../models/validation_result.dart';
import 'game_failure_panel.dart';

/// Positionne le panneau d'échec au bas de la zone caméra.
class GameFailureOverlay extends StatelessWidget {
  const GameFailureOverlay({
    super.key,
    required this.validation,
    required this.message,
    required this.canRetry,
    required this.onRetry,
    required this.onClose,
  });

  final ValidationResult? validation;
  final String? message;
  final bool canRetry;
  final VoidCallback onRetry;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        return Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: math.max(
                  96.0,
                  constraints.maxHeight - AppSpacing.md,
                ),
              ),
              child: GameFailurePanel(
                validation: validation,
                message: message,
                canRetry: canRetry,
                onRetry: onRetry,
                onClose: onClose,
              ),
            ),
          ),
        );
      },
    );
  }
}
