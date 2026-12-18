class AppValidators {
  /// Valide l'email
  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'L\'adresse email est obligatoire.';
    }
    final regex = RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
    if (!regex.hasMatch(value.trim())) {
      return 'L\'adresse email n\'est pas valide.';
    }
    return null;
  }

  /// Valide le mot de passe (connexion — simple check)
  static String? password(String? value) {
    if (value == null || value.isEmpty) {
      return 'Le mot de passe est obligatoire.';
    }
    return null;
  }

  /// Valide le mot de passe fort (inscription)
  static String? strongPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Le mot de passe est obligatoire.';
    }
    if (value.length < 8) {
      return 'Le mot de passe doit contenir au moins 8 caractères.';
    }
    if (!value.contains(RegExp(r'[A-Z]'))) {
      return 'Le mot de passe doit contenir au moins une majuscule.';
    }
    if (!value.contains(RegExp(r'[a-z]'))) {
      return 'Le mot de passe doit contenir au moins une minuscule.';
    }
    if (!value.contains(RegExp(r'[0-9]'))) {
      return 'Le mot de passe doit contenir au moins un chiffre.';
    }
    if (!value.contains(RegExp(r'[!@#\$%^&*(),.?":{}|<>]'))) {
      return 'Le mot de passe doit contenir au moins un caractère spécial.';
    }
    return null;
  }

  /// Valide la confirmation du mot de passe
  static String? Function(String?) confirmPassword(String? password) {
    return (String? value) {
      if (value == null || value.isEmpty) {
        return 'La confirmation du mot de passe est obligatoire.';
      }
      if (value != password) {
        return 'Les mots de passe ne correspondent pas.';
      }
      return null;
    };
  }

  /// Valide le prénom
  static String? firstName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Le prénom est obligatoire.';
    }
    if (value.trim().length < 2) {
      return 'Le prénom doit contenir au moins 2 caractères.';
    }
    if (value.trim().length > 100) {
      return 'Le prénom ne peut pas dépasser 100 caractères.';
    }
    return null;
  }

  /// Valide le nom
  static String? lastName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Le nom est obligatoire.';
    }
    if (value.trim().length < 2) {
      return 'Le nom doit contenir au moins 2 caractères.';
    }
    if (value.trim().length > 100) {
      return 'Le nom ne peut pas dépasser 100 caractères.';
    }
    return null;
  }

  /// Valide le téléphone (optionnel)
  static String? phone(String? value) {
    if (value == null || value.trim().isEmpty) return null; // optionnel
    if (value.trim().length > 20) {
      return 'Le numéro de téléphone ne peut pas dépasser 20 caractères.';
    }
    return null;
  }
}
