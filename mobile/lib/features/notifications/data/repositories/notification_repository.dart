// lib/features/notifications/data/repositories/notification_repository.dart
// ✅ CORRECTION : URL correcte pour marquer comme lue

import 'package:dio/dio.dart';
import '../../../../core/utils/api_service.dart';
import '../models/notification_model.dart';

class NotificationRepository {
  final Dio _dio = ApiService.instance.dio;

  Future<List<HistoriqueNotification>> getHistorique(
    String utilisateurId,
  ) async {
    try {
      final response = await _dio.get(
        'notifications/historique/$utilisateurId',
      );
      final data = response.data as Map<String, dynamic>;
      List<dynamic> items = [];
      final donnees = data['donnees'] ?? data['data'] ?? data;
      if (donnees is List) {
        items = donnees;
      } else if (donnees is Map) {
        items = (donnees['data'] ?? donnees['notifications'] ?? []) as List;
      }
      return items
          .whereType<Map<String, dynamic>>()
          .map((e) => HistoriqueNotification.fromJson(e))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<int> countNonLues() async {
    try {
      final response = await _dio.get('notifications/non-lues');
      final data = response.data as Map<String, dynamic>;
      final donnees = data['donnees'] as Map<String, dynamic>? ?? {};
      return (donnees['compteur'] ?? 0) as int;
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  // ✅ CORRECTION : URL correcte /notifications/{id}/marquer-lue
  Future<void> marquerLue(String utilisateurId, String notificationId) async {
    try {
      await _dio.put('notifications/$notificationId/marquer-lue');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> marquerToutesLues(String utilisateurId) async {
    try {
      await _dio.post(
        'notifications/tout-lire',
        data: {'utilisateur_id': utilisateurId},
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<ConfigurationNotification> getConfiguration() async {
    try {
      final response = await _dio.get('notifications/configuration');
      final data = response.data as Map<String, dynamic>;
      Map<String, dynamic> donnees =
          (data['donnees'] as Map<String, dynamic>?) ?? {};
      Map<String, dynamic> configData;
      if (donnees['configuration'] is Map<String, dynamic>) {
        configData = donnees['configuration'] as Map<String, dynamic>;
      } else if (donnees['push_active'] != null ||
          donnees['email_active'] != null) {
        configData = donnees;
      } else if (data['configuration'] is Map<String, dynamic>) {
        configData = data['configuration'] as Map<String, dynamic>;
      } else {
        configData = donnees.isNotEmpty ? donnees : data;
      }
      return ConfigurationNotification.fromJson(configData);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<ConfigurationNotification> updateConfiguration(
    ConfigurationNotification config,
  ) async {
    try {
      final response = await _dio.put(
        'notifications/configuration',
        data: config.toJson(),
      );
      final data = response.data as Map<String, dynamic>;
      Map<String, dynamic> donnees =
          (data['donnees'] as Map<String, dynamic>?) ?? {};
      Map<String, dynamic> configData;
      if (donnees['configuration'] is Map<String, dynamic>) {
        configData = donnees['configuration'] as Map<String, dynamic>;
      } else if (donnees['push_active'] != null ||
          donnees['email_active'] != null) {
        configData = donnees;
      } else if (data['configuration'] is Map<String, dynamic>) {
        configData = data['configuration'] as Map<String, dynamic>;
      } else {
        configData = donnees.isNotEmpty ? donnees : data;
      }
      return ConfigurationNotification.fromJson(configData);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> testCanal(String canal, String cible) async {
    try {
      await _dio.post(
        'notifications/tester-canal',
        data: {'canal': canal, 'cible': cible},
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> enregistrerTokenFcm(
    String utilisateurId,
    String token,
    String plateforme,
  ) async {
    try {
      await _dio.post(
        'notifications/token-fcm',
        data: {'token': token, 'plateforme': plateforme},
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  ApiException(this.message, {this.statusCode});

  factory ApiException.fromDioException(DioException e) {
    String errorMsg = 'Une erreur est survenue.';
    if (e.response != null) {
      final data = e.response?.data;
      if (data is Map && data.containsKey('message')) {
        errorMsg = data['message'] as String;
      } else if (data is Map && data.containsKey('erreur')) {
        errorMsg = data['erreur'] as String;
      } else {
        errorMsg = 'Erreur ${e.response?.statusCode}';
      }
    } else if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      errorMsg = 'Délai d\'attente dépassé. Vérifiez votre connexion.';
    } else if (e.type == DioExceptionType.connectionError) {
      errorMsg = 'Erreur de connexion. Vérifiez votre réseau.';
    } else if (e.type == DioExceptionType.badResponse) {
      errorMsg = 'Erreur de réponse du serveur.';
    }
    return ApiException(errorMsg, statusCode: e.response?.statusCode);
  }

  @override
  String toString() => 'ApiException: $message';
}
