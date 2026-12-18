// lib/features/administration/data/repositories/administration_repository.dart
// ✅ CORRECTION : Injection de dépendances pour Dio

import 'package:dio/dio.dart';
import '../../../../core/utils/api_service.dart';
import '../models/journal_systeme_model.dart';
import '../models/journal_audit_model.dart';
import '../models/requete_api_model.dart';
import '../models/configuration_notification_model.dart';
import '../models/parametre_securite_model.dart';

/// Repository pour les modules d'administration (logs, config).
/// Utilise Dio pour bénéficier de l'intercepteur token (ApiService).
class AdministrationRepository {
  final Dio _dio;

  // ✅ Constructeur avec injection de Dio
  AdministrationRepository({Dio? dio}) : _dio = dio ?? ApiService.instance.dio;

  // ── Logs Système ────────────────────────────────────────────────────────────

  Future<List<JournalSystemeModel>> getLogsSysteme({
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final response = await _dio.get(
        '/admin/logs/systeme',
        queryParameters: {'page': page, 'limit': limit},
      );
      return _handleListResponse(response, JournalSystemeModel.fromJson);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  // ── Logs Audit ──────────────────────────────────────────────────────────────

  Future<List<JournalAuditModel>> getLogsAudit({
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final response = await _dio.get(
        '/admin/logs/audit',
        queryParameters: {'page': page, 'limit': limit},
      );
      return _handleListResponse(response, JournalAuditModel.fromJson);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  // ── Requêtes API ────────────────────────────────────────────────────────────

  Future<List<RequeteApiModel>> getRequetesApi({
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final response = await _dio.get(
        '/admin/logs/api',
        queryParameters: {'page': page, 'limit': limit},
      );
      return _handleListResponse(response, RequeteApiModel.fromJson);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  // ── Config Notifications ────────────────────────────────────────────────────

  Future<ConfigurationNotificationModel> getConfigNotifications() async {
    try {
      final response = await _dio.get('/admin/config/notifications');
      final data = _extractData(response);
      final configData = data['configuration'] as Map<String, dynamic>;
      return ConfigurationNotificationModel.fromJson(configData);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> updateConfigNotifications(
    ConfigurationNotificationModel config,
  ) async {
    try {
      await _dio.put('/admin/config/notifications', data: config.toJson());
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  // ── Config Sécurité ─────────────────────────────────────────────────────────

  Future<ParametreSecuriteModel> getConfigSecurite() async {
    try {
      final response = await _dio.get('/admin/config/securite');
      final data = _extractData(response);
      return ParametreSecuriteModel.fromJson(data);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> updateConfigSecurite(ParametreSecuriteModel config) async {
    try {
      await _dio.put('/admin/config/securite', data: config.toJson());
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  // ── Helpers ──────────────────────────────────────────────────────────────────

  Map<String, dynamic> _extractData(Response response) {
    final body = response.data as Map<String, dynamic>;
    if (body['succes'] != true) {
      throw Exception(body['message'] ?? 'Erreur API');
    }
    return body['donnees'] as Map<String, dynamic>? ?? {};
  }

  List<T> _handleListResponse<T>(
    Response response,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    final body = response.data as Map<String, dynamic>;
    if (body['succes'] != true) {
      throw Exception(body['message'] ?? 'Erreur API');
    }
    final items = body['donnees'] as List<dynamic>? ?? [];
    return items
        .whereType<Map<String, dynamic>>()
        .map((e) => fromJson(e))
        .toList();
  }
}

// ── Exception personnalisée ──────────────────────────────────────────────────

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final Map<String, dynamic>? data;

  ApiException({required this.message, this.statusCode, this.data});

  factory ApiException.fromDioException(DioException e) {
    String message = 'Erreur réseau';
    int? statusCode = e.response?.statusCode;
    Map<String, dynamic>? data;

    if (e.response != null) {
      final body = e.response!.data as Map<String, dynamic>?;
      if (body != null) {
        data = body;
        message =
            body['message']?.toString() ??
            body['error']?.toString() ??
            'Erreur serveur';
      }
    } else if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      message = 'Délai de connexion dépassé';
    } else if (e.type == DioExceptionType.connectionError) {
      message = 'Problème de connexion réseau';
    }

    return ApiException(message: message, statusCode: statusCode, data: data);
  }

  @override
  String toString() =>
      'ApiException: $message${statusCode != null ? ' (Code: $statusCode)' : ''}';
}
