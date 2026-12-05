import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../widgets/app_button.dart';

/// États d'accès à la caméra gérés par l'écran de jeu.
enum CameraGateStatus {
  checking,
  ready,
  denied,
  permanentlyDenied,
  unavailable,
  failure,
}

/// Panneau affiché à la place de la caméra selon l'état de la permission.
class CameraPermissionView extends StatelessWidget {
  const CameraPermissionView({
    super.key,
    required this.status,
    this.message,
    this.onRequest,
    this.onOpenSettings,
    this.onRetry,
  });

  final CameraGateStatus status;
  final String? message;
  final VoidCallback? onRequest;
  final VoidCallback? onOpenSettings;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    if (status == CameraGateStatus.ready) {
      return const SizedBox.shrink();
    }

    if (status == CameraGateStatus.checking) {
      return Center(
        child: SingleChildScrollView(
          padding: AppSpacing.screenPadding,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              CircularProgressIndicator(color: scheme.primary),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Préparation de la caméra…',
                style: theme.textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Vérification de l’autorisation et du capteur.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    final _PermissionCopy copy = _copyFor(status);
    final bool isBlocked =
        status == CameraGateStatus.permanentlyDenied ||
        status == CameraGateStatus.unavailable;

    return Center(
      child: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: isBlocked
                    ? scheme.errorContainer
                    : scheme.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(
                copy.icon,
                size: 36,
                color: isBlocked
                    ? scheme.onErrorContainer
                    : scheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              copy.title,
              style: theme.textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              message?.trim().isNotEmpty == true ? message! : copy.message,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.lg),
            if (status == CameraGateStatus.denied) ...<Widget>[
              AppButton(
                label: 'Autoriser la caméra',
                icon: Icons.photo_camera_rounded,
                onPressed: onRequest,
              ),
              const SizedBox(height: AppSpacing.sm),
              AppButton(
                label: 'Vérifier à nouveau',
                icon: Icons.refresh_rounded,
                onPressed: onRetry,
                variant: AppButtonVariant.secondary,
              ),
            ],
            if (status == CameraGateStatus.permanentlyDenied) ...<Widget>[
              AppButton(
                label: 'Ouvrir les paramètres',
                icon: Icons.settings_rounded,
                onPressed: onOpenSettings,
              ),
              const SizedBox(height: AppSpacing.sm),
              AppButton(
                label: 'Vérifier à nouveau',
                icon: Icons.refresh_rounded,
                onPressed: onRetry,
                variant: AppButtonVariant.secondary,
              ),
            ],
            if (status == CameraGateStatus.unavailable)
              AppButton(
                label: 'Vérifier à nouveau',
                icon: Icons.refresh_rounded,
                onPressed: onRetry,
                variant: AppButtonVariant.secondary,
              ),
            if (status == CameraGateStatus.failure)
              AppButton(
                label: 'Réessayer',
                icon: Icons.refresh_rounded,
                onPressed: onRetry,
              ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Aucune photo n’est lue depuis la galerie : seule la caméra '
              'est utilisée.',
              style: theme.textTheme.labelMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 250.ms).slideY(begin: 0.03, end: 0);
  }

  _PermissionCopy _copyFor(CameraGateStatus status) {
    return switch (status) {
      CameraGateStatus.denied => const _PermissionCopy(
        icon: Icons.no_photography_outlined,
        title: 'Accès caméra nécessaire',
        message:
            'ChassIA a besoin de la caméra pour photographier l’objet '
            'demandé. Autorise l’accès pour commencer la chasse.',
      ),
      CameraGateStatus.permanentlyDenied => const _PermissionCopy(
        icon: Icons.lock_outline_rounded,
        title: 'Caméra bloquée',
        message:
            'L’autorisation a été refusée définitivement. Ouvre les '
            'paramètres de l’application, autorise la caméra, puis reviens '
            'dans ChassIA.',
      ),
      CameraGateStatus.unavailable => const _PermissionCopy(
        icon: Icons.phonelink_erase_rounded,
        title: 'Aucune caméra détectée',
        message:
            'Cet appareil ne signale aucune caméra utilisable. Essaie sur un '
            'téléphone Android équipé d’un capteur photo.',
      ),
      CameraGateStatus.failure => const _PermissionCopy(
        icon: Icons.warning_amber_rounded,
        title: 'Caméra indisponible',
        message:
            'La caméra n’a pas pu démarrer. Ferme les autres applications '
            'qui l’utilisent, puis réessaie.',
      ),
      CameraGateStatus.checking => const _PermissionCopy(
        icon: Icons.photo_camera_outlined,
        title: 'Préparation de la caméra',
        message: 'Vérification de l’autorisation et du capteur.',
      ),
      CameraGateStatus.ready => const _PermissionCopy(
        icon: Icons.photo_camera_outlined,
        title: 'Caméra prête',
        message: '',
      ),
    };
  }
}

class _PermissionCopy {
  const _PermissionCopy({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;
}
