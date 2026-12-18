// mobile_flutter/lib/features/dashboard/data/models/dashboard_model.dart
//
// ============================================================
// CORRECTIONS APPLIQUÉES :
//
// BUG-TYPE-01 : TypeError sur score_sante car le modèle attendait un num?
// mais recevait un Map du backend.
// ✅ Utilisation de JsonHelper pour un parsing robuste
// ============================================================

import 'package:flutter/material.dart';
import 'package:mobile_flutter/features/parametres_vitaux/data/models/parametre_vital_model.dart';
import 'package:mobile_flutter/features/alertes_intelligentes/data/models/alerte_model.dart';
import '../../../../core/utils/json_helper.dart';

/// Modèle représentant les données du tableau de bord.
///
/// CORRECTIF : TypeError sur score_sante car le modèle attendait un num?
/// mais recevait un Map du backend.
///
/// Correction : Parsing robuste du champ score_sante qui peut être :
/// - null
/// - un nombre (num)
/// - un objet { "valeur": 85, "niveau": "bon" }
class DashboardModel {
  final Map<String, ParametreVitalModel> etatActuel;
  final List<AlerteModel> alertes;
  final Map<String, int> compteursAlertes;
  final Map<String, dynamic> statistiques;
  final double? scoreSante; // Ajout du champ
  final String? niveauScore; // Ajout du champ pour le niveau

  DashboardModel({
    required this.etatActuel,
    required this.alertes,
    required this.compteursAlertes,
    required this.statistiques,
    this.scoreSante,
    this.niveauScore,
  });

  factory DashboardModel.fromJson(Map<String, dynamic> json) {
    // ─────────────────────────────────────────────────────────────────────────
    // Parsing : etat_actuel
    // ─────────────────────────────────────────────────────────────────────────
    Map<String, ParametreVitalModel> etatActuelMap = {};
    final etatJson = json['etat_actuel'] as Map<String, dynamic>? ?? {};
    etatJson.forEach((key, value) {
      if (value is Map<String, dynamic> &&
          value['disponible'] != false &&
          (value['valeur_primaire'] ?? value['valeur']) != null) {
        etatActuelMap[key] = ParametreVitalModel.fromJson(value);
      }
    });

    // ─────────────────────────────────────────────────────────────────────────
    // Parsing : alertes
    // ─────────────────────────────────────────────────────────────────────────
    List<AlerteModel> alertesList = [];
    final alertesRaw = json['alertes'];
    if (alertesRaw is List) {
      alertesList = alertesRaw
          .whereType<Map<String, dynamic>>()
          .map((e) => AlerteModel.fromJson(e))
          .toList();
    } else if (alertesRaw is Map && alertesRaw['data'] is List) {
      alertesList = (alertesRaw['data'] as List)
          .whereType<Map<String, dynamic>>()
          .map((e) => AlerteModel.fromJson(e))
          .toList();
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Parsing : compteurs_alertes
    // ─────────────────────────────────────────────────────────────────────────
    Map<String, int> compteursMap = {};
    final compteursJson =
        json['compteurs_alertes'] as Map<String, dynamic>? ?? {};
    compteursJson.forEach((key, value) {
      compteursMap[key] = JsonHelper.parseInt(value);
    });

    // ─────────────────────────────────────────────────────────────────────────
    // ✅ BUG-TYPE-01 FIX : Parsing robuste du score_sante avec JsonHelper
    // Le backend peut renvoyer :
    //   1. null                  → scoreSante = null, niveauScore = null
    //   2. 85                    → scoreSante = 85.0, niveauScore = null
    //   3. { "valeur": 85, "niveau": "bon" } → scoreSante = 85.0, niveauScore = "bon"
    // ─────────────────────────────────────────────────────────────────────────
    double? scoreSante;
    String? niveauScore;

    final scoreSanteJson = json['score_sante'];

    if (scoreSanteJson != null) {
      if (scoreSanteJson is Map<String, dynamic>) {
        // Cas 3 : Objet avec valeur et niveau
        scoreSante = JsonHelper.parseDoubleNullable(scoreSanteJson['valeur']);
        niveauScore = JsonHelper.parseStringNullable(scoreSanteJson['niveau']);
      } else if (scoreSanteJson is num) {
        // Cas 2 : Nombre direct
        scoreSante = scoreSanteJson.toDouble();
      } else if (scoreSanteJson is String) {
        // Cas bonus : chaîne de caractères (essayer de parser)
        scoreSante = double.tryParse(scoreSanteJson);
      }
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Parsing : statistiques
    // ─────────────────────────────────────────────────────────────────────────
    Map<String, dynamic> statistiques = {};
    final statsJson = json['statistiques'] as Map<String, dynamic>? ?? {};
    statistiques = Map<String, dynamic>.from(statsJson);

    return DashboardModel(
      etatActuel: etatActuelMap,
      alertes: alertesList,
      compteursAlertes: compteursMap,
      statistiques: statistiques,
      scoreSante: scoreSante,
      niveauScore: niveauScore,
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Méthodes utilitaires
  // ─────────────────────────────────────────────────────────────────────────

  /// Retourne le score santé formaté en pourcentage.
  String get scoreSanteFormatted {
    if (scoreSante == null) return 'N/A';
    return '${scoreSante!.round()}%';
  }

  /// Retourne la couleur associée au niveau du score.
  Color? get scoreColor {
    if (scoreSante == null) return null;

    final score = scoreSante!;
    if (score >= 80) return Colors.green;
    if (score >= 60) return Colors.orange;
    return Colors.red;
  }

  /// Retourne le libellé du niveau du score.
  String get niveauLibelle {
    if (niveauScore != null) {
      return _traduireNiveau(niveauScore!);
    }
    if (scoreSante == null) return 'Non évalué';

    final score = scoreSante!;
    if (score >= 80) return 'Excellent';
    if (score >= 60) return 'Bon';
    if (score >= 40) return 'Moyen';
    return 'À surveiller';
  }

  /// Traduit le niveau du backend en français.
  String _traduireNiveau(String niveau) {
    const traductions = {
      'excellent': 'Excellent',
      'bon': 'Bon',
      'moyen': 'Moyen',
      'faible': 'Faible',
      'critique': 'Critique',
      'good': 'Bon',
      'average': 'Moyen',
      'poor': 'Faible',
      'critical': 'Critique',
    };
    return traductions[niveau.toLowerCase()] ?? niveau;
  }

  @override
  String toString() {
    return 'DashboardModel{etatActuel: ${etatActuel.length} paramètres, '
        'alertes: ${alertes.length}, '
        'compteurs: $compteursAlertes, '
        'scoreSante: $scoreSante, '
        'niveauScore: $niveauScore}';
  }
}
