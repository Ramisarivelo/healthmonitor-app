import 'package:dio/dio.dart';
import '../../../../core/utils/api_service.dart';
import '../models/parametre_vital_model.dart';

abstract class ParametreVitalRepository {
  Future<List<ParametreVitalModel>> getHistorique(
    String patientId, {
    String? type,
    String? dateDebut,
    String? dateFin,
    String? niveauAlerte,
  });
  Future<ParametreVitalModel> ajouterMesure(
    String patientId,
    ParametreVitalModel mesure,
  );
  Future<void> supprimerMesure(String mesureId);
  Future<Map<String, dynamic>> getDashboard(String patientId);
  Future<Map<String, dynamic>> getStatistiques(
    String patientId,
    String type, {
    String? dateDebut,
    String? dateFin,
  });
  Future<Map<String, dynamic>> getDonneesGraphique(
    String patientId,
    String type, {
    String? dateDebut,
    String? dateFin,
  });
}

/// Relevés obtenus depuis l’API du compte connecté.
class ParametreVitalRepositoryImpl implements ParametreVitalRepository {
  final Dio _dio;

  ParametreVitalRepositoryImpl({Dio? client})
    : _dio = client ?? ApiService.instance.dio;

  // Medical readings are never cached in shared preferences. A failed request
  // must not show a previous user's records on a shared device.
  Map<String, dynamic> _scope(String patientId) => {
    if (patientId.isNotEmpty) 'patient_id': patientId,
  };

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

  List<ParametreVitalModel> _parseList(dynamic donnees) {
    if (donnees is List) {
      return donnees
          .whereType<Map<String, dynamic>>()
          .map((e) => ParametreVitalModel.fromJson(e))
          .toList();
    }
    if (donnees is Map && donnees['data'] is List) {
      return (donnees['data'] as List)
          .whereType<Map<String, dynamic>>()
          .map((e) => ParametreVitalModel.fromJson(e))
          .toList();
    }
    return [];
  }

  // ── Méthodes ─────────────────────────────────────────────────────────────────

  @override
  Future<List<ParametreVitalModel>> getHistorique(
    String patientId, {
    String? type,
    String? dateDebut,
    String? dateFin,
    String? niveauAlerte,
  }) async {
    try {
      final params = _scope(patientId);
      if (type != null) params['type'] = type;
      if (dateDebut != null) params['date_debut'] = dateDebut;
      if (dateFin != null) params['date_fin'] = dateFin;
      if (niveauAlerte != null) params['niveau_alerte'] = niveauAlerte;
      // Le patient_id est déduit du token, pas besoin de le passer

      final response = await _dio.get(
        'parametres-vitaux',
        queryParameters: params,
      );
      final donnees = _extractData(response);
      return _parseList(donnees);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  @override
  Future<ParametreVitalModel> ajouterMesure(
    String patientId,
    ParametreVitalModel mesure,
  ) async {
    try {
      final body = mesure.toJson()..remove('patient_id');
      body.addAll(_scope(patientId));

      final response = await _dio.post('parametres-vitaux', data: body);
      final donnees = _extractData(response);
      final mesureData = donnees['mesure'] as Map<String, dynamic>? ?? donnees;
      return ParametreVitalModel.fromJson(mesureData);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  @override
  Future<void> supprimerMesure(String mesureId) async {
    try {
      await _dio.delete('parametres-vitaux/$mesureId');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  @override
  Future<Map<String, dynamic>> getDashboard(String patientId) async {
    try {
      final response = await _dio.get(
        'parametres-vitaux/dashboard',
        queryParameters: _scope(patientId),
      );
      final donnees = _extractData(response);
      return donnees as Map<String, dynamic>? ?? {};
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  @override
  Future<Map<String, dynamic>> getStatistiques(
    String patientId,
    String type, {
    String? dateDebut,
    String? dateFin,
  }) async {
    try {
      final params = _scope(patientId)..['type'] = type;
      if (dateDebut != null) params['date_debut'] = dateDebut;
      if (dateFin != null) params['date_fin'] = dateFin;

      final response = await _dio.get(
        'parametres-vitaux/statistiques',
        queryParameters: params,
      );
      final donnees = _extractData(response);
      return donnees as Map<String, dynamic>? ?? {};
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  @override
  Future<Map<String, dynamic>> getDonneesGraphique(
    String patientId,
    String type, {
    String? dateDebut,
    String? dateFin,
  }) async {
    try {
      final params = _scope(patientId)..['type'] = type;
      if (dateDebut != null) params['date_debut'] = dateDebut;
      if (dateFin != null) params['date_fin'] = dateFin;

      final response = await _dio.get(
        'parametres-vitaux/graphique',
        queryParameters: params,
      );
      final donnees = _extractData(response);
      return donnees as Map<String, dynamic>? ?? {};
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}
