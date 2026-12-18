class JournalSystemeModel {
  final String id;
  final String categorie;
  final String message;
  final String niveauSeverite;
  final String ipAdresse;
  final String userAgent;
  final String utilisateurId;
  final DateTime createdAt;

  JournalSystemeModel({
    required this.id,
    required this.categorie,
    required this.message,
    required this.niveauSeverite,
    required this.ipAdresse,
    required this.userAgent,
    required this.utilisateurId,
    required this.createdAt,
  });

  factory JournalSystemeModel.fromJson(Map<String, dynamic> json) {
    return JournalSystemeModel(
      id: json['id']?.toString() ?? '',
      categorie: json['categorie'] ?? '',
      message: json['message'] ?? '',
      niveauSeverite: json['niveau_severite'] ?? '',
      ipAdresse: json['ip_adresse'] ?? '',
      userAgent: json['user_agent'] ?? '',
      utilisateurId: json['utilisateur_id']?.toString() ?? '',
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'categorie': categorie,
      'message': message,
      'niveau_severite': niveauSeverite,
      'ip_adresse': ipAdresse,
      'user_agent': userAgent,
      'utilisateur_id': utilisateurId,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
