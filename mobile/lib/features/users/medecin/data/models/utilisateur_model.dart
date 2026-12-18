// ============================================================
// utilisateur_model.dart — Modèle partagé pour tous les rôles
// Compatible avec le backend Laravel HealthMonitor
// Routes : GET/POST/PATCH/DELETE /api/utilisateurs
// ============================================================

class UtilisateurModel {
  final String id;
  final String nom;
  final String prenom;
  final String email;
  final String? telephone;
  final String role;
  final String statut;
  final bool emailVerifie;
  final String? photoProfil;
  final DateTime? createdAt;
  final DateTime? derniereConnexionA;

  // Relations chargées selon le contexte
  final List<UtilisateurResume> medecins; // pour un patient
  final List<UtilisateurResume> patients; // pour un médecin
  final List<FamilleResume> famille; // proches d'un patient

  UtilisateurModel({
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
    this.derniereConnexionA,
    this.medecins = const [],
    this.patients = const [],
    this.famille = const [],
  });

  // ── Accesseurs ────────────────────────────────────────────────
  String get nomComplet => '$prenom $nom';
  String get initiales =>
      '${prenom.isNotEmpty ? prenom[0] : ''}${nom.isNotEmpty ? nom[0] : ''}'
          .toUpperCase();
  bool get estActif => statut == 'actif';
  bool get estSuspendu => statut == 'suspendu';
  bool get estInactif => statut == 'inactif';

  String get statutLabel {
    switch (statut) {
      case 'actif':
        return 'Actif';
      case 'inactif':
        return 'Inactif';
      case 'suspendu':
        return 'Suspendu';
      default:
        return statut;
    }
  }

  String get roleLabel {
    switch (role) {
      case 'admin':
        return 'Administrateur';
      case 'medecin':
        return 'Médecin';
      case 'patient':
        return 'Patient';
      case 'famille':
        return 'Proche / Famille';
      default:
        return role;
    }
  }

  // ── fromJson ─────────────────────────────────────────────────
  factory UtilisateurModel.fromJson(Map<String, dynamic> json) {
    List<UtilisateurResume> parseMedecins() {
      final raw = json['medecins'] as List<dynamic>? ?? [];
      return raw
          .map((e) => UtilisateurResume.fromJson(e as Map<String, dynamic>))
          .toList();
    }

    List<UtilisateurResume> parsePatients() {
      final raw = json['patients'] as List<dynamic>? ?? [];
      return raw
          .map((e) => UtilisateurResume.fromJson(e as Map<String, dynamic>))
          .toList();
    }

    List<FamilleResume> parseFamille() {
      final raw = json['famille'] as List<dynamic>? ?? [];
      return raw
          .map((e) => FamilleResume.fromJson(e as Map<String, dynamic>))
          .toList();
    }

    return UtilisateurModel(
      id: json['id']?.toString() ?? '',
      nom: json['nom']?.toString() ?? '',
      prenom: json['prenom']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      telephone: json['telephone']?.toString(),
      role: json['role']?.toString() ?? 'patient',
      statut: json['statut']?.toString() ?? 'inactif',
      emailVerifie:
          json['email_verifie'] == true ||
          json['email_verified_at'] != null ||
          json['email_verifie_a'] != null,
      photoProfil: json['photo_profil']?.toString(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      derniereConnexionA: json['derniere_connexion_a'] != null
          ? DateTime.tryParse(json['derniere_connexion_a'].toString())
          : null,
      medecins: parseMedecins(),
      patients: parsePatients(),
      famille: parseFamille(),
    );
  }

  // ── copyWith ──────────────────────────────────────────────────
  UtilisateurModel copyWith({
    String? statut,
    String? nom,
    String? prenom,
    String? email,
    String? telephone,
    List<UtilisateurResume>? medecins,
    List<UtilisateurResume>? patients,
    List<FamilleResume>? famille,
  }) {
    return UtilisateurModel(
      id: id,
      nom: nom ?? this.nom,
      prenom: prenom ?? this.prenom,
      email: email ?? this.email,
      telephone: telephone ?? this.telephone,
      role: role,
      statut: statut ?? this.statut,
      emailVerifie: emailVerifie,
      photoProfil: photoProfil,
      createdAt: createdAt,
      derniereConnexionA: derniereConnexionA,
      medecins: medecins ?? this.medecins,
      patients: patients ?? this.patients,
      famille: famille ?? this.famille,
    );
  }
}

// ── Résumé d'un utilisateur (dans les relations) ──────────────────────────────
class UtilisateurResume {
  final String id;
  final String nom;
  final String prenom;
  final String email;
  final String? telephone;
  final String role;
  final String statut;

  UtilisateurResume({
    required this.id,
    required this.nom,
    required this.prenom,
    required this.email,
    this.telephone,
    required this.role,
    required this.statut,
  });

  String get nomComplet => '$prenom $nom';
  String get initiales =>
      '${prenom.isNotEmpty ? prenom[0] : ''}${nom.isNotEmpty ? nom[0] : ''}'
          .toUpperCase();
  bool get estActif => statut == 'actif';

  factory UtilisateurResume.fromJson(Map<String, dynamic> json) =>
      UtilisateurResume(
        id: json['id']?.toString() ?? '',
        nom: json['nom']?.toString() ?? '',
        prenom: json['prenom']?.toString() ?? '',
        email: json['email']?.toString() ?? '',
        telephone: json['telephone']?.toString(),
        role: json['role']?.toString() ?? '',
        statut: json['statut']?.toString() ?? 'actif',
      );
}

// ── Résumé proche/famille avec lien de parenté ───────────────────────────────
class FamilleResume {
  final String id;
  final String nom;
  final String prenom;
  final String email;
  final String? telephone;
  final String statut;
  final String? lienParente; // parent, enfant, conjoint, fratrie, ami, autre

  FamilleResume({
    required this.id,
    required this.nom,
    required this.prenom,
    required this.email,
    this.telephone,
    required this.statut,
    this.lienParente,
  });

  String get nomComplet => '$prenom $nom';
  String get initiales =>
      '${prenom.isNotEmpty ? prenom[0] : ''}${nom.isNotEmpty ? nom[0] : ''}'
          .toUpperCase();
  bool get estActif => statut == 'actif';

  String get lienParenteLabel {
    switch (lienParente) {
      case 'parent':
        return 'Parent';
      case 'enfant':
        return 'Enfant';
      case 'conjoint':
        return 'Conjoint(e)';
      case 'fratrie':
        return 'Frère / Sœur';
      case 'ami':
        return 'Ami(e)';
      case 'autre':
        return 'Autre';
      default:
        return lienParente ?? '—';
    }
  }

  factory FamilleResume.fromJson(Map<String, dynamic> json) {
    // Le pivot Laravel peut être dans json['pivot'] ou à la racine
    final pivot = json['pivot'] as Map<String, dynamic>?;
    return FamilleResume(
      id: json['id']?.toString() ?? '',
      nom: json['nom']?.toString() ?? '',
      prenom: json['prenom']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      telephone: json['telephone']?.toString(),
      statut: json['statut']?.toString() ?? 'actif',
      lienParente:
          pivot?['lien_parente']?.toString() ??
          json['lien_parente']?.toString(),
    );
  }
}

// ── Requests ─────────────────────────────────────────────────────────────────

class CreerUtilisateurRequest {
  final String nom;
  final String prenom;
  final String email;
  final String motDePasse;
  final String? telephone;
  final String role;

  CreerUtilisateurRequest({
    required this.nom,
    required this.prenom,
    required this.email,
    required this.motDePasse,
    this.telephone,
    required this.role,
  });

  Map<String, dynamic> toJson() => {
    'nom': nom,
    'prenom': prenom,
    'email': email,
    'mot_de_passe': motDePasse,
    'mot_de_passe_confirmation': motDePasse,
    if (telephone != null && telephone!.isNotEmpty) 'telephone': telephone,
    'role': role,
  };
}

class MettreAJourUtilisateurRequest {
  final String? nom;
  final String? prenom;
  final String? email;
  final String? telephone;

  MettreAJourUtilisateurRequest({
    this.nom,
    this.prenom,
    this.email,
    this.telephone,
  });

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{};
    if (nom != null && nom!.isNotEmpty) data['nom'] = nom;
    if (prenom != null && prenom!.isNotEmpty) data['prenom'] = prenom;
    if (email != null && email!.isNotEmpty) data['email'] = email;
    if (telephone != null) data['telephone'] = telephone;
    return data;
  }
}

class AffectationMedecinRequest {
  final String medecinId;
  AffectationMedecinRequest({required this.medecinId});
  Map<String, dynamic> toJson() => {'medecin_id': medecinId};
}

class AffectationFamilleRequest {
  final String familleId;
  final String lienParente;

  AffectationFamilleRequest({
    required this.familleId,
    required this.lienParente,
  });

  Map<String, dynamic> toJson() => {
    'famille_id': familleId,
    'lien_parente': lienParente,
  };
}

// ── Filtres pour la liste ─────────────────────────────────────────────────────
class FiltresUtilisateurs {
  final String? role;
  final String? statut;
  final String? recherche;
  final int parPage;

  const FiltresUtilisateurs({
    this.role,
    this.statut,
    this.recherche,
    this.parPage = 50,
  });

  Map<String, dynamic> toQueryParams() {
    final params = <String, dynamic>{'par_page': parPage};
    if (role != null) params['role'] = role;
    if (statut != null) params['statut'] = statut;
    if (recherche != null && recherche!.isNotEmpty) {
      params['recherche'] = recherche;
    }
    return params;
  }
}

// ── Constantes liens de parenté ───────────────────────────────────────────────
const liensParente = [
  {'value': 'parent', 'label': 'Parent'},
  {'value': 'enfant', 'label': 'Enfant'},
  {'value': 'conjoint', 'label': 'Conjoint(e)'},
  {'value': 'fratrie', 'label': 'Frère / Sœur'},
  {'value': 'ami', 'label': 'Ami(e)'},
  {'value': 'autre', 'label': 'Autre'},
];
