import 'package:dio/dio.dart';
import '../../domain/entities/admin_dashboard_entity.dart';
import '../../domain/repositories/i_admin_dashboard_repository.dart';
import '../datasources/admin_dashboard_remote_data_source.dart';

/// Implémentation du repository — aucun fallback mock.
/// Toutes les erreurs sont converties en [Exception] lisibles
/// puis remontées au BLoC qui les affiche dans [AdminDashboardError].
class AdminDashboardRepository implements IAdminDashboardRepository {
  final IAdminDashboardDataSource _dataSource;

  const AdminDashboardRepository({
    required IAdminDashboardDataSource dataSource,
  }) : _dataSource = dataSource;

  @override
  Future<AdminDashboardEntity> fetchDashboard() =>
      _run(() => _dataSource.fetchDashboard());

  @override
  Future<CompteurUtilisateursEntity> fetchCompteurUtilisateurs() =>
      _run(() => _dataSource.fetchCompteurUtilisateurs());

  @override
  Future<CompteurAlertesEntity> fetchCompteurAlertes() =>
      _run(() => _dataSource.fetchCompteurAlertes());

  @override
  Future<ScoreGlobalEntity> fetchScoreGlobal() =>
      _run(() => _dataSource.fetchScoreGlobal());

  @override
  Future<List<ActiviteRecenteEntity>> fetchActivitesRecentes({
    int nombre = 10,
  }) => _run(() => _dataSource.fetchActivitesRecentes(nombre: nombre));

  @override
  Future<List<TendanceJourEntity>> fetchTendances() =>
      _run(() => _dataSource.fetchTendances());

  // ── Convertit les erreurs Dio en messages français lisibles ─────────────

  Future<T> _run<T>(Future<T> Function() fn) async {
    try {
      return await fn();
    } on DioException catch (e) {
      throw Exception(_messageDio(e));
    } on Exception {
      rethrow; // les Exception lancées par _extraireDonnees() passent directement
    } catch (e) {
      throw Exception('Erreur inattendue : $e');
    }
  }

  String _messageDio(DioException e) {
    final status = e.response?.statusCode;
    final body = e.response?.data;

    // Si le backend a retourné un JSON avec un champ 'message', on l'affiche
    if (body is Map<String, dynamic> && body['message'] != null) {
      return body['message'].toString();
    }

    return switch (status) {
      401 => 'Session expirée. Veuillez vous reconnecter.',
      403 => 'Accès refusé. Rôle administrateur requis.',
      404 => 'Endpoint introuvable (404). Vérifiez les routes Laravel.',
      422 => 'Données invalides.',
      500 =>
        'Erreur serveur interne. Consultez les logs Laravel (storage/logs).',
      _ =>
        e.type == DioExceptionType.connectionError
            ? 'Impossible de joindre le serveur. Vérifiez l\'URL et le réseau.'
            : e.type == DioExceptionType.receiveTimeout ||
                  e.type == DioExceptionType.connectionTimeout
            ? 'Délai d\'attente dépassé. Le serveur met trop de temps à répondre.'
            : 'Erreur réseau (${e.type.name}).',
    };
  }
}
