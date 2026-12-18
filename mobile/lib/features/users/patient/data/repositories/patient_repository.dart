import 'package:dio/dio.dart';
import '../../../../../core/utils/api_service.dart';
import '../models/patient_model.dart';

class PatientRepository {
  final Dio _dio = ApiService.instance.dio;

  Future<List<PatientModel>> getPatients({String? search}) async {
    try {
      final queryParams = <String, dynamic>{'role': 'patient'};
      if (search != null && search.isNotEmpty) {
        queryParams['recherche'] = search;
      }
      final response = await _dio.get(
        '/utilisateurs',
        queryParameters: queryParams,
      );
      final data = response.data as Map<String, dynamic>;
      final donnees = data['donnees'] as Map<String, dynamic>? ?? {};

      List<dynamic> items = [];
      if (donnees['data'] != null) {
        items = donnees['data'] as List<dynamic>;
      } else if (donnees['patients'] != null) {
        items = donnees['patients'] as List<dynamic>;
      } else if (data['donnees'] is List) {
        items = data['donnees'] as List<dynamic>;
      }

      return items
          .map((e) => PatientModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<PatientModel> getPatient(String id) async {
    try {
      final response = await _dio.get('/utilisateurs/$id');
      final data = response.data as Map<String, dynamic>;
      final donnees = data['donnees'] as Map<String, dynamic>? ?? {};
      final utilisateur =
          donnees['utilisateur'] as Map<String, dynamic>? ?? donnees;
      return PatientModel.fromJson(utilisateur);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<PatientModel> createPatient(CreatePatientRequest request) async {
    try {
      final response = await _dio.post('/utilisateurs', data: request.toJson());
      final data = response.data as Map<String, dynamic>;
      final donnees = data['donnees'] as Map<String, dynamic>? ?? {};
      final utilisateur =
          donnees['utilisateur'] as Map<String, dynamic>? ?? donnees;
      return PatientModel.fromJson(utilisateur);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<PatientModel> updatePatient(
    String id,
    UpdatePatientRequest request,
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
      return PatientModel.fromJson(utilisateur);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> deletePatient(String id) async {
    try {
      await _dio.delete('/utilisateurs/$id');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<PatientModel> activerPatient(String id) async {
    try {
      final response = await _dio.post('/utilisateurs/$id/activer');
      final data = response.data as Map<String, dynamic>;
      final donnees = data['donnees'] as Map<String, dynamic>? ?? {};
      final utilisateur =
          donnees['utilisateur'] as Map<String, dynamic>? ?? donnees;
      return PatientModel.fromJson(utilisateur);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<PatientModel> desactiverPatient(String id) async {
    try {
      final response = await _dio.post('/utilisateurs/$id/desactiver');
      final data = response.data as Map<String, dynamic>;
      final donnees = data['donnees'] as Map<String, dynamic>? ?? {};
      final utilisateur =
          donnees['utilisateur'] as Map<String, dynamic>? ?? donnees;
      return PatientModel.fromJson(utilisateur);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> affecterPatientAFamille(
    String idPatient,
    String idFamille,
  ) async {
    try {
      await _dio.post(
        '/utilisateurs/$idPatient/affecter-famille',
        data: {'famille_id': idFamille},
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}
