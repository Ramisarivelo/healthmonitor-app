// lib/features/auth/data/models/user_model.dart
//
// CORRECTIF I-05 : Normalisation du rôle en minuscules à la désérialisation.
// L'API peut retourner "ADMIN", "Admin" ou "admin" selon la source.
// Sans normalisation, le switch de navigation dans main.dart échoue
// (comparaison sensible à la casse) et toutes les vérifications de rôle
// dispersées dans l'application peuvent produire des comportements incohérents.
//
// CORRECTIF I-03 : Le champ photoProfil est stocké tel quel depuis l'API.
// Pour afficher l'image dans NetworkImage, le backend doit retourner
// une URL absolue (voir AuthentificationController corrigé).

class UserModel {
  final String id;
  final String nom;
  final String prenom;
  final String email;
  final String? telephone;

  /// Toujours en minuscules (normalisé dans fromJson).
  final String role;

  final String statut;
  final bool emailVerifie;
  final String? photoProfil;
  final DateTime? createdAt;

  UserModel({
    required this.id,
    required this.nom,
    required this.prenom,
    required this.email,
    this.telephone,
    required this.role,
    required this.statut,
    required this.emailVerifie,
    this.photoProfil,
    this.createdAt,
  });

  String get nomComplet => '$prenom $nom';

  String get roleLabel {
    switch (role) {
      case 'admin':
        return 'Administrateur';
      case 'medecin':
        return 'Médecin';
      case 'patient':
        return 'Patient';
      case 'famille':
        return 'Famille';
      default:
        return role;
    }
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id']?.toString() ?? '',
      nom: json['nom']?.toString() ?? '',
      prenom: json['prenom']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      telephone: json['telephone']?.toString(),

      // CORRECTIF I-05 : toLowerCase() garanti à la désérialisation.
      // 'ADMIN' → 'admin', 'Medecin' → 'medecin', etc.
      role: (json['role']?.toString() ?? 'patient').toLowerCase(),

      statut: json['statut']?.toString() ?? 'actif',
      emailVerifie:
          json['email_verifie'] == true || json['email_verified_at'] != null,

      // CORRECTIF I-03 : photoProfil est une URL absolue retournée
      // par le backend (asset('storage/...')). Utilisable directement
      // dans NetworkImage() sans transformation supplémentaire.
      photoProfil: json['photo_profil']?.toString(),

      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nom': nom,
      'prenom': prenom,
      'email': email,
      'telephone': telephone,
      'role': role,
      'statut': statut,
      'email_verifie': emailVerifie,
      'photo_profil': photoProfil,
    };
  }

  UserModel copyWith({
    String? id,
    String? nom,
    String? prenom,
    String? email,
    String? telephone,
    String? role,
    String? statut,
    bool? emailVerifie,
    String? photoProfil,
    DateTime? createdAt,
  }) {
    return UserModel(
      id: id ?? this.id,
      nom: nom ?? this.nom,
      prenom: prenom ?? this.prenom,
      email: email ?? this.email,
      telephone: telephone ?? this.telephone,
      role: role?.toLowerCase() ?? this.role,
      statut: statut ?? this.statut,
      emailVerifie: emailVerifie ?? this.emailVerifie,
      photoProfil: photoProfil ?? this.photoProfil,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// AuthResponse
// ─────────────────────────────────────────────────────────────────────────────

class AuthResponse {
  final String token;
  final String typeToken;
  final UserModel utilisateur;

  AuthResponse({
    required this.token,
    required this.typeToken,
    required this.utilisateur,
  });

  /// CORRECTIF I-01 : Lecture depuis la clé 'donnees' (convention backend FR).
  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    // Le backend retourne { "succes": true, "donnees": { "token": ..., "utilisateur": ... } }
    final donnees = json['donnees'] as Map<String, dynamic>? ?? json;
    return AuthResponse(
      token: donnees['token']?.toString() ?? '',
      typeToken: donnees['type_token']?.toString() ?? 'Bearer',
      utilisateur: UserModel.fromJson(
        donnees['utilisateur'] as Map<String, dynamic>? ?? {},
      ),
    );
  }
}
