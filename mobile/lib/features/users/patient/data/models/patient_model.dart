class PatientModel {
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
  final String? familleId;

  PatientModel({
    required this.id,
    required this.nom,
    required this.prenom,
    required this.email,
    this.telephone,
    this.role = 'patient',
    required this.statut,
    required this.emailVerifie,
    this.photoProfil,
    this.createdAt,
    this.familleId,
  });

  String get nomComplet => '$prenom $nom';

  bool get estActif => statut == 'actif';

  factory PatientModel.fromJson(Map<String, dynamic> json) {
    return PatientModel(
      id: json['id']?.toString() ?? '',
      nom: json['nom']?.toString() ?? '',
      prenom: json['prenom']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      telephone: json['telephone']?.toString(),
      role: json['role']?.toString() ?? 'patient',
      statut: json['statut']?.toString() ?? 'actif',
      emailVerifie:
          json['email_verifie'] == true ||
          json['email_verified_at'] != null ||
          json['email_verifie_a'] != null,
      photoProfil: json['photo_profil']?.toString(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      familleId: json['famille_id']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'nom': nom,
    'prenom': prenom,
    'email': email,
    if (telephone != null && telephone!.isNotEmpty) 'telephone': telephone,
    'role': 'patient',
    'statut': statut,
    if (familleId != null) 'famille_id': familleId,
  };
}

class CreatePatientRequest {
  final String nom;
  final String prenom;
  final String email;
  final String motDePasse;
  final String motDePasseConfirmation;
  final String? telephone;

  CreatePatientRequest({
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
    'role': 'patient',
  };
}

class UpdatePatientRequest {
  final String? nom;
  final String? prenom;
  final String? email;
  final String? telephone;

  UpdatePatientRequest({this.nom, this.prenom, this.email, this.telephone});

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {};
    if (nom != null && nom!.isNotEmpty) data['nom'] = nom;
    if (prenom != null && prenom!.isNotEmpty) data['prenom'] = prenom;
    if (email != null && email!.isNotEmpty) data['email'] = email;
    if (telephone != null) data['telephone'] = telephone;
    return data;
  }
}
