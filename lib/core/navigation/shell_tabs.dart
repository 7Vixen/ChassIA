import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

/// Contrôleur de l'onglet actif de la coquille principale.
///
/// Partagé via `Provider` afin que les écrans poussés au-dessus du shell
/// (notamment l'écran de résultat) puissent choisir l'onglet à afficher au
/// retour, sans dépendre de `popUntil`.
class ShellTabs extends ValueNotifier<int> {
  ShellTabs([super.value = home]);

  static const int home = 0;
  static const int games = 1;
  static const int leaderboard = 2;
  static const int profile = 3;
  static const int count = 4;

  void select(int index) {
    if (index < 0 || index >= count || index == value) return;
    value = index;
  }

  void showHome() => select(home);

  void showGames() => select(games);

  /// Contrôleur partagé s'il est fourni par l'application, sinon `null`.
  ///
  /// Permet aux widgets de rester utilisables dans des tests isolés qui ne
  /// fournissent pas de [ShellTabs].
  static ShellTabs? maybeOf(BuildContext context) {
    try {
      return Provider.of<ShellTabs>(context, listen: false);
    } on ProviderNotFoundException {
      return null;
    }
  }
}
