/// Validateurs de formulaires, messages en français.
abstract final class Validators {
  static final RegExp _emailPattern = RegExp(r'^[\w.+-]+@[\w-]+(\.[\w-]+)+$');
  static final RegExp _usernamePattern = RegExp(r'^[a-zA-Z0-9._-]{3,24}$');

  /// Renvoie `null` si la valeur est valide.
  static String? email(String? value) {
    final String email = (value ?? '').trim();
    if (email.isEmpty) {
      return 'L’adresse email est obligatoire.';
    }
    if (!_emailPattern.hasMatch(email)) {
      return 'Adresse email invalide.';
    }
    return null;
  }

  /// Mot de passe : 6 caractères minimum.
  static String? password(String? value) {
    final String password = value ?? '';
    if (password.isEmpty) {
      return 'Le mot de passe est obligatoire.';
    }
    if (password.length < 6) {
      return 'Le mot de passe doit contenir au moins 6 caractères.';
    }
    return null;
  }

  /// Pseudo : 3 à 24 caractères, lettres, chiffres, `.`, `_`, `-`.
  static String? username(String? value) {
    final String username = (value ?? '').trim();
    if (username.isEmpty) {
      return 'Le pseudo est obligatoire.';
    }
    if (username.length < 3) {
      return 'Le pseudo doit contenir au moins 3 caractères.';
    }
    if (!_usernamePattern.hasMatch(username)) {
      return 'Le pseudo ne peut contenir que lettres, chiffres, « . », « _ » et « - ».';
    }
    return null;
  }

  /// Confirmation du mot de passe.
  static String? confirmPassword(String? value, String? original) {
    final String confirmation = value ?? '';
    if (confirmation.isEmpty) {
      return 'Veuillez confirmer le mot de passe.';
    }
    if (confirmation != original) {
      return 'Les mots de passe ne correspondent pas.';
    }
    return null;
  }

  /// Champ obligatoire générique.
  static String? required(String? value, {String label = 'Ce champ'}) {
    if ((value ?? '').trim().isEmpty) {
      return '$label est obligatoire.';
    }
    return null;
  }

  /// Code ami : 4 à 12 caractères alphanumériques.
  static String? friendCode(String? value) {
    final String code = (value ?? '').trim();
    if (code.isEmpty) {
      return 'Le code ami est obligatoire.';
    }
    if (code.length < 4 || code.length > 12) {
      return 'Code ami invalide (4 à 12 caractères).';
    }
    if (!RegExp(r'^[a-zA-Z0-9]+$').hasMatch(code)) {
      return 'Le code ami ne contient que des lettres et des chiffres.';
    }
    return null;
  }
}
