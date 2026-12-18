class RequeteApiModel {
  final String id;
  final String methode;
  final String url;
  final int statutHttp;
  final int dureeMs;
  final String ipAdresse;
  final String utilisateurId;
  final String? payload;
  final String? reponse;
  final DateTime createdAt;

  RequeteApiModel({
    required this.id,
    required this.methode,
    required this.url,
    required this.statutHttp,
    required this.dureeMs,
    required this.ipAdresse,
    required this.utilisateurId,
    this.payload,
    this.reponse,
    required this.createdAt,
  });

  factory RequeteApiModel.fromJson(Map<String, dynamic> json) {
    return RequeteApiModel(
      id: json['id']?.toString() ?? '',
      methode: json['methode'] ?? '',
      url: json['url'] ?? '',
      statutHttp: json['statut_http'] is int
          ? json['statut_http']
          : int.tryParse(json['statut_http']?.toString() ?? '0') ?? 0,
      dureeMs: json['duree_ms'] is int
          ? json['duree_ms']
          : int.tryParse(json['duree_ms']?.toString() ?? '0') ?? 0,
      ipAdresse: json['ip_adresse'] ?? '',
      utilisateurId: json['utilisateur_id']?.toString() ?? '',
      payload: json['payload']?.toString(),
      reponse: json['reponse']?.toString(),
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'methode': methode,
      'url': url,
      'statut_http': statutHttp,
      'duree_ms': dureeMs,
      'ip_adresse': ipAdresse,
      'utilisateur_id': utilisateurId,
      'payload': payload,
      'reponse': reponse,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
