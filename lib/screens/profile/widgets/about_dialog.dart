import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../models/model_info.dart';
import '../../../widgets/app_logo.dart';
import '../../../widgets/loading_skeleton.dart';

/// Ouvre la boîte de dialogue « À propos ».
///
/// Le dialogue est purement présentationnel : les [ModelInfo] sont chargées
/// par l'écran appelant (via `ApiService`), jamais ici.
Future<void> showAboutAppDialog(
  BuildContext context, {
  ModelInfo? info,
  String? error,
  VoidCallback? onRetry,
}) {
  return showDialog<void>(
    context: context,
    builder: (BuildContext context) =>
        AboutAppDialog(info: info, error: error, onRetry: onRetry),
  );
}

/// Informations sur l'application et sur le modèle IA exécuté côté serveur.
class AboutAppDialog extends StatelessWidget {
  const AboutAppDialog({super.key, this.info, this.error, this.onRetry});

  static const String _appVersion = '1.0.0';

  final ModelInfo? info;
  final String? error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    Widget modelSection;
    if (info != null) {
      modelSection = _ModelDetails(info: info!);
    } else if (error != null) {
      modelSection = _ModelError(message: error!, onRetry: onRetry);
    } else {
      modelSection = const LoadingSkeleton(lines: 4);
    }

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xl,
      ),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: AppRadius.lgAll),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  const AppLogo(size: 48),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text('ChassIA', style: theme.textTheme.titleLarge),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          'Version $_appVersion',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              const Divider(),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Modèle d’intelligence artificielle',
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.sm),
              modelSection,
              const SizedBox(height: AppSpacing.lg),
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: AppRadius.mdAll,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Icon(
                      Icons.dns_outlined,
                      size: 20,
                      color: scheme.onPrimaryContainer,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'IA côté serveur',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: scheme.onPrimaryContainer,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xxs),
                          Text(
                            'Aucune inférence n’est exécutée sur le téléphone. '
                            'L’application envoie la photo, le serveur la '
                            'classifie et attribue les points.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: scheme.onPrimaryContainer,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Fermer'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModelDetails extends StatelessWidget {
  const _ModelDetails({required this.info});

  final ModelInfo info;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _InfoRow(label: 'Modèle', value: info.displayName),
        if (info.modelId.isNotEmpty)
          _InfoRow(label: 'Identifiant', value: info.modelId),
        _InfoRow(
          label: 'Classes reconnues',
          value: Formatters.number(info.classCount),
        ),
        _InfoRow(
          label: 'Source',
          value: info.dataset.isNotEmpty ? info.dataset : 'Non communiquée',
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(value, style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}

class _ModelError extends StatelessWidget {
  const _ModelError({required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: AppRadius.mdAll,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            Icons.cloud_off_outlined,
            size: 20,
            color: scheme.onErrorContainer,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  message,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onErrorContainer,
                  ),
                ),
                if (onRetry != null) ...<Widget>[
                  const SizedBox(height: AppSpacing.xs),
                  TextButton(
                    onPressed: onRetry,
                    style: TextButton.styleFrom(
                      foregroundColor: scheme.onErrorContainer,
                      padding: EdgeInsets.zero,
                    ),
                    child: const Text('Réessayer'),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
