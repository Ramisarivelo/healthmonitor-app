import 'package:equatable/equatable.dart';

// =============================================================================
// ENTITIES — couche Domain (aucune dépendance externe)
// =============================================================================

/// Compteurs d'utilisateurs par rôle et statut.
class CompteurUtilisateursEntity extends Equatable {
  final int total;
  final int patients;
  final int medecins;
  final int familles;
  final int admins;
  final int actifs;
  final int inactifs;
  final int suspendus;
  final int nouveaux7j;

  const CompteurUtilisateursEntity({
    required this.total,
    required this.patients,
    required this.medecins,
    required this.familles,
    required this.admins,
    required this.actifs,
    required this.inactifs,
    required this.suspendus,
    required this.nouveaux7j,
  });

  @override
  List<Object?> get props => [
    total,
    patients,
    medecins,
    familles,
    admins,
    actifs,
    inactifs,
    suspendus,
    nouveaux7j,
  ];
}

/// Compteurs d'alertes actives par niveau de criticité.
class CompteurAlertesEntity extends Equatable {
  final int totalActives;
  final int critiques;
  final int urgentes;
  final int warnings;
  final int normales;
  final int resoluesAujourdhui;

  const CompteurAlertesEntity({
    required this.totalActives,
    required this.critiques,
    required this.urgentes,
    required this.warnings,
    required this.normales,
    required this.resoluesAujourdhui,
  });

  @override
  List<Object?> get props => [
    totalActives,
    critiques,
    urgentes,
    warnings,
    normales,
    resoluesAujourdhui,
  ];
}

/// Score de santé global de la plateforme, calculé côté backend.
class ScoreGlobalEntity extends Equatable {
  final int score;
  final String label;
  final String couleurHex;

  const ScoreGlobalEntity({
    required this.score,
    required this.label,
    required this.couleurHex,
  });

  @override
  List<Object?> get props => [score, label, couleurHex];
}

/// Une entrée d'activité récente provenant du journal système.
class ActiviteRecenteEntity extends Equatable {
  final String id;
  final String action;
  final String categorie;
  final String severite; // 'info' | 'warning' | 'danger'
  final String? message;
  final String? adresseIp;
  final DateTime creeA;
  final String? nomUtilisateur; // ex: "Dr. Martin"
  final String? roleUtilisateur; // ex: "medecin"

  const ActiviteRecenteEntity({
    required this.id,
    required this.action,
    required this.categorie,
    required this.severite,
    this.message,
    this.adresseIp,
    required this.creeA,
    this.nomUtilisateur,
    this.roleUtilisateur,
  });

  /// Libellé lisible de l'activité.
  String get libelle {
    if (message != null && message!.isNotEmpty) return message!;
    // Fallback sur l'action brute si pas de message
    return action.replaceAll('_', ' ').toLowerCase();
  }

  /// Temps relatif depuis la création (ex: "2 min", "1h", "3j").
  String get tempsRelatif {
    final diff = DateTime.now().difference(creeA);
    if (diff.inSeconds < 60) return '${diff.inSeconds}s';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min';
    if (diff.inHours < 24) return '${diff.inHours}h';
    return '${diff.inDays}j';
  }

  @override
  List<Object?> get props => [id, action, categorie, severite, message, creeA];
}

/// Point de données pour la tendance des inscriptions (1 jour).
class TendanceJourEntity extends Equatable {
  final DateTime date;
  final int nombre;

  const TendanceJourEntity({required this.date, required this.nombre});

  @override
  List<Object?> get props => [date, nombre];
}

/// Agrégation complète de toutes les données du dashboard admin.
class AdminDashboardEntity extends Equatable {
  final CompteurUtilisateursEntity utilisateurs;
  final CompteurAlertesEntity alertes;
  final ScoreGlobalEntity scoreGlobal;
  final List<ActiviteRecenteEntity> activitesRecentes;
  final List<TendanceJourEntity> tendances7j;
  final DateTime genereA;

  const AdminDashboardEntity({
    required this.utilisateurs,
    required this.alertes,
    required this.scoreGlobal,
    required this.activitesRecentes,
    required this.tendances7j,
    required this.genereA,
  });

  /// Retourne une copie de l'entité avec une nouvelle liste d'activités.
  AdminDashboardEntity copyWithActivites(
    List<ActiviteRecenteEntity> activites,
  ) {
    return AdminDashboardEntity(
      utilisateurs: utilisateurs,
      alertes: alertes,
      scoreGlobal: scoreGlobal,
      activitesRecentes: activites,
      tendances7j: tendances7j,
      genereA: genereA,
    );
  }

  @override
  List<Object?> get props => [
    utilisateurs,
    alertes,
    scoreGlobal,
    activitesRecentes,
    tendances7j,
    genereA,
  ];
}
