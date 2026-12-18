// mobile_flutter/lib/features/famille/data/repositories/famille_repository.dart
//
// ════════════════════════════════════════════════════════════════════════════
// CORRECTIONS APPLIQUÉES
// ════════════════════════════════════════════════════════════════════════════
//
// FIX-URL-01 : Suppression des slashs initiaux dans TOUS les paths Dio.
//   CAUSE  : baseUrl = 'http://host/api/' (avec slash final — AppConstants).
//            Quand le path commence par '/', Dio le traite comme absolu et
//            REMPLACE le chemin de base : '/famille/proches' devient
//            'http://host/famille/proches' au lieu de 'http://host/api/famille/proches' → 404.
//   FIX    : Retirer le '/' initial de TOUS les appels _dio.get/patch/post.
//   RÈGLE  : baseUrl = 'http://host/api/'  +  path = 'famille/proches'
//            → résultat = 'http://host/api/famille/proches' ✅
// ════════════════════════════════════════════════════════════════════════════

import 'package:dio/dio.dart';
import '../../../../core/utils/api_service.dart';
import '../models/famille_dashboard_models.dart';
import '../models/notification_famille_model.dart';

abstract class IFamilleRepository {
  Future<List<PatientSuiviModel>> obtenirMesProches();
  Future<PatientSuiviModel> obtenirDetailProche(String patientId);
  Future<List<AlerteFamilleModel>> obtenirAlertes({
    bool nonVuesSeulement = false,
  });
  Future<void> marquerAlerteVue(String alerteId);
  Future<List<NotificationFamilleModel>> obtenirHistorique({
    String? patientId,
    int page = 1,
    int perPage = 20,
  });
}

class FamilleRepository implements IFamilleRepository {
  final Dio _dio = ApiService.instance.dio;

  // ── Helpers ──────────────────────────────────────────────────────────────────

  dynamic _extractData(Response response) {
    final data = response.data as Map<String, dynamic>;
    if (data['succes'] != true) {
      throw ApiException(
        message: data['message']?.toString() ?? 'Erreur API',
        statusCode: response.statusCode,
      );
    }
    return data['donnees'];
  }

  List<T> _parseList<T>(
    dynamic donnees,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    if (donnees is List) {
      return donnees
          .whereType<Map<String, dynamic>>()
          .map((e) => fromJson(e))
          .toList();
    }
    if (donnees is Map && donnees['data'] is List) {
      return (donnees['data'] as List)
          .whereType<Map<String, dynamic>>()
          .map((e) => fromJson(e))
          .toList();
    }
    return [];
  }

  // ── Méthodes ─────────────────────────────────────────────────────────────────

  @override
  Future<List<PatientSuiviModel>> obtenirMesProches() async {
    try {
      // FIX-URL-01 : 'famille/proches' sans slash initial
      final response = await _dio.get('famille/proches');
      final donnees = _extractData(response);
      return _parseList(donnees, (json) => PatientSuiviModel.fromJson(json));
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  @override
  Future<PatientSuiviModel> obtenirDetailProche(String patientId) async {
    try {
      // FIX-URL-01
      final response = await _dio.get('famille/proches/$patientId');
      final donnees = _extractData(response);
      if (donnees is Map<String, dynamic>) {
        return PatientSuiviModel.fromJson(donnees);
      }
      throw Exception('Format de réponse inattendu');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  @override
  Future<List<AlerteFamilleModel>> obtenirAlertes({
    bool nonVuesSeulement = false,
  }) async {
    try {
      final params = <String, dynamic>{};
      if (nonVuesSeulement) params['non_vues'] = 1;

      // FIX-URL-01
      final response = await _dio.get(
        'famille/alertes',
        queryParameters: params,
      );
      final donnees = _extractData(response);
      return _parseList(donnees, (json) => AlerteFamilleModel.fromJson(json));
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  @override
  Future<void> marquerAlerteVue(String alerteId) async {
    try {
      // FIX-URL-01
      await _dio.patch('famille/alertes/$alerteId/vue');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  @override
  Future<List<NotificationFamilleModel>> obtenirHistorique({
    String? patientId,
    int page = 1,
    int perPage = 20,
  }) async {
    try {
      final params = <String, dynamic>{'page': page, 'per_page': perPage};
      if (patientId != null) params['patient_id'] = patientId;

      // FIX-URL-01
      final response = await _dio.get(
        'famille/historique',
        queryParameters: params,
      );
      final donnees = _extractData(response);

      List<dynamic> list = [];
      if (donnees is List) {
        list = donnees;
      } else if (donnees is Map && donnees['data'] is List) {
        list = donnees['data'] as List;
      }

      return list
          .whereType<Map<String, dynamic>>()
          .map((e) => NotificationFamilleModel.fromJson(e))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}
