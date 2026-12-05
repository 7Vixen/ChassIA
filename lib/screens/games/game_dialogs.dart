import 'package:flutter/material.dart';

/// Demande confirmation avant d'abandonner la manche en cours.
Future<bool?> showAbandonGameDialog(BuildContext context) {
  return showDialog<bool>(
    context: context,
    builder: (BuildContext dialogContext) {
      return AlertDialog(
        title: const Text('Abandonner la partie ?'),
        content: const Text(
          'La manche sera perdue et aucun point ne sera attribué. '
          'La cible et le chrono expirent côté serveur.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Continuer'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Abandonner'),
          ),
        ],
      );
    },
  );
}

/// Demande confirmation avant de changer d'objet cible.
Future<bool?> showSkipTargetDialog(
  BuildContext context, {
  required int penalty,
  required int remainingSkips,
}) {
  return showDialog<bool>(
    context: context,
    builder: (BuildContext dialogContext) {
      return AlertDialog(
        title: const Text('Changer d’objet ?'),
        content: Text(
          'Un nouvel objet aléatoire sera tiré. Cette action retire '
          '$penalty points et il te restera '
          '${remainingSkips - 1} changement(s).',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Changer'),
          ),
        ],
      );
    },
  );
}
