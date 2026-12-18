import 'package:dio/dio.dart';
import '../../../../core/utils/api_service.dart';
import '../models/alerte_model.dart';

abstract class AlertesRepository {
  Future<List<AlerteModel>> getAlertes({bool? estActive, String? niveau});
  Future<AlerteModel> getAlerte(String id);
  Future<AlerteModel> acquitterAlerte(String id);
  Future<AlerteModel> resoudreAlerte(String id, String note);
  Future<AlerteModel> signalerFauxPositif(String id, String raison);
}

class AlertesRepositoryImpl implements AlertesRepository {
  final Dio _dio = ApiService.instance.dio;

  @override
  Future<List<AlerteModel>> getAlertes({
    bool? estActive,
    String? niveau,
  }) async {
    try {
      final queryParams = <String, dynamic>{};
      if (estActive != null) {
        queryParams['est_active'] = estActive ? 1 : 0;
      }
      if (niveau != null && niveau.isNotEmpty) {
        queryParams['niveau'] = niveau;
      }

      final response = await _dio.get('/alertes', queryParameters: queryParams);

      final data = response.data as Map<String, dynamic>;
      final items = data['donnees'] as List<dynamic>? ?? [];

      return items
          .map((e) => AlerteModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  @override
  Future<AlerteModel> getAlerte(String id) async {
    try {
      final response = await _dio.get('/alertes/$id');
      final data = response.data as Map<String, dynamic>;
      final donnee = data['donnees'] as Map<String, dynamic>? ?? {};
      return AlerteModel.fromJson(donnee);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  @override
  Future<AlerteModel> acquitterAlerte(String id) async {
    try {
      final response = await _dio.post('/alertes/$id/acquitter');
      final data = response.data as Map<String, dynamic>;
      final donnee = data['donnees'] as Map<String, dynamic>? ?? {};
      return AlerteModel.fromJson(donnee);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  @override
  Future<AlerteModel> resoudreAlerte(String id, String note) async {
    try {
      final response = await _dio.post(
        '/alertes/$id/resoudre',
        data: {'note': note},
      );
      final data = response.data as Map<String, dynamic>;
      final donnee = data['donnees'] as Map<String, dynamic>? ?? {};
      return AlerteModel.fromJson(donnee);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  @override
  Future<AlerteModel> signalerFauxPositif(String id, String raison) async {
    try {
      final response = await _dio.post(
        '/alertes/$id/faux-positif',
        data: {'raison': raison},
      );
      final data = response.data as Map<String, dynamic>;
      final donnee = data['donnees'] as Map<String, dynamic>? ?? {};
      return AlerteModel.fromJson(donnee);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}
