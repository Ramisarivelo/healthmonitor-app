// mobile_flutter/lib/features/patient/data/models/patient_alert_model.dart
//
// ============================================================
// CORRECTIONS APPLIQUÉES :
//
// BUG-ALERTE-04 : PatientAlertModel.fromJson ne gérait pas les
// valeurs String brutes pour 'niveau' et 'statut'.
// ✅ Utilisation de JsonHelper.parseEnumString
// ============================================================

import 'package:equatable/equatable.dart';
import '../../../../core/utils/json_helper.dart';

/// Modèle aligné sur la table `alertes` PostgreSQL.
/// Niveaux : normal | avertissement | urgence
/// Statuts  : generee | envoyee | acquittee | resolue | faux_positif
class PatientAlertModel extends Equatable {
  final String id;

  /// Message lisible décrivant l'alerte
  final String message;

  /// 'normal' | 'warning' | 'urgent' (backend) ou 'normal' | 'avertissement' | 'urgence' (frontend)
  final String niveau;

  /// 'generee' | 'envoyee' | 'acquittee' | 'resolue' | 'faux_positif'
  final String statut;

  final DateTime createdAt;
  final DateTime? acquitteeA;
  final DateTime? resolueA;

  /// UUID de la mesure vitale déclenchante
  final String? parametreVitalId;

  const PatientAlertModel({
    required this.id,
    required this.message,
    required this.niveau,
    required this.statut,
    required this.createdAt,
    this.acquitteeA,
    this.resolueA,
    this.parametreVitalId,
  });

  // ── Helpers UI ─────────────────────────────────────────────────────────────

  bool get isAcquittee =>
      statut == 'acquittee' || statut == 'resolue' || statut == 'faux_positif';

  bool get isUrgente => niveau == 'urgent' || niveau == 'urgence';
  bool get isAvertissement => niveau == 'warning' || niveau == 'avertissement';

  String get niveauLabel {
    // ✅ CORRECTION : Gérer les deux formes possibles du backend
    switch (niveau) {
      case 'urgent':
      case 'urgence':
        return 'Urgent';
      case 'warning':
      case 'avertissement':
        return 'Avertissement';
      default:
        return 'Normal';
    }
  }

  String get statutLabel {
    switch (statut) {
      case 'generee':
        return 'Générée';
      case 'envoyee':
        return 'Envoyée';
      case 'acquittee':
        return 'Acquittée';
      case 'resolue':
        return 'Résolue';
      case 'faux_positif':
        return 'Faux positif';
      default:
        return statut;
    }
  }

  // ── JSON ───────────────────────────────────────────────────────────────────

  factory PatientAlertModel.fromJson(Map<String, dynamic> json) {
    // ✅ BUG-ALERTE-04 FIX : Utilisation de JsonHelper.parseEnumString
    final niveau = JsonHelper.parseEnumString(json['niveau'], 'normal');

    final statut = JsonHelper.parseEnumString(json['statut'], 'generee');

    return PatientAlertModel(
      id: JsonHelper.parseString(json['id']),
      message: JsonHelper.parseString(json['message']),
      niveau: niveau,
      statut: statut,
      createdAt:
          JsonHelper.parseDateTimeNullable(
            json['created_at'] ?? json['generee_a'],
          ) ??
          DateTime.now(),
      acquitteeA: JsonHelper.parseDateTimeNullable(json['acquittee_a']),
      resolueA: JsonHelper.parseDateTimeNullable(json['resolue_a']),
      parametreVitalId: JsonHelper.parseStringNullable(
        json['parametre_vital_id'],
      ),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'message': message,
    'niveau': niveau,
    'statut': statut,
    'created_at': createdAt.toIso8601String(),
    if (acquitteeA != null) 'acquittee_a': acquitteeA!.toIso8601String(),
    if (resolueA != null) 'resolue_a': resolueA!.toIso8601String(),
    if (parametreVitalId != null) 'parametre_vital_id': parametreVitalId,
  };

  PatientAlertModel copyWith({
    String? id,
    String? message,
    String? niveau,
    String? statut,
    DateTime? createdAt,
    DateTime? acquitteeA,
    DateTime? resolueA,
    String? parametreVitalId,
  }) {
    return PatientAlertModel(
      id: id ?? this.id,
      message: message ?? this.message,
      niveau: niveau ?? this.niveau,
      statut: statut ?? this.statut,
      createdAt: createdAt ?? this.createdAt,
      acquitteeA: acquitteeA ?? this.acquitteeA,
      resolueA: resolueA ?? this.resolueA,
      parametreVitalId: parametreVitalId ?? this.parametreVitalId,
    );
  }

  @override
  List<Object?> get props => [
    id,
    message,
    niveau,
    statut,
    createdAt,
    acquitteeA,
    resolueA,
    parametreVitalId,
  ];

  @override
  String toString() {
    return 'PatientAlertModel{id: $id, message: $message, niveau: $niveau, '
        'statut: $statut, createdAt: $createdAt}';
  }
}
