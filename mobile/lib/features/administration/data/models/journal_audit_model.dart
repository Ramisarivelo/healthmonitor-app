class JournalAuditModel {
  final String id;
  final String action;
  final String modeleType;
  final String modeleId;
  final Map<String, dynamic>? anciennesValeurs;
  final Map<String, dynamic>? nouvellesValeurs;
  final String utilisateurId;
  final String ipAdresse;
  final DateTime createdAt;

  JournalAuditModel({
    required this.id,
    required this.action,
    required this.modeleType,
    required this.modeleId,
    this.anciennesValeurs,
    this.nouvellesValeurs,
    required this.utilisateurId,
    required this.ipAdresse,
    required this.createdAt,
  });

  factory JournalAuditModel.fromJson(Map<String, dynamic> json) {
    return JournalAuditModel(
      id: json['id']?.toString() ?? '',
      action: json['action'] ?? '',
      modeleType: json['modele_type'] ?? '',
      modeleId: json['modele_id']?.toString() ?? '',
      anciennesValeurs: json['anciennes_valeurs'] is Map
          ? Map<String, dynamic>.from(json['anciennes_valeurs'])
          : null,
      nouvellesValeurs: json['nouvelles_valeurs'] is Map
          ? Map<String, dynamic>.from(json['nouvelles_valeurs'])
          : null,
      utilisateurId: json['utilisateur_id']?.toString() ?? '',
      ipAdresse: json['ip_adresse'] ?? '',
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'action': action,
      'modele_type': modeleType,
      'modele_id': modeleId,
      'anciennes_valeurs': anciennesValeurs,
      'nouvelles_valeurs': nouvellesValeurs,
      'utilisateur_id': utilisateurId,
      'ip_adresse': ipAdresse,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
