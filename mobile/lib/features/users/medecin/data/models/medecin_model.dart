class MedecinModel {
  final String id;
  final String nom;
  final String prenom;
  final String email;
  final String? telephone;
  final String role;
  final String statut;
  final bool emailVerifie;
  final String? photoProfil;
  final String? specialite;
  final DateTime? createdAt;
  final List<PatientResume> patients;

  MedecinModel({
    required this.id,
    required this.nom,
    required this.prenom,
    required this.email,
    this.telephone,
    this.role = 'medecin',
    required this.statut,
    required this.emailVerifie,
    this.photoProfil,
    this.specialite,
    this.createdAt,
    this.patients = const [],
  });

  String get nomComplet => '$prenom $nom';

  bool get estActif => statut == 'actif';

  factory MedecinModel.fromJson(Map<String, dynamic> json) {
    final patientsData = json['patients'] as List<dynamic>? ?? [];
    return MedecinModel(
      id: json['id']?.toString() ?? '',
      nom: json['nom']?.toString() ?? '',
      prenom: json['prenom']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      telephone: json['telephone']?.toString(),
      role: json['role']?.toString() ?? 'medecin',
      statut: json['statut']?.toString() ?? 'actif',
      emailVerifie:
          json['email_verifie'] == true ||
          json['email_verified_at'] != null ||
          json['email_verifie_a'] != null,
      photoProfil: json['photo_profil']?.toString(),
      specialite: json['specialite']?.toString(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      patients: patientsData
          .map((p) => PatientResume.fromJson(p as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
    'nom': nom,
    'prenom': prenom,
    'email': email,
    if (telephone != null && telephone!.isNotEmpty) 'telephone': telephone,
    'role': 'medecin',
    'statut': statut,
    if (specialite != null) 'specialite': specialite,
  };
}

class PatientResume {
  final String id;
  final String nom;
  final String prenom;
  final String email;

  PatientResume({
    required this.id,
    required this.nom,
    required this.prenom,
    required this.email,
  });

  String get nomComplet => '$prenom $nom';

  factory PatientResume.fromJson(Map<String, dynamic> json) => PatientResume(
    id: json['id']?.toString() ?? '',
    nom: json['nom']?.toString() ?? '',
    prenom: json['prenom']?.toString() ?? '',
    email: json['email']?.toString() ?? '',
  );
}

class CreateMedecinRequest {
  final String nom;
  final String prenom;
  final String email;
  final String motDePasse;
  final String motDePasseConfirmation;
  final String? telephone;

  CreateMedecinRequest({
    required this.nom,
    required this.prenom,
    required this.email,
    required this.motDePasse,
    required this.motDePasseConfirmation,
    this.telephone,
  });

  Map<String, dynamic> toJson() => {
    'nom': nom,
    'prenom': prenom,
    'email': email,
    'mot_de_passe': motDePasse,
    'mot_de_passe_confirmation': motDePasseConfirmation,
    if (telephone != null && telephone!.isNotEmpty) 'telephone': telephone,
    'role': 'medecin',
  };
}

class UpdateMedecinRequest {
  final String? nom;
  final String? prenom;
  final String? email;
  final String? telephone;

  UpdateMedecinRequest({this.nom, this.prenom, this.email, this.telephone});

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {};
    if (nom != null && nom!.isNotEmpty) data['nom'] = nom;
    if (prenom != null && prenom!.isNotEmpty) data['prenom'] = prenom;
    if (email != null && email!.isNotEmpty) data['email'] = email;
    if (telephone != null) data['telephone'] = telephone;
    return data;
  }
}
