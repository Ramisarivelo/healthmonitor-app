import 'package:dio/dio.dart';
import '../../../../core/utils/api_service.dart';
import '../models/patient_dashboard_model.dart';
import '../models/vital_sign_model.dart';
import '../models/patient_alert_model.dart';

abstract class PatientRepository {
  Future<PatientDashboardModel> fetchDashboardData();
  Future<void> submitVitalSign(Map<String, dynamic> donnees);
  Future<List<VitalSignModel>> fetchVitalHistory({
    String? type,
    String? periode, // 'aujourd_hui' | '7_jours' | '30_jours'
    DateTime? debut,
    DateTime? fin,
  });
  Future<List<PatientAlertModel>> fetchAlerts({String? statut});
  Future<void> acknowledgeAlert(String alertId);
  Future<void> updateProfile(Map<String, dynamic> profileData);
  Future<void> repondreDemandeFamille(String familleId, bool accepter);
}

class PatientRepositoryImpl implements PatientRepository {
  final Dio _dio = ApiService.instance.dio;

  // ── Dashboard ──────────────────────────────────────────────────────────────

  @override
  Future<PatientDashboardModel> fetchDashboardData() async {
    try {
      final response = await _dio.get('/dashboard');
      final data = response.data as Map<String, dynamic>;

      if (data['succes'] == true) {
        final donnees = data['donnees'] as Map<String, dynamic>? ?? {};
        return PatientDashboardModel.fromJson(donnees);
      }
      throw Exception(data['message'] ?? 'Erreur tableau de bord');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  // ── Paramètres vitaux ──────────────────────────────────────────────────────

  @override
  Future<void> submitVitalSign(Map<String, dynamic> donnees) async {
    try {
      final response = await _dio.post('/parametres-vitaux', data: donnees);
      final data = response.data as Map<String, dynamic>;
      if (data['succes'] != true) {
        throw Exception(data['message'] ?? 'Erreur enregistrement mesure');
      }
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  @override
  Future<List<VitalSignModel>> fetchVitalHistory({
    String? type,
    String? periode,
    DateTime? debut,
    DateTime? fin,
  }) async {
    try {
      final queryParams = <String, dynamic>{};
      if (type != null) queryParams['type'] = type;
      if (periode != null) queryParams['periode'] = periode;
      if (debut != null) queryParams['debut'] = debut.toIso8601String();
      if (fin != null) queryParams['fin'] = fin.toIso8601String();

      final response = await _dio.get(
        '/parametres-vitaux',
        queryParameters: queryParams.isEmpty ? null : queryParams,
      );
      final data = response.data as Map<String, dynamic>;

      if (data['succes'] == true) {
        final donnees = data['donnees'];
        List<dynamic> list;
        if (donnees is List) {
          list = donnees;
        } else if (donnees is Map && donnees['data'] is List) {
          list = donnees['data'] as List;
        } else {
          list = [];
        }
        return list
            .whereType<Map<String, dynamic>>()
            .map((e) => VitalSignModel.fromJson(e))
            .toList();
      }
      throw Exception(data['message'] ?? 'Erreur historique');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  // ── Alertes ────────────────────────────────────────────────────────────────

  @override
  Future<List<PatientAlertModel>> fetchAlerts({String? statut}) async {
    try {
      final queryParams = <String, dynamic>{};
      if (statut != null) queryParams['statut'] = statut;

      final response = await _dio.get(
        '/alertes',
        queryParameters: queryParams.isEmpty ? null : queryParams,
      );
      final data = response.data as Map<String, dynamic>;

      if (data['succes'] == true) {
        final donnees = data['donnees'];
        List<dynamic> list;
        if (donnees is List) {
          list = donnees;
        } else if (donnees is Map && donnees['data'] is List) {
          list = donnees['data'] as List;
        } else {
          list = [];
        }
        return list
            .whereType<Map<String, dynamic>>()
            .map((e) => PatientAlertModel.fromJson(e))
            .toList();
      }
      throw Exception(data['message'] ?? 'Erreur alertes');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  @override
  Future<void> acknowledgeAlert(String alertId) async {
    try {
      final response = await _dio.post(
        '/alertes/$alertId/acquitter',
        data: {'statut': 'acquittee'},
      );
      final data = response.data as Map<String, dynamic>;
      if (data['succes'] != true) {
        throw Exception(data['message'] ?? 'Erreur acquittement');
      }
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  // ── Profil ─────────────────────────────────────────────────────────────────

  @override
  Future<void> updateProfile(Map<String, dynamic> profileData) async {
    try {
      final response = await _dio.put('/auth/moi', data: profileData);
      final data = response.data as Map<String, dynamic>;
      if (data['succes'] != true) {
        throw Exception(data['message'] ?? 'Erreur mise à jour profil');
      }
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  @override
  Future<void> repondreDemandeFamille(String familleId, bool accepter) async {
    try {
      final action = accepter ? 'accepter' : 'refuser';
      final response = await _dio.patch(
        '/patient/demandes-famille/$familleId/$action',
      );
      final data = response.data as Map<String, dynamic>;
      if (data['succes'] != true) {
        throw Exception(data['message'] ?? 'Erreur de reponse a la demande');
      }
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}
