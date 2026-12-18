import '../../domain/entities/admin_dashboard_entity.dart';

// =============================================================================
// MODELS — couche Data (désérialisation JSON → Entity)
// =============================================================================

/// Désérialise la réponse JSON de GET /api/admin/dashboard/stats
class CompteurUtilisateursModel {
  static CompteurUtilisateursEntity fromJson(Map<String, dynamic> json) {
    return CompteurUtilisateursEntity(
      total: _int(json['total']),
      patients: _int(json['patients']),
      medecins: _int(json['medecins']),
      familles: _int(json['familles']),
      admins: _int(json['admins']),
      actifs: _int(json['actifs']),
      inactifs: _int(json['inactifs']),
      suspendus: _int(json['suspendus']),
      nouveaux7j: _int(json['nouveaux_7j']),
    );
  }
}

/// Désérialise la réponse JSON de GET /api/admin/dashboard/alertes
class CompteurAlertesModel {
  static CompteurAlertesEntity fromJson(Map<String, dynamic> json) {
    return CompteurAlertesEntity(
      totalActives: _int(json['total_actives']),
      critiques: _int(json['critiques']),
      urgentes: _int(json['urgentes']),
      warnings: _int(json['warnings']),
      normales: _int(json['normales']),
      resoluesAujourdhui: _int(json['resolues_aujourd_hui']),
    );
  }
}

/// Désérialise la réponse JSON de GET /api/admin/dashboard/score
class ScoreGlobalModel {
  static ScoreGlobalEntity fromJson(Map<String, dynamic> json) {
    return ScoreGlobalEntity(
      score: _int(json['score']),
      label: json['label']?.toString() ?? '',
      couleurHex: json['couleur']?.toString() ?? '#16A34A',
    );
  }
}

/// Désérialise une entrée d'activité récente du journal système
class ActiviteRecenteModel {
  static ActiviteRecenteEntity fromJson(Map<String, dynamic> json) {
    final utilisateur = json['utilisateur'] as Map<String, dynamic>?;
    String? nomUtilisateur;
    if (utilisateur != null) {
      final prenom = utilisateur['prenom']?.toString() ?? '';
      final nom = utilisateur['nom']?.toString() ?? '';
      nomUtilisateur = '$prenom $nom'.trim();
    }

    return ActiviteRecenteEntity(
      id: json['id']?.toString() ?? '',
      action: json['action']?.toString() ?? '',
      categorie: json['categorie']?.toString() ?? '',
      severite: json['severite']?.toString() ?? 'info',
      message: json['message']?.toString(),
      adresseIp: json['adresse_ip']?.toString(),
      creeA: json['cree_a'] != null
          ? DateTime.tryParse(json['cree_a'].toString()) ?? DateTime.now()
          : DateTime.now(),
      nomUtilisateur: nomUtilisateur,
      roleUtilisateur: utilisateur?['role']?.toString(),
    );
  }
}

/// Désérialise un point de tendance journalier
class TendanceJourModel {
  static TendanceJourEntity fromJson(Map<String, dynamic> json) {
    return TendanceJourEntity(
      date: DateTime.tryParse(json['date']?.toString() ?? '') ?? DateTime.now(),
      nombre: _int(json['nombre']),
    );
  }
}

/// Désérialise la réponse complète de GET /api/admin/dashboard
class AdminDashboardModel {
  static AdminDashboardEntity fromJson(Map<String, dynamic> json) {
    // Compteurs utilisateurs
    final utilisateursJson =
        json['utilisateurs'] as Map<String, dynamic>? ?? {};
    final utilisateurs = CompteurUtilisateursModel.fromJson(utilisateursJson);

    // Compteurs alertes
    final alertesJson = json['alertes'] as Map<String, dynamic>? ?? {};
    final alertes = CompteurAlertesModel.fromJson(alertesJson);

    // Score global
    final scoreJson = json['score_global'] as Map<String, dynamic>? ?? {};
    final scoreGlobal = ScoreGlobalModel.fromJson(scoreJson);

    // Activités récentes
    final activitesRaw = json['activites_recentes'];
    final List<ActiviteRecenteEntity> activitesRecentes = activitesRaw is List
        ? activitesRaw
              .whereType<Map<String, dynamic>>()
              .map(ActiviteRecenteModel.fromJson)
              .toList()
        : [];

    // Tendances 7 jours
    final tendancesRaw = json['tendances_7j'];
    final List<TendanceJourEntity> tendances7j = tendancesRaw is List
        ? tendancesRaw
              .whereType<Map<String, dynamic>>()
              .map(TendanceJourModel.fromJson)
              .toList()
        : [];

    return AdminDashboardEntity(
      utilisateurs: utilisateurs,
      alertes: alertes,
      scoreGlobal: scoreGlobal,
      activitesRecentes: activitesRecentes,
      tendances7j: tendances7j,
      genereA: json['genere_a'] != null
          ? DateTime.tryParse(json['genere_a'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}

// Utilitaire de parsing int robuste
int _int(dynamic v) {
  if (v is int) return v;
  if (v is double) return v.toInt();
  if (v is String) return int.tryParse(v) ?? 0;
  return 0;
}
