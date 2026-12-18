// lib/features/dashboard_medecin/data/models/dashboard_medecin_models.dart
//
// ════════════════════════════════════════════════════════════════════════════
// CORRECTIONS APPLIQUÉES
// ════════════════════════════════════════════════════════════════════════════
//
// BUG-MED-01 [CRITIQUE] — niveau/statut de AlerteResumeMedecin non parsé
//   quand c'est un BackedEnum Laravel {"valeur":"generee","libelle":"..."}
//   FIX : Utilisation de JsonHelper.parseEnumString() centralisé.
//
// BUG-MED-02 [IMPORTANT] — score_sante peut être Map ou num
//   FIX : JsonHelper.parseInt/parseDouble défensif.
//
// BUG-MED-03 [IMPORTANT] — DashboardMedecinModel.fromJson() — le backend
//   peut retourner les données sous 'donnees' ou directement à la racine.
//   FIX : Extraction avec fallback.
//
// BUG-MED-04 [NOUVEAU] — SeuilVital.fromJson() — tous les champs numériques
//   peuvent être String ou num selon le backend.
//   FIX : JsonHelper.parseDoubleNullable() partout.
// ════════════════════════════════════════════════════════════════════════════

import 'package:equatable/equatable.dart';
import '../../../../core/utils/json_helper.dart';

// ═══════════════════════════════════════════════════════════════════════════
//  PATIENT RÉSUMÉ MÉDECIN
// ═══════════════════════════════════════════════════════════════════════════

class PatientResumeMedecin extends Equatable {
  final String id;
  final String nom;
  final String prenom;
  final String email;
  final String? telephone;
  final String? photoProfil;
  final String statutSurveillance;
  final int nbAlertesActives;
  final int nbUrgences;
  final DateTime? derniereMesureAt;
  final int? scoreSante;
  final DateTime? dateAffectation;

  const PatientResumeMedecin({
    required this.id,
    required this.nom,
    required this.prenom,
    required this.email,
    this.telephone,
    this.photoProfil,
    this.statutSurveillance = 'stable',
    this.nbAlertesActives = 0,
    this.nbUrgences = 0,
    this.derniereMesureAt,
    this.scoreSante,
    this.dateAffectation,
  });

  String get nomComplet => '$prenom $nom'.trim();
  String get initialesBadge {
    final p = prenom.isNotEmpty ? prenom[0].toUpperCase() : '';
    final n = nom.isNotEmpty ? nom[0].toUpperCase() : '';
    return '$p$n';
  }

  bool get hasUrgence => nbUrgences > 0;
  bool get hasAlerte => nbAlertesActives > 0;

  factory PatientResumeMedecin.fromJson(Map<String, dynamic> json) {
    // ✅ BUG-MED-02 FIX : score_sante peut être Map ou num
    int? score;
    final scoreRaw = json['score_sante'];
    if (scoreRaw is Map) {
      score = JsonHelper.parseIntNullable(
        scoreRaw['score'] ?? scoreRaw['value'],
      );
    } else {
      score = JsonHelper.parseIntNullable(scoreRaw);
    }

    return PatientResumeMedecin(
      id: JsonHelper.parseString(json['id']),
      nom: JsonHelper.parseString(json['nom']),
      prenom: JsonHelper.parseString(json['prenom']),
      email: JsonHelper.parseString(json['email']),
      telephone: JsonHelper.parseStringNullable(json['telephone']),
      photoProfil: JsonHelper.parseStringNullable(json['photo_profil']),
      statutSurveillance: JsonHelper.parseString(
        json['statut_surveillance'],
        'stable',
      ),
      nbAlertesActives: JsonHelper.parseInt(json['nb_alertes_actives']),
      nbUrgences: JsonHelper.parseInt(json['nb_urgences']),
      derniereMesureAt: JsonHelper.parseDateTimeNullable(
        json['derniere_mesure_at'],
      ),
      scoreSante: score,
      dateAffectation: JsonHelper.parseDateTimeNullable(
        json['date_affectation'],
      ),
    );
  }

  @override
  List<Object?> get props => [
    id,
    statutSurveillance,
    nbAlertesActives,
    nbUrgences,
    scoreSante,
  ];
}

// ═══════════════════════════════════════════════════════════════════════════
//  STATISTIQUES DASHBOARD MÉDECIN
// ═══════════════════════════════════════════════════════════════════════════

class DashboardMedecinStatistiques extends Equatable {
  final int totalPatients;
  final int patientsUrgence;
  final int patientsAttention;
  final int patientsStables;
  final int urgencesActives;
  final int alertesTotales;
  final double observance;
  final int demandesEnAttente;

  const DashboardMedecinStatistiques({
    this.totalPatients = 0,
    this.patientsUrgence = 0,
    this.patientsAttention = 0,
    this.patientsStables = 0,
    this.urgencesActives = 0,
    this.alertesTotales = 0,
    this.observance = 0.0,
    this.demandesEnAttente = 0,
  });

  factory DashboardMedecinStatistiques.fromJson(Map<String, dynamic> json) {
    return DashboardMedecinStatistiques(
      totalPatients: JsonHelper.parseInt(json['total_patients']),
      patientsUrgence: JsonHelper.parseInt(json['patients_urgence']),
      patientsAttention: JsonHelper.parseInt(json['patients_attention']),
      patientsStables: JsonHelper.parseInt(json['patients_stables']),
      urgencesActives: JsonHelper.parseInt(json['urgences_actives']),
      alertesTotales: JsonHelper.parseInt(json['alertes_totales']),
      observance: JsonHelper.parseDouble(json['observance']),
      demandesEnAttente: JsonHelper.parseInt(json['demandes_en_attente']),
    );
  }

  @override
  List<Object?> get props => [
    totalPatients,
    urgencesActives,
    alertesTotales,
    observance,
    demandesEnAttente,
  ];
}

// ═══════════════════════════════════════════════════════════════════════════
//  ALERTE RÉSUMÉ MÉDECIN
// ═══════════════════════════════════════════════════════════════════════════

class AlerteResumeMedecin extends Equatable {
  final String id;
  final String patientId;
  final String patientNom;
  final String message;
  final String niveau; // "urgence" | "avertissement" | "normal"
  final String statut; // "generee" | "acquittee" | "resolue" | ...
  final DateTime createdAt;
  final DateTime? acquitteeA;
  final String? parametreVitalId;

  const AlerteResumeMedecin({
    required this.id,
    required this.patientId,
    required this.patientNom,
    required this.message,
    required this.niveau,
    required this.statut,
    required this.createdAt,
    this.acquitteeA,
    this.parametreVitalId,
  });

  bool get isUrgente => niveau == 'urgence';
  bool get isTraitee =>
      statut == 'acquittee' || statut == 'resolue' || statut == 'faux_positif';

  String get niveauLabel {
    switch (niveau) {
      case 'urgence':
        return 'Urgence';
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

  factory AlerteResumeMedecin.fromJson(Map<String, dynamic> json) {
    // ── Nom du patient ──────────────────────────────────────────────────────
    String patientNom = '';
    final patient = json['patient'];
    if (patient is Map<String, dynamic>) {
      final prenom = patient['prenom']?.toString() ?? '';
      final nom = patient['nom']?.toString() ?? '';
      patientNom = '$prenom $nom'.trim();
    }
    if (patientNom.isEmpty) {
      patientNom = JsonHelper.parseString(
        json['patient_nom'],
        'Patient inconnu',
      );
    }

    // ✅ BUG-MED-01 FIX : Utiliser JsonHelper pour niveau et statut
    final niveau = JsonHelper.parseEnumString(json['niveau'], 'normal');
    final statut = JsonHelper.parseEnumString(json['statut'], 'generee');

    // ── Date de création ────────────────────────────────────────────────────
    final createdAt =
        JsonHelper.parseDateTimeNullable(
          json['generee_a'] ?? json['created_at'],
        ) ??
        DateTime.now();

    return AlerteResumeMedecin(
      id: JsonHelper.parseString(json['id']),
      patientId: JsonHelper.parseString(json['patient_id']),
      patientNom: patientNom,
      message: JsonHelper.parseString(json['message']),
      niveau: niveau,
      statut: statut,
      createdAt: createdAt,
      acquitteeA: JsonHelper.parseDateTimeNullable(json['acquittee_a']),
      parametreVitalId: JsonHelper.parseStringNullable(
        json['parametre_vital_id'],
      ),
    );
  }

  @override
  List<Object?> get props => [id, niveau, statut, createdAt];
}

// ═══════════════════════════════════════════════════════════════════════════
//  PATIENT DÉTAIL MÉDECIN
// ═══════════════════════════════════════════════════════════════════════════

class PatientDetailMedecin extends Equatable {
  final String id;
  final String nom;
  final String prenom;
  final String email;
  final String? telephone;
  final String statutSurveillance;
  final int? scoreSante;
  final Map<String, dynamic> dernieresMesures;
  final List<AlerteResumeMedecin> alertesActives;
  final String? groupeSanguin;
  final String? sexe;
  final DateTime? dateNaissance;
  final double? poidsKg;
  final double? tailleCm;
  final List<String> allergies;
  final List<String> maladiesChroniques;
  final List<String> medicaments;

  const PatientDetailMedecin({
    required this.id,
    required this.nom,
    required this.prenom,
    required this.email,
    this.telephone,
    this.statutSurveillance = 'stable',
    this.scoreSante,
    this.dernieresMesures = const {},
    this.alertesActives = const [],
    this.groupeSanguin,
    this.sexe,
    this.dateNaissance,
    this.poidsKg,
    this.tailleCm,
    this.allergies = const [],
    this.maladiesChroniques = const [],
    this.medicaments = const [],
  });

  String get nomComplet => '$prenom $nom'.trim();
  String get initialesBadge {
    final p = prenom.isNotEmpty ? prenom[0].toUpperCase() : '';
    final n = nom.isNotEmpty ? nom[0].toUpperCase() : '';
    return '$p$n';
  }

  factory PatientDetailMedecin.fromJson(Map<String, dynamic> json) {
    final patient = json['patient'] is Map<String, dynamic>
        ? json['patient'] as Map<String, dynamic>
        : json;

    // Parse alertes actives
    final alertesRaw = json['alertes_actives'];
    final List<AlerteResumeMedecin> alertes = JsonHelper.parseList(alertesRaw)
        .whereType<Map>()
        .map((e) {
          try {
            return AlerteResumeMedecin.fromJson(Map<String, dynamic>.from(e));
          } catch (_) {
            return null;
          }
        })
        .whereType<AlerteResumeMedecin>()
        .toList();

    // ✅ BUG-MED-02 FIX : score_sante peut être Map ou num
    int? score;
    final scoreRaw = patient['score_sante'] ?? json['score_sante'];
    if (scoreRaw is Map) {
      score = JsonHelper.parseIntNullable(
        scoreRaw['score'] ?? scoreRaw['value'],
      );
    } else {
      score = JsonHelper.parseIntNullable(scoreRaw);
    }

    return PatientDetailMedecin(
      id: JsonHelper.parseString(patient['id']),
      nom: JsonHelper.parseString(patient['nom']),
      prenom: JsonHelper.parseString(patient['prenom']),
      email: JsonHelper.parseString(patient['email']),
      telephone: JsonHelper.parseStringNullable(patient['telephone']),
      statutSurveillance: JsonHelper.parseString(
        patient['statut_surveillance'],
        'stable',
      ),
      scoreSante: score,
      dernieresMesures: json['dernieres_mesures'] is Map
          ? Map<String, dynamic>.from(json['dernieres_mesures'])
          : {},
      alertesActives: alertes,
      groupeSanguin: JsonHelper.parseStringNullable(patient['groupe_sanguin']),
      sexe: JsonHelper.parseStringNullable(patient['sexe']),
      dateNaissance: JsonHelper.parseDateTimeNullable(
        patient['date_naissance'],
      ),
      poidsKg: JsonHelper.parseDoubleNullable(patient['poids_kg']),
      tailleCm: JsonHelper.parseDoubleNullable(patient['taille_cm']),
      allergies: JsonHelper.parseList(
        patient['allergies'],
      ).map((e) => e.toString()).toList(),
      maladiesChroniques: JsonHelper.parseList(
        patient['maladies_chroniques'],
      ).map((e) => e.toString()).toList(),
      medicaments: JsonHelper.parseList(
        patient['medicaments'],
      ).map((e) => e.toString()).toList(),
    );
  }

  @override
  List<Object?> get props => [
    id,
    nom,
    prenom,
    email,
    telephone,
    statutSurveillance,
    scoreSante,
    dernieresMesures,
    alertesActives,
    groupeSanguin,
    sexe,
    dateNaissance,
    poidsKg,
    tailleCm,
    allergies,
    maladiesChroniques,
    medicaments,
  ];
}

// ═══════════════════════════════════════════════════════════════════════════
//  DEMANDE D'AFFECTATION
// ═══════════════════════════════════════════════════════════════════════════

class DemandeAffectation extends Equatable {
  final String id;
  final String patientId;
  final String patientNom;
  final String patientEmail;
  final String? patientTelephone;
  final DateTime dateCreation;
  final String statut;

  const DemandeAffectation({
    required this.id,
    required this.patientId,
    required this.patientNom,
    required this.patientEmail,
    this.patientTelephone,
    required this.dateCreation,
    this.statut = 'en_attente',
  });

  factory DemandeAffectation.fromJson(Map<String, dynamic> json) {
    String patientNom = '';
    String patientEmail = '';
    String? patientTelephone;
    String patientId = '';

    final patient = json['patient'];
    if (patient is Map<String, dynamic>) {
      patientId = JsonHelper.parseString(patient['id']);
      final prenom = patient['prenom']?.toString() ?? '';
      final nom = patient['nom']?.toString() ?? '';
      patientNom = '$prenom $nom'.trim();
      patientEmail = JsonHelper.parseString(patient['email']);
      patientTelephone = JsonHelper.parseStringNullable(patient['telephone']);
    } else {
      patientId = JsonHelper.parseString(json['patient_id']);
      patientNom = JsonHelper.parseString(json['patient_nom']);
      patientEmail = JsonHelper.parseString(json['patient_email']);
    }

    return DemandeAffectation(
      id: JsonHelper.parseString(json['id'], patientId),
      patientId: patientId,
      patientNom: patientNom,
      patientEmail: patientEmail,
      patientTelephone: patientTelephone,
      dateCreation:
          JsonHelper.parseDateTimeNullable(json['created_at']) ??
          DateTime.now(),
      statut: JsonHelper.parseEnumString(json['statut'], 'en_attente'),
    );
  }

  @override
  List<Object?> get props => [id, patientId, statut];
}

// ═══════════════════════════════════════════════════════════════════════════
//  SEUIL VITAL
// ═══════════════════════════════════════════════════════════════════════════

class SeuilVital extends Equatable {
  final String type;
  final double? normalMin;
  final double? normalMax;
  final double? avertissementMin;
  final double? avertissementMax;
  final double? urgenceMin;
  final double? urgenceMax;
  final double? normalMinSec;
  final double? normalMaxSec;
  final double? avertissementMinSec;
  final double? avertissementMaxSec;
  final double? urgenceMinSec;
  final double? urgenceMaxSec;

  const SeuilVital({
    required this.type,
    this.normalMin,
    this.normalMax,
    this.avertissementMin,
    this.avertissementMax,
    this.urgenceMin,
    this.urgenceMax,
    this.normalMinSec,
    this.normalMaxSec,
    this.avertissementMinSec,
    this.avertissementMaxSec,
    this.urgenceMinSec,
    this.urgenceMaxSec,
  });

  String get typeLabel {
    switch (type) {
      case 'frequence_cardiaque':
        return 'Fréquence cardiaque';
      case 'tension_arterielle':
        return 'Tension artérielle';
      case 'temperature':
        return 'Température';
      case 'spo2':
        return 'Saturation O₂ (SpO2)';
      case 'glycemie':
        return 'Glycémie';
      default:
        return type;
    }
  }

  String get unite {
    switch (type) {
      case 'frequence_cardiaque':
        return 'bpm';
      case 'tension_arterielle':
        return 'mmHg';
      case 'temperature':
        return '°C';
      case 'spo2':
        return '%';
      case 'glycemie':
        return 'mmol/L';
      default:
        return '';
    }
  }

  bool get isTension => type == 'tension_arterielle';

  // ✅ BUG-MED-04 FIX : JsonHelper.parseDoubleNullable() pour tous les champs
  factory SeuilVital.fromJson(Map<String, dynamic> json) {
    // Le type peut être un BackedEnum ou une String
    final typeValue = JsonHelper.parseEnumString(json['type'], '');

    return SeuilVital(
      type: typeValue,
      normalMin: JsonHelper.parseDoubleNullable(
        json['normal_min'] ?? json['seuil_normal_min'],
      ),
      normalMax: JsonHelper.parseDoubleNullable(
        json['normal_max'] ?? json['seuil_normal_max'],
      ),
      avertissementMin: JsonHelper.parseDoubleNullable(
        json['avertissement_min'] ?? json['seuil_avertissement_min'],
      ),
      avertissementMax: JsonHelper.parseDoubleNullable(
        json['avertissement_max'] ?? json['seuil_avertissement_max'],
      ),
      urgenceMin: JsonHelper.parseDoubleNullable(
        json['urgence_min'] ?? json['seuil_urgence_min'],
      ),
      urgenceMax: JsonHelper.parseDoubleNullable(
        json['urgence_max'] ?? json['seuil_urgence_max'],
      ),
      normalMinSec: JsonHelper.parseDoubleNullable(json['normal_min_sec']),
      normalMaxSec: JsonHelper.parseDoubleNullable(json['normal_max_sec']),
      avertissementMinSec: JsonHelper.parseDoubleNullable(
        json['avertissement_min_sec'],
      ),
      avertissementMaxSec: JsonHelper.parseDoubleNullable(
        json['avertissement_max_sec'],
      ),
      urgenceMinSec: JsonHelper.parseDoubleNullable(json['urgence_min_sec']),
      urgenceMaxSec: JsonHelper.parseDoubleNullable(json['urgence_max_sec']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'type': type,
      if (normalMin != null) 'normal_min': normalMin,
      if (normalMax != null) 'normal_max': normalMax,
      if (avertissementMin != null) 'avertissement_min': avertissementMin,
      if (avertissementMax != null) 'avertissement_max': avertissementMax,
      if (urgenceMin != null) 'urgence_min': urgenceMin,
      if (urgenceMax != null) 'urgence_max': urgenceMax,
      if (normalMinSec != null) 'normal_min_sec': normalMinSec,
      if (normalMaxSec != null) 'normal_max_sec': normalMaxSec,
      if (avertissementMinSec != null)
        'avertissement_min_sec': avertissementMinSec,
      if (avertissementMaxSec != null)
        'avertissement_max_sec': avertissementMaxSec,
      if (urgenceMinSec != null) 'urgence_min_sec': urgenceMinSec,
      if (urgenceMaxSec != null) 'urgence_max_sec': urgenceMaxSec,
    };
  }

  static SeuilVital defaults(String type) {
    switch (type) {
      case 'frequence_cardiaque':
        return SeuilVital(
          type: type,
          normalMin: 60,
          normalMax: 100,
          avertissementMin: 50,
          avertissementMax: 120,
          urgenceMin: 40,
          urgenceMax: 150,
        );
      case 'tension_arterielle':
        return SeuilVital(
          type: type,
          normalMin: 90,
          normalMax: 139,
          avertissementMin: 80,
          avertissementMax: 159,
          urgenceMin: 70,
          urgenceMax: 180,
          normalMinSec: 60,
          normalMaxSec: 89,
          avertissementMinSec: 50,
          avertissementMaxSec: 99,
          urgenceMinSec: 40,
          urgenceMaxSec: 110,
        );
      case 'temperature':
        return SeuilVital(
          type: type,
          normalMin: 36.5,
          normalMax: 37.5,
          avertissementMin: 36.0,
          avertissementMax: 38.5,
          urgenceMin: 35.0,
          urgenceMax: 40.0,
        );
      case 'spo2':
        return SeuilVital(
          type: type,
          normalMin: 95,
          normalMax: 100,
          avertissementMin: 90,
          avertissementMax: 100,
          urgenceMin: 85,
          urgenceMax: 100,
        );
      case 'glycemie':
        return SeuilVital(
          type: type,
          normalMin: 3.9,
          normalMax: 7.8,
          avertissementMin: 3.0,
          avertissementMax: 10.0,
          urgenceMin: 2.5,
          urgenceMax: 14.0,
        );
      default:
        return SeuilVital(type: type);
    }
  }

  @override
  List<Object?> get props => [
    type,
    normalMin,
    normalMax,
    avertissementMin,
    avertissementMax,
    urgenceMin,
    urgenceMax,
    normalMinSec,
    normalMaxSec,
    avertissementMinSec,
    avertissementMaxSec,
    urgenceMinSec,
    urgenceMaxSec,
  ];
}

// ═══════════════════════════════════════════════════════════════════════════
//  DASHBOARD MÉDECIN COMPLET
// ═══════════════════════════════════════════════════════════════════════════

class DashboardMedecinModel extends Equatable {
  final DashboardMedecinStatistiques statistiques;
  final List<PatientResumeMedecin> patients;
  final List<AlerteResumeMedecin> alertesUrgentes;
  final List<DemandeAffectation> demandesEnAttente;

  const DashboardMedecinModel({
    required this.statistiques,
    this.patients = const [],
    this.alertesUrgentes = const [],
    this.demandesEnAttente = const [],
  });

  // ✅ BUG-MED-03 FIX : Support donnees wrapper + racine directe
  factory DashboardMedecinModel.fromJson(Map<String, dynamic> json) {
    // Le backend peut wrapper dans 'donnees' ou retourner directement
    final Map<String, dynamic> data = () {
      final donnees = json['donnees'];
      if (donnees is Map<String, dynamic>) return donnees;
      return json;
    }();

    // Statistiques
    DashboardMedecinStatistiques stats = const DashboardMedecinStatistiques();
    final statsRaw = data['statistiques'];
    if (statsRaw is Map<String, dynamic>) {
      try {
        stats = DashboardMedecinStatistiques.fromJson(statsRaw);
      } catch (_) {
        // Fallback : garder les valeurs par défaut
      }
    }

    // Patients
    final patientsRaw = data['patients'] ?? data['patients_surveillance'];
    final List<PatientResumeMedecin> patients =
        JsonHelper.parseList(patientsRaw)
            .whereType<Map>()
            .map((e) {
              try {
                return PatientResumeMedecin.fromJson(
                  Map<String, dynamic>.from(e),
                );
              } catch (_) {
                return null;
              }
            })
            .whereType<PatientResumeMedecin>()
            .toList();

    // Alertes urgentes
    final alertesRaw =
        data['alertes_urgentes'] ?? data['alertes_actives'] ?? data['alertes'];
    final List<AlerteResumeMedecin> alertes = JsonHelper.parseList(alertesRaw)
        .whereType<Map>()
        .map((e) {
          try {
            return AlerteResumeMedecin.fromJson(Map<String, dynamic>.from(e));
          } catch (_) {
            return null;
          }
        })
        .whereType<AlerteResumeMedecin>()
        .toList();

    // Demandes en attente
    final demandesRaw =
        data['demandes_en_attente'] ?? data['demandes_affectation'];
    final List<DemandeAffectation> demandes = JsonHelper.parseList(demandesRaw)
        .whereType<Map>()
        .map((e) {
          try {
            return DemandeAffectation.fromJson(Map<String, dynamic>.from(e));
          } catch (_) {
            return null;
          }
        })
        .whereType<DemandeAffectation>()
        .toList();

    return DashboardMedecinModel(
      statistiques: stats,
      patients: patients,
      alertesUrgentes: alertes,
      demandesEnAttente: demandes,
    );
  }

  @override
  List<Object?> get props => [
    statistiques,
    patients,
    alertesUrgentes,
    demandesEnAttente,
  ];
}
