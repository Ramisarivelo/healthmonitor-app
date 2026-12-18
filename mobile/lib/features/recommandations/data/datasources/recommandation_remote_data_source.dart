import 'package:dio/dio.dart';
import '../../../../core/utils/api_service.dart';
import '../models/recommandation_model.dart';

class RecommandationRemoteDataSource {
  final Dio _dio = ApiService.instance.dio;

  // ── Helpers ──────────────────────────────────────────────────────────────────

  dynamic _extractData(Response response) {
    final data = response.data as Map<String, dynamic>;
    if (data['succes'] != true) {
      throw ApiException(
        message: data['message']?.toString() ?? 'Erreur API inconnue',
        statusCode: response.statusCode,
      );
    }
    return data['donnees'];
  }

  List<RecommandationModel> _parseList(dynamic donnees) {
    if (donnees is List) {
      return donnees
          .whereType<Map<String, dynamic>>()
          .map((e) => RecommandationModel.fromJson(e))
          .toList();
    }
    if (donnees is Map && donnees['data'] is List) {
      return (donnees['data'] as List)
          .whereType<Map<String, dynamic>>()
          .map((e) => RecommandationModel.fromJson(e))
          .toList();
    }
    return [];
  }

  // ── Méthodes ─────────────────────────────────────────────────────────────────

  Future<List<RecommandationModel>> getMesRecommandations({
    String? statut,
    String? type,
    String? priorite,
    bool? activesSeulement,
    String? dateDebut,
    String? dateFin,
  }) async {
    try {
      final params = <String, dynamic>{};
      if (statut != null) params['statut'] = statut;
      if (type != null) params['type'] = type;
      if (priorite != null) params['priorite'] = priorite;
      if (activesSeulement != null) {
        params['actives_seulement'] = activesSeulement;
      }
      if (dateDebut != null) params['date_debut'] = dateDebut;
      if (dateFin != null) params['date_fin'] = dateFin;

      final response = await _dio.get(
        '/recommandations',
        queryParameters: params,
      );
      final donnees = _extractData(response);
      return _parseList(donnees);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<List<RecommandationModel>> getRecommandationsMedecin({
    String? statut,
    String? type,
    String? priorite,
    String? patientId,
    bool? activesSeulement,
    String? dateDebut,
    String? dateFin,
  }) async {
    try {
      final params = <String, dynamic>{};
      if (statut != null) params['statut'] = statut;
      if (type != null) params['type'] = type;
      if (priorite != null) params['priorite'] = priorite;
      if (patientId != null) params['patient_id'] = patientId;
      if (activesSeulement != null) {
        params['actives_seulement'] = activesSeulement;
      }
      if (dateDebut != null) params['date_debut'] = dateDebut;
      if (dateFin != null) params['date_fin'] = dateFin;

      final response = await _dio.get(
        '/recommandations/medecin',
        queryParameters: params,
      );
      final donnees = _extractData(response);
      return _parseList(donnees);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<List<RecommandationModel>> getUrgentesNonVues() async {
    try {
      final response = await _dio.get('/recommandations/urgentes');
      final donnees = _extractData(response);
      return _parseList(donnees);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<int> countActives() async {
    try {
      final response = await _dio.get('/recommandations/compteur');
      final donnees = _extractData(response) as Map<String, dynamic>? ?? {};
      return (donnees['total_actives'] as num?)?.toInt() ?? 0;
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<RecommandationModel> getDetail(String id) async {
    try {
      final response = await _dio.get('/recommandations/$id');
      final donnees = _extractData(response);
      return RecommandationModel.fromJson(donnees as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<RecommandationModel> create({
    required String patientId,
    required String titre,
    required String description,
    String? type,
    String? priorite,
    DateTime? dateRecommandation,
    DateTime? dateEcheance,
    String? notes,
  }) async {
    try {
      final body = {
        'patient_id': patientId,
        'titre': titre,
        'description': description,
        if (type != null) 'type': type,
        if (priorite != null) 'priorite': priorite,
        if (dateRecommandation != null)
          'date_recommandation': dateRecommandation.toIso8601String().split(
            'T',
          )[0],
        if (dateEcheance != null)
          'date_echeance': dateEcheance.toIso8601String().split('T')[0],
        if (notes != null && notes.isNotEmpty) 'notes': notes,
      };

      final response = await _dio.post('/recommandations', data: body);
      final donnees = _extractData(response);
      return RecommandationModel.fromJson(donnees as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<RecommandationModel> update({
    required String id,
    String? titre,
    String? description,
    String? type,
    String? priorite,
    DateTime? dateRecommandation,
    DateTime? dateEcheance,
    String? notes,
  }) async {
    try {
      final body = <String, dynamic>{};
      if (titre != null) body['titre'] = titre;
      if (description != null) body['description'] = description;
      if (type != null) body['type'] = type;
      if (priorite != null) body['priorite'] = priorite;
      if (dateRecommandation != null) {
        body['date_recommandation'] = dateRecommandation
            .toIso8601String()
            .split('T')[0];
      }
      if (dateEcheance != null) {
        body['date_echeance'] = dateEcheance.toIso8601String().split('T')[0];
      }
      if (notes != null) body['notes'] = notes;

      final response = await _dio.patch('/recommandations/$id', data: body);
      final donnees = _extractData(response);
      return RecommandationModel.fromJson(donnees as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<RecommandationModel> marquerVue(String id) async {
    try {
      final response = await _dio.patch('/recommandations/$id/vue');
      final donnees = _extractData(response);
      return RecommandationModel.fromJson(donnees as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<RecommandationModel> marquerAcceptee(
    String id, {
    String? notes,
  }) async {
    try {
      final body = <String, dynamic>{};
      if (notes != null && notes.isNotEmpty) body['notes'] = notes;
      final response = await _dio.patch(
        '/recommandations/$id/accepter',
        data: body,
      );
      final donnees = _extractData(response);
      return RecommandationModel.fromJson(donnees as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<RecommandationModel> marquerRefusee(
    String id, {
    required String motif,
  }) async {
    try {
      final body = {'motif': motif};
      final response = await _dio.patch(
        '/recommandations/$id/refuser',
        data: body,
      );
      final donnees = _extractData(response);
      return RecommandationModel.fromJson(donnees as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<RecommandationModel> marquerRealisee(String id) async {
    try {
      final response = await _dio.patch('/recommandations/$id/realiser');
      final donnees = _extractData(response);
      return RecommandationModel.fromJson(donnees as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> delete(String id) async {
    try {
      await _dio.delete('/recommandations/$id');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}
