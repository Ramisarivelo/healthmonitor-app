// lib/features/administration/data/datasources/admin_dashboard_remote_data_source.dart
// ✅ CORRECTION : Vérification de 'succes' au lieu de 'success'

import 'package:dio/dio.dart';
import '../../domain/entities/admin_dashboard_entity.dart';
import '../models/admin_dashboard_model.dart';

abstract class IAdminDashboardDataSource {
  Future<AdminDashboardEntity> fetchDashboard();
  Future<CompteurUtilisateursEntity> fetchCompteurUtilisateurs();
  Future<CompteurAlertesEntity> fetchCompteurAlertes();
  Future<ScoreGlobalEntity> fetchScoreGlobal();
  Future<List<ActiviteRecenteEntity>> fetchActivitesRecentes({int nombre});
  Future<List<TendanceJourEntity>> fetchTendances();
}

class AdminDashboardRemoteDataSource implements IAdminDashboardDataSource {
  final Dio _dio;

  const AdminDashboardRemoteDataSource({required Dio dio}) : _dio = dio;

  @override
  Future<AdminDashboardEntity> fetchDashboard() async {
    final response = await _dio.get('admin/dashboard');
    return AdminDashboardModel.fromJson(_extraireDonnees(response));
  }

  @override
  Future<CompteurUtilisateursEntity> fetchCompteurUtilisateurs() async {
    final response = await _dio.get('admin/dashboard/stats');
    return CompteurUtilisateursModel.fromJson(_extraireDonnees(response));
  }

  @override
  Future<CompteurAlertesEntity> fetchCompteurAlertes() async {
    final response = await _dio.get('admin/dashboard/alertes');
    return CompteurAlertesModel.fromJson(_extraireDonnees(response));
  }

  @override
  Future<ScoreGlobalEntity> fetchScoreGlobal() async {
    final response = await _dio.get('admin/dashboard/score');
    return ScoreGlobalModel.fromJson(_extraireDonnees(response));
  }

  @override
  Future<List<ActiviteRecenteEntity>> fetchActivitesRecentes({
    int nombre = 10,
  }) async {
    final response = await _dio.get(
      'admin/dashboard/activites',
      queryParameters: {'nombre': nombre},
    );
    final list = _extraireDonnees(response);
    if (list is! List) return [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(ActiviteRecenteModel.fromJson)
        .toList();
  }

  @override
  Future<List<TendanceJourEntity>> fetchTendances() async {
    final response = await _dio.get('admin/dashboard/tendances');
    final list = _extraireDonnees(response);
    if (list is! List) return [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(TendanceJourModel.fromJson)
        .toList();
  }

  // ── Helper privé ──────────────────────────────────────────────────────
  // ✅ CORRECTION : vérifie 'succes' au lieu de 'success'
  dynamic _extraireDonnees(Response response) {
    final body = response.data;
    if (body is! Map<String, dynamic>) {
      throw Exception('Réponse API invalide (format inattendu).');
    }
    if (body['succes'] != true) {
      final msg = body['message']?.toString() ?? 'Erreur API inconnue.';
      throw Exception(msg);
    }
    return body['donnees'];
  }
}
