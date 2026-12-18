import '../entities/admin_dashboard_entity.dart';

/// Contrat de persistance du dashboard admin.
/// Le BLoC dépend de cette abstraction — jamais de Dio directement.
abstract class IAdminDashboardRepository {
  /// Charge toutes les données du dashboard en un seul appel réseau.
  Future<AdminDashboardEntity> fetchDashboard();

  /// Charge uniquement les compteurs utilisateurs.
  Future<CompteurUtilisateursEntity> fetchCompteurUtilisateurs();

  /// Charge uniquement les compteurs d'alertes.
  Future<CompteurAlertesEntity> fetchCompteurAlertes();

  /// Charge le score de santé global.
  Future<ScoreGlobalEntity> fetchScoreGlobal();

  /// Charge les activités récentes (journal système).
  Future<List<ActiviteRecenteEntity>> fetchActivitesRecentes({int nombre = 10});

  /// Charge les tendances d'inscriptions sur 7 jours.
  Future<List<TendanceJourEntity>> fetchTendances();
}
