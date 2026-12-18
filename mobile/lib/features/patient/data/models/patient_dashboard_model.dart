// lib/features/patient/data/models/patient_dashboard_model.dart
// ✅ CORRECTION : Désemballage de la couche 'donnees'

import 'package:equatable/equatable.dart';
import '../../../../core/utils/json_helper.dart';
import 'vital_sign_model.dart';
import 'patient_alert_model.dart';

class MedecinTraitantInfo extends Equatable {
  final String? id;
  final String nom;
  final String prenom;
  final String nomComplet;
  final String? email;
  final String? telephone;
  final String? specialite;
  final String source;

  const MedecinTraitantInfo({
    this.id,
    required this.nom,
    required this.prenom,
    required this.nomComplet,
    this.email,
    this.telephone,
    this.specialite,
    this.source = 'systeme',
  });

  bool get estDansLeSysteme => source == 'systeme' && id != null;

  factory MedecinTraitantInfo.fromJson(Map<String, dynamic> json) {
    final prenom = json['prenom']?.toString() ?? '';
    final nom = json['nom']?.toString() ?? '';
    final nomComplet = json['nom_complet']?.toString() ?? '$prenom $nom'.trim();
    return MedecinTraitantInfo(
      id: json['id']?.toString(),
      nom: nom,
      prenom: prenom,
      nomComplet: nomComplet.isNotEmpty ? nomComplet : 'Médecin traitant',
      email: json['email']?.toString(),
      telephone: json['telephone']?.toString(),
      specialite: json['specialite']?.toString(),
      source: json['source']?.toString() ?? 'systeme',
    );
  }

  @override
  List<Object?> get props => [id, nom, prenom, email, source];
}

class ProfilResume extends Equatable {
  final String? groupeSanguin;
  final String? dateNaissance;
  final String? sexe;
  final bool profilComplet;

  const ProfilResume({
    this.groupeSanguin,
    this.dateNaissance,
    this.sexe,
    this.profilComplet = false,
  });

  factory ProfilResume.fromJson(Map<String, dynamic> json) {
    return ProfilResume(
      groupeSanguin: JsonHelper.parseStringNullable(json['groupe_sanguin']),
      dateNaissance: JsonHelper.parseStringNullable(json['date_naissance']),
      sexe: JsonHelper.parseStringNullable(json['sexe']),
      profilComplet: JsonHelper.parseBool(json['profil_complet']),
    );
  }

  @override
  List<Object?> get props => [
    groupeSanguin,
    dateNaissance,
    sexe,
    profilComplet,
  ];
}

class PatientDashboardModel extends Equatable {
  final String patientNom;
  final int scoreSante;
  final String etatGeneral;
  final String scoreCouleur;
  final String scoreInterpretation;
  final Map<String, VitalSignModel> dernieresMesures;
  final List<PatientAlertModel> alertesActives;
  final Map<String, int> compteursAlertes;
  final int notificationsNonLues;
  final MedecinTraitantInfo? medecinTraitant;
  final ProfilResume? profilResume;
  final List<Map<String, dynamic>> demandesFamille;

  const PatientDashboardModel({
    required this.patientNom,
    this.scoreSante = 0,
    this.etatGeneral = 'bon',
    this.scoreCouleur = '#16A34A',
    this.scoreInterpretation = 'Aucune donnée',
    this.dernieresMesures = const {},
    this.alertesActives = const [],
    this.compteursAlertes = const {},
    this.notificationsNonLues = 0,
    this.medecinTraitant,
    this.profilResume,
    this.demandesFamille = const [],
  });

  int get nbAlertesCritiques =>
      compteursAlertes['urgences'] ?? compteursAlertes['critiques'] ?? 0;
  int get nbAlertesTotal => compteursAlertes['total'] ?? alertesActives.length;

  VitalSignModel? get derniereBattement =>
      dernieresMesures['frequence_cardiaque'];
  VitalSignModel? get derniereTension =>
      dernieresMesures['tension_arterielle'] ??
      dernieresMesures['tension_systolique'];
  VitalSignModel? get derniereTemperature => dernieresMesures['temperature'];
  VitalSignModel? get derniereSpo2 => dernieresMesures['spo2'];
  VitalSignModel? get derniereGlycemie => dernieresMesures['glycemie'];
  bool get aMedecinTraitant => medecinTraitant != null;

  // ✅ CORRECTION : Désemballage de la couche 'donnees'
  factory PatientDashboardModel.fromJson(Map<String, dynamic> json) {
    // Désemballer si la clé 'donnees' existe et est un Map
    final data = (json['donnees'] is Map<String, dynamic>)
        ? json['donnees'] as Map<String, dynamic>
        : json;

    // ── 1. DERNIÈRES MESURES — etat_actuel ─────────────────────────────────
    final Map<String, VitalSignModel> mesures = {};
    final etatActuel = data['etat_actuel'];
    if (etatActuel is Map<String, dynamic>) {
      etatActuel.forEach((key, value) {
        if (value is Map<String, dynamic>) {
          if (value['disponible'] == false) return;
          try {
            mesures[key] = VitalSignModel.fromJson(value);
          } catch (_) {
            // Ignorer
          }
        }
      });
    }

    // ── 2. ALERTES ACTIVES ─────────────────────────────────────────────────
    List<PatientAlertModel> alertes = [];
    final alertesRaw = data['alertes_actives'] ?? data['alertes'];
    if (alertesRaw is List) {
      alertes = alertesRaw
          .whereType<Map<String, dynamic>>()
          .map((e) {
            try {
              return PatientAlertModel.fromJson(e);
            } catch (_) {
              return null;
            }
          })
          .whereType<PatientAlertModel>()
          .toList();
    } else if (alertesRaw is Map && alertesRaw['data'] is List) {
      alertes = (alertesRaw['data'] as List)
          .whereType<Map<String, dynamic>>()
          .map((e) {
            try {
              return PatientAlertModel.fromJson(e);
            } catch (_) {
              return null;
            }
          })
          .whereType<PatientAlertModel>()
          .toList();
    }

    // ── 3. COMPTEURS ALERTES ───────────────────────────────────────────────
    final Map<String, int> compteurs = {};
    final compteursRaw = data['compteurs_alertes'] ?? data['resume_alertes_7j'];
    if (compteursRaw is Map) {
      compteursRaw.forEach((k, v) {
        compteurs[k.toString()] = JsonHelper.parseInt(v);
      });
    }
    if (!compteurs.containsKey('total')) {
      compteurs['total'] = alertes.length;
    }

    // ── 4. SCORE SANTÉ ─────────────────────────────────────────────────────
    int scoreSante = 0;
    String etatGeneral = 'bon';
    String scoreCouleur = '#16A34A';
    String scoreInterpretation = 'Aucune donnée';

    final scoreRaw = data['score_sante'];
    if (scoreRaw is Map<String, dynamic>) {
      scoreSante = JsonHelper.parseInt(scoreRaw['score']);
      scoreInterpretation =
          scoreRaw['interpretation']?.toString() ?? 'Aucune donnée';
      scoreCouleur = scoreRaw['couleur']?.toString() ?? '#16A34A';
      etatGeneral = _interpretationToEtat(scoreInterpretation);
    } else if (scoreRaw is num) {
      scoreSante = scoreRaw.toInt();
    } else {
      final stats = data['statistiques'];
      if (stats is Map<String, dynamic>) {
        scoreSante = JsonHelper.parseInt(stats['score_sante'] ?? data['score']);
        etatGeneral =
            stats['etat_general']?.toString() ??
            data['etat_general']?.toString() ??
            'bon';
      } else {
        scoreSante = JsonHelper.parseInt(data['score']);
        etatGeneral = data['etat_general']?.toString() ?? 'bon';
      }
    }

    // ── 5. NOTIFICATIONS NON LUES ──────────────────────────────────────────
    final statsMap = data['statistiques'] as Map?;
    final nbNonLues = JsonHelper.parseInt(
      data['nb_alertes_non_lues'] ??
          data['notifications_non_lues'] ??
          statsMap?['notifications_non_lues'],
    );

    // ── 6. NOM PATIENT ─────────────────────────────────────────────────────
    String patientNom = data['patient_nom']?.toString() ?? '';
    if (patientNom.isEmpty) {
      final prenom = data['prenom']?.toString() ?? '';
      final nom = data['nom']?.toString() ?? '';
      patientNom = '$prenom $nom'.trim();
    }
    if (patientNom.isEmpty) {
      patientNom = data['nom_complet']?.toString() ?? '';
    }

    // ── 7. MÉDECIN TRAITANT ────────────────────────────────────────────────
    MedecinTraitantInfo? medecinTraitant;
    final medecinRaw = data['medecin_traitant'];
    if (medecinRaw is Map<String, dynamic> && medecinRaw.isNotEmpty) {
      try {
        final info = MedecinTraitantInfo.fromJson(medecinRaw);
        if (info.nomComplet.isNotEmpty || info.nom.isNotEmpty) {
          medecinTraitant = info;
        }
      } catch (_) {
        medecinTraitant = null;
      }
    }

    // ── 8. PROFIL RÉSUMÉ ───────────────────────────────────────────────────
    ProfilResume? profilResume;
    final profilRaw = data['profil_resume'];
    if (profilRaw is Map<String, dynamic>) {
      try {
        profilResume = ProfilResume.fromJson(profilRaw);
      } catch (_) {
        profilResume = null;
      }
    }

    // ── 9. DEMANDES FAMILLE ────────────────────────────────────────────────
    List<Map<String, dynamic>> demandes = [];
    if (data['demandes_famille'] is List) {
      demandes = List<Map<String, dynamic>>.from(data['demandes_famille']);
    }

    return PatientDashboardModel(
      patientNom: patientNom,
      scoreSante: scoreSante,
      etatGeneral: etatGeneral,
      scoreCouleur: scoreCouleur,
      scoreInterpretation: scoreInterpretation,
      dernieresMesures: mesures,
      alertesActives: alertes,
      compteursAlertes: compteurs,
      notificationsNonLues: nbNonLues,
      medecinTraitant: medecinTraitant,
      profilResume: profilResume,
      demandesFamille: demandes,
    );
  }

  static String _interpretationToEtat(String interpretation) {
    switch (interpretation.toLowerCase()) {
      case 'excellent':
      case 'très bon':
      case 'bon':
        return 'bon';
      case 'à surveiller':
      case 'préoccupant':
        return 'attention';
      case 'critique':
        return 'critique';
      default:
        return 'bon';
    }
  }

  @override
  List<Object?> get props => [
    patientNom,
    scoreSante,
    etatGeneral,
    scoreCouleur,
    scoreInterpretation,
    dernieresMesures,
    alertesActives,
    compteursAlertes,
    notificationsNonLues,
    medecinTraitant,
    profilResume,
    demandesFamille,
  ];
}
