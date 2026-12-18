import '../../domain/entities/recommandation_entity.dart';

class RecommandationModel extends RecommandationEntity {
  const RecommandationModel({
    required super.id,
    required super.patientId,
    required super.medecinId,
    required super.titre,
    required super.description,
    required super.type,
    required super.priorite,
    required super.statut,
    super.dateRecommandation,
    super.dateEcheance,
    super.joursRestants,
    super.estExpiree,
    super.notes,
    super.motifRefus,
    super.vueA,
    super.accepteeA,
    super.refuseeA,
    super.realiseeA,
    super.medecin,
    super.patient,
    required super.createdAt,
    required super.updatedAt,
  });

  factory RecommandationModel.fromJson(Map<String, dynamic> json) {
    return RecommandationModel(
      id: json['id']?.toString() ?? '',
      patientId: json['patient_id']?.toString() ?? '',
      medecinId: json['medecin_id']?.toString() ?? '',
      titre: json['titre']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      type: _extractString(json['type'], 'type'),
      priorite: _extractString(json['priorite'], 'priorite'),
      statut: _extractString(json['statut'], 'statut'),
      dateRecommandation: json['date_recommandation'] != null
          ? DateTime.tryParse(json['date_recommandation'].toString())
          : null,
      dateEcheance: json['date_echeance'] != null
          ? DateTime.tryParse(json['date_echeance'].toString())
          : null,
      joursRestants: json['jours_restants'] as int?,
      estExpiree: json['est_expiree'] == true,
      notes: json['notes']?.toString(),
      motifRefus: json['motif_refus']?.toString(),
      vueA: json['vue_a'] != null
          ? DateTime.tryParse(json['vue_a'].toString())
          : null,
      accepteeA: json['acceptee_a'] != null
          ? DateTime.tryParse(json['acceptee_a'].toString())
          : null,
      refuseeA: json['refusee_a'] != null
          ? DateTime.tryParse(json['refusee_a'].toString())
          : null,
      realiseeA: json['realisee_a'] != null
          ? DateTime.tryParse(json['realisee_a'].toString())
          : null,
      medecin: json['medecin'] != null
          ? UtilisateurMini.fromJson(json['medecin'] as Map<String, dynamic>)
          : null,
      patient: json['patient'] != null
          ? UtilisateurMini.fromJson(json['patient'] as Map<String, dynamic>)
          : null,
      createdAt: json['creee_a'] != null
          ? DateTime.parse(json['creee_a'].toString())
          : DateTime.now(),
      updatedAt: json['modifiee_a'] != null
          ? DateTime.parse(json['modifiee_a'].toString())
          : DateTime.now(),
    );
  }

  static String _extractString(dynamic value, String key) {
    if (value == null) return '';
    if (value is Map) {
      return value['valeur']?.toString() ?? value['libelle']?.toString() ?? '';
    }
    return value.toString();
  }

  // ✅ AJOUT DE @override
  @override
  Map<String, dynamic> toJson() => {
    'patient_id': patientId,
    'titre': titre,
    'description': description,
    if (type.isNotEmpty) 'type': type,
    if (priorite.isNotEmpty) 'priorite': priorite,
    if (dateRecommandation != null)
      'date_recommandation': dateRecommandation!.toIso8601String().split(
        'T',
      )[0],
    if (dateEcheance != null)
      'date_echeance': dateEcheance!.toIso8601String().split('T')[0],
    if (notes != null && notes!.isNotEmpty) 'notes': notes,
  };

  factory RecommandationModel.fromEntity(RecommandationEntity entity) {
    return RecommandationModel(
      id: entity.id,
      patientId: entity.patientId,
      medecinId: entity.medecinId,
      titre: entity.titre,
      description: entity.description,
      type: entity.type,
      priorite: entity.priorite,
      statut: entity.statut,
      dateRecommandation: entity.dateRecommandation,
      dateEcheance: entity.dateEcheance,
      joursRestants: entity.joursRestants,
      estExpiree: entity.estExpiree,
      notes: entity.notes,
      motifRefus: entity.motifRefus,
      vueA: entity.vueA,
      accepteeA: entity.accepteeA,
      refuseeA: entity.refuseeA,
      realiseeA: entity.realiseeA,
      medecin: entity.medecin,
      patient: entity.patient,
      createdAt: entity.createdAt,
      updatedAt: entity.updatedAt,
    );
  }
}
