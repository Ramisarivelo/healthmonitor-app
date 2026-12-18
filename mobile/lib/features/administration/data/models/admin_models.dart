class Utilisateur {
  final String id;
  final String nom;
  final String prenom;
  final String email;
  final String role;
  final String statut;

  Utilisateur({
    required this.id,
    required this.nom,
    required this.prenom,
    required this.email,
    required this.role,
    required this.statut,
  });

  factory Utilisateur.fromJson(Map<String, dynamic> json) => Utilisateur(
    id: json['id'] ?? '',
    nom: json['nom'] ?? '',
    prenom: json['prenom'] ?? '',
    email: json['email'] ?? '',
    role: json['role'] ?? '',
    statut: json['statut'] ?? '',
  );
}

class JournalSysteme {
  final String id;
  final String action;
  final String? details;
  final String? ip;

  JournalSysteme({
    required this.id,
    required this.action,
    this.details,
    this.ip,
  });
}

class RequeteApi {
  final String id;
  final String endpoint;
  final int codeReponse;
  final double dureeMs;

  RequeteApi({
    required this.id,
    required this.endpoint,
    required this.codeReponse,
    required this.dureeMs,
  });
}
