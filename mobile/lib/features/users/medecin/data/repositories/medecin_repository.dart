import 'package:dio/dio.dart';
import '../../../../../../core/utils/api_service.dart';
import '../models/medecin_model.dart';

class MedecinRepository {
  final Dio _dio = ApiService.instance.dio;

  /// GET /api/utilisateurs?role=medecin
  Future<List<MedecinModel>> getMedecins({String? search}) async {
    try {
      final queryParams = <String, dynamic>{'role': 'medecin'};
      if (search != null && search.isNotEmpty) {
        queryParams['recherche'] = search;
      }
      final response = await _dio.get(
        '/utilisateurs',
        queryParameters: queryParams,
      );
      final data = response.data as Map<String, dynamic>;

      List<dynamic> items = [];
      if (data['donnees'] is List) {
        items = data['donnees'] as List<dynamic>;
      } else if (data['donnees'] is Map) {
        final donnees = data['donnees'] as Map<String, dynamic>;
        if (donnees['data'] is List) {
          items = donnees['data'] as List<dynamic>;
        } else if (donnees['medecins'] is List) {
          items = donnees['medecins'] as List<dynamic>;
        } else if (donnees['utilisateurs'] is List) {
          items = donnees['utilisateurs'] as List<dynamic>;
        }
      }

      return items
          .map((e) => MedecinModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } catch (e) {
      throw Exception('Erreur de parsing getMedecins: $e');
    }
  }

  /// GET /api/utilisateurs/{id}
  Future<MedecinModel> getMedecin(String id) async {
    try {
      final response = await _dio.get('/utilisateurs/$id');
      final data = response.data as Map<String, dynamic>;
      final donnees = data['donnees'] as Map<String, dynamic>? ?? {};
      final utilisateur =
          donnees['utilisateur'] as Map<String, dynamic>? ?? donnees;
      return MedecinModel.fromJson(utilisateur);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// POST /api/utilisateurs
  Future<MedecinModel> createMedecin(CreateMedecinRequest request) async {
    try {
      final response = await _dio.post('/utilisateurs', data: request.toJson());
      final data = response.data as Map<String, dynamic>;
      final donnees = data['donnees'] as Map<String, dynamic>? ?? {};
      final utilisateur =
          donnees['utilisateur'] as Map<String, dynamic>? ?? donnees;
      return MedecinModel.fromJson(utilisateur);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// PATCH /api/utilisateurs/{id}
  Future<MedecinModel> updateMedecin(
    String id,
    UpdateMedecinRequest request,
  ) async {
    try {
      final response = await _dio.patch(
        '/utilisateurs/$id',
        data: request.toJson(),
      );
      final data = response.data as Map<String, dynamic>;
      final donnees = data['donnees'] as Map<String, dynamic>? ?? {};
      final utilisateur =
          donnees['utilisateur'] as Map<String, dynamic>? ?? donnees;
      return MedecinModel.fromJson(utilisateur);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// DELETE /api/utilisateurs/{id}
  Future<void> deleteMedecin(String id) async {
    try {
      await _dio.delete('/utilisateurs/$id');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// POST /api/utilisateurs/{id}/activer
  Future<MedecinModel> activerMedecin(String id) async {
    try {
      final response = await _dio.post('/utilisateurs/$id/activer');
      final data = response.data as Map<String, dynamic>;
      final donnees = data['donnees'] as Map<String, dynamic>? ?? {};
      final utilisateur =
          donnees['utilisateur'] as Map<String, dynamic>? ?? donnees;
      return MedecinModel.fromJson(utilisateur);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// POST /api/utilisateurs/{id}/desactiver
  Future<MedecinModel> desactiverMedecin(String id) async {
    try {
      final response = await _dio.post('/utilisateurs/$id/desactiver');
      final data = response.data as Map<String, dynamic>;
      final donnees = data['donnees'] as Map<String, dynamic>? ?? {};
      final utilisateur =
          donnees['utilisateur'] as Map<String, dynamic>? ?? donnees;
      return MedecinModel.fromJson(utilisateur);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}
