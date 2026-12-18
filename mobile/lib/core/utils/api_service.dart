// mobile_flutter/lib/core/utils/api_service.dart
// ✅ Version corrigée : supprime les modèles pour éviter les conflits

import 'dart:convert';
import 'dart:io' show File, SocketException, HandshakeException;
import 'dart:typed_data' show Uint8List;
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../constants/app_constants.dart';
import '../../features/auth/data/models/user_model.dart';

/// Service API central avec Dio.
/// Gère les tokens, les en-têtes et les erreurs.
class ApiService {
  static ApiService? _instance;

  late final Dio _dio;
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  ApiService._internal() {
    _dio = Dio(
      BaseOptions(
        baseUrl: AppConstants.baseUrl,
        connectTimeout: const Duration(
          milliseconds: AppConstants.connectTimeout,
        ),
        receiveTimeout: const Duration(
          milliseconds: AppConstants.receiveTimeout,
        ),
        sendTimeout: const Duration(milliseconds: AppConstants.sendTimeout),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        responseType: ResponseType.plain,
      ),
    );

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _storage.read(key: AppConstants.tokenKey);
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          return handler.next(options);
        },
        onResponse: (response, handler) {
          try {
            final rawBody = response.data?.toString() ?? '';
            if (rawBody.isEmpty) {
              response.data = <String, dynamic>{};
              return handler.next(response);
            }

            final trimmed = rawBody.trimLeft();
            if (!trimmed.startsWith('{') && !trimmed.startsWith('[')) {
              if (response.statusCode == 204 || rawBody.trim().isEmpty) {
                response.data = <String, dynamic>{};
                return handler.next(response);
              }
              debugPrint(
                '[API] Réponse non-JSON reçue (${rawBody.length} chars), statut: ${response.statusCode}',
              );
              response.data = {
                'succes': false,
                'message': 'Réponse serveur invalide (non-JSON)',
              };
              return handler.next(response);
            }

            final cleanJson = _sanitizeJsonString(rawBody);
            response.data = jsonDecode(cleanJson);
          } catch (_) {
            debugPrint('[API] Réponse JSON illisible.');
            response.data = {
              'succes': false,
              'message': 'Réponse JSON invalide.',
            };
          }
          return handler.next(response);
        },
        onError: (DioException e, handler) async {
          if (e.type == DioExceptionType.unknown &&
              e.error is FormatException &&
              e.response != null) {
            try {
              final rawBody = e.response!.data?.toString() ?? '';
              final cleanJson = _sanitizeJsonString(rawBody);
              final parsed = jsonDecode(cleanJson);
              final fixedResponse = Response(
                requestOptions: e.requestOptions,
                data: parsed,
                statusCode: e.response!.statusCode,
                headers: e.response!.headers,
              );
              return handler.resolve(fixedResponse);
            } catch (_) {}
          }
          return handler.next(e);
        },
      ),
    );
  }

  static ApiService get instance {
    _instance ??= ApiService._internal();
    return _instance!;
  }

  Dio get dio => _dio;

  // ── JSON SANITIZATION ──────────────────────────────────────────────────────

  static String _sanitizeJsonString(String raw) {
    String s = raw.replaceAll('\uFEFF', '');
    s = s.replaceAll('\x00', '');
    s = s.trim();
    if (s.isEmpty) return '{}';
    if (s.endsWith('}') || s.endsWith(']')) return s;
    final lastBrace = s.lastIndexOf('}');
    final lastBracket = s.lastIndexOf(']');
    final lastValid = lastBrace > lastBracket ? lastBrace : lastBracket;
    if (lastValid > 0) {
      final truncated = s.substring(0, lastValid + 1);
      debugPrint(
        '[API] JSON tronqué de ${s.length} à ${truncated.length} chars',
      );
      return truncated;
    }
    return s;
  }

  // ==========================================================================
  // AUTHENTIFICATION
  // ==========================================================================

  Future<Map<String, dynamic>> login({
    required String email,
    required String motDePasse,
  }) async {
    try {
      final response = await _dio.post(
        AppConstants.loginEndpoint,
        data: {
          'email': email,
          'mot_de_passe': motDePasse,
          'nom_appareil': AppConstants.deviceName,
        },
      );
      return _toMap(response.data);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<Map<String, dynamic>> register({
    required String nom,
    required String prenom,
    required String email,
    required String motDePasse,
    required String motDePasseConfirmation,
    String? telephone,
    String role = AppConstants.rolePatient,
  }) async {
    try {
      final response = await _dio.post(
        AppConstants.registerEndpoint,
        data: {
          'nom': nom,
          'prenom': prenom,
          'email': email,
          'mot_de_passe': motDePasse,
          'mot_de_passe_confirmation': motDePasseConfirmation,
          if (telephone != null && telephone.isNotEmpty) 'telephone': telephone,
          'role': role,
        },
      );
      return _toMap(response.data);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<Map<String, dynamic>> getMe() async {
    try {
      final response = await _dio.get(AppConstants.meEndpoint);
      return _toMap(response.data);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> logout() async {
    try {
      await _dio.post(AppConstants.logoutEndpoint);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<Map<String, dynamic>> forgotPassword({required String email}) async {
    try {
      final response = await _dio.post(
        AppConstants.motDePasseOublieEndpoint,
        data: {'email': email},
      );
      return _toMap(response.data);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<Map<String, dynamic>> resetPassword({
    required String email,
    required String token,
    required String motDePasse,
    required String motDePasseConfirmation,
  }) async {
    try {
      final response = await _dio.post(
        AppConstants.reinitMotDePasseEndpoint,
        data: {
          'email': email,
          'token': token,
          'mot_de_passe': motDePasse,
          'mot_de_passe_confirmation': motDePasseConfirmation,
        },
      );
      return _toMap(response.data);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  // ==========================================================================
  // UPLOAD
  // ==========================================================================

  Future<String> uploadPhoto(String utilisateurId, String filePath) async {
    if (kIsWeb) {
      throw ApiException(message: 'Upload fichier non supporté sur web.');
    }
    final file = File(filePath);
    final bytes = await file.readAsBytes();
    final filename = filePath.split('/').last;
    return uploadPhotoBytes(utilisateurId, bytes, filename);
  }

  Future<String> uploadPhotoBytes(
    String utilisateurId,
    Uint8List bytes,
    String filename,
  ) async {
    try {
      final multipartFile = MultipartFile.fromBytes(bytes, filename: filename);
      final formData = FormData.fromMap({'photo': multipartFile});

      final response = await _dio.post(
        '/utilisateurs/$utilisateurId/photo-profil',
        data: formData,
      );

      final data = _toMap(response.data);
      if (data['succes'] == true) {
        return data['donnees']?['photo_profil']?.toString() ?? '';
      }
      throw ApiException(
        message: data['message']?.toString() ?? 'Erreur lors de l\'upload',
        statusCode: response.statusCode,
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  // ==========================================================================
  // TOKEN MANAGEMENT
  // ==========================================================================

  Future<void> saveToken(String token) async {
    await _storage.write(key: AppConstants.tokenKey, value: token);
  }

  Future<String?> getToken() async {
    return await _storage.read(key: AppConstants.tokenKey);
  }

  Future<void> clearToken() async {
    await _storage.delete(key: AppConstants.tokenKey);
  }

  Future<bool> hasToken() async {
    final token = await _storage.read(key: AppConstants.tokenKey);
    return token != null && token.isNotEmpty;
  }

  // ==========================================================================
  // REQUÊTES GÉNÉRIQUES
  // ==========================================================================

  Future<Response> get(
    String endpoint, {
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      return await _dio.get(endpoint, queryParameters: queryParameters);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<Response> post(
    String endpoint, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      return await _dio.post(
        endpoint,
        data: data,
        queryParameters: queryParameters,
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<Response> put(String endpoint, {dynamic data}) async {
    try {
      return await _dio.put(endpoint, data: data);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<Response> patch(String endpoint, {dynamic data}) async {
    try {
      return await _dio.patch(endpoint, data: data);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<Response> delete(String endpoint, {dynamic data}) async {
    try {
      return await _dio.delete(endpoint, data: data);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  // ── Helper interne ──────────────────────────────────────────────────────────

  static Map<String, dynamic> _toMap(dynamic data) {
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    if (data is String) {
      try {
        final decoded = jsonDecode(data);
        if (decoded is Map) return Map<String, dynamic>.from(decoded);
      } catch (_) {}
    }
    return {};
  }
}

// ============================================================================
// API EXCEPTION
// ============================================================================

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final Map<String, dynamic>? errors;

  ApiException({required this.message, this.statusCode, this.errors});

  factory ApiException.simple(String message, {int? statusCode}) {
    return ApiException(message: message, statusCode: statusCode);
  }

  @override
  String toString() => message;

  factory ApiException.fromDioException(DioException e) {
    if (e.response != null) {
      final data = e.response!.data;
      final statusCode = e.response!.statusCode;

      Map<String, dynamic>? dataMap;
      if (data is Map<String, dynamic>) {
        dataMap = data;
      } else if (data is Map) {
        dataMap = Map<String, dynamic>.from(data);
      } else if (data is String && data.isNotEmpty) {
        try {
          final decoded = jsonDecode(ApiService._sanitizeJsonString(data));
          if (decoded is Map) dataMap = Map<String, dynamic>.from(decoded);
        } catch (_) {}
      }

      if (dataMap != null) {
        if (statusCode == 422 && dataMap['errors'] != null) {
          final errors = Map<String, dynamic>.from(dataMap['errors']);
          final firstError = errors.values.first;
          final message = firstError is List
              ? firstError.first.toString()
              : firstError.toString();
          return ApiException(
            message: message,
            statusCode: statusCode,
            errors: errors,
          );
        }
        final msg = dataMap['message']?.toString();
        if (msg != null && msg.isNotEmpty) {
          return ApiException(message: msg, statusCode: statusCode);
        }
      }

      switch (statusCode) {
        case 400:
          return ApiException(message: 'Requête invalide.', statusCode: 400);
        case 401:
          return ApiException(
            message: 'Session expirée. Veuillez vous reconnecter.',
            statusCode: 401,
          );
        case 403:
          return ApiException(
            message: 'Accès refusé. Droits insuffisants.',
            statusCode: 403,
          );
        case 404:
          return ApiException(
            message: 'Ressource introuvable.',
            statusCode: 404,
          );
        case 409:
          return ApiException(message: 'Conflit de données.', statusCode: 409);
        case 422:
          return ApiException(message: 'Données invalides.', statusCode: 422);
        case 429:
          return ApiException(
            message: 'Trop de tentatives. Réessayez dans une minute.',
            statusCode: 429,
          );
        case 500:
          return ApiException(
            message: 'Erreur serveur interne. Réessayez plus tard.',
            statusCode: 500,
          );
        case 502:
        case 503:
        case 504:
          return ApiException(
            message: 'Service temporairement indisponible.',
            statusCode: statusCode,
          );
        default:
          return ApiException(
            message: 'Erreur HTTP ${statusCode ?? "inconnue"}.',
            statusCode: statusCode,
          );
      }
    }

    switch (e.type) {
      case DioExceptionType.connectionTimeout:
        return ApiException(
          message: 'Délai de connexion dépassé. Vérifiez votre réseau.',
        );
      case DioExceptionType.receiveTimeout:
        return ApiException(
          message: 'Le serveur met trop de temps à répondre. Réessayez.',
        );
      case DioExceptionType.sendTimeout:
        return ApiException(
          message: 'Envoi trop lent. Vérifiez votre connexion réseau.',
        );
      case DioExceptionType.connectionError:
        return ApiException(
          message:
              'Impossible de se connecter au serveur. Vérifiez votre connexion internet.',
        );
      case DioExceptionType.cancel:
        return ApiException(message: 'Requête annulée.');

      case DioExceptionType.unknown:
        final inner = e.error;
        if (inner is FormatException) {
          return ApiException(
            message:
                'Le serveur a retourné une réponse invalide. Vérifiez que Laravel Debugbar est désactivé en production.',
          );
        }
        if (!kIsWeb) {
          if (inner is SocketException) {
            return ApiException(
              message:
                  'Impossible de joindre le serveur. Vérifiez l\'URL et votre réseau.',
            );
          }
          if (inner is HandshakeException) {
            return ApiException(
              message: 'Erreur de sécurité SSL. Contactez le support.',
            );
          }
        }
        final detail = inner?.toString() ?? e.message ?? '';
        if (detail.isNotEmpty && detail != 'null') {
          return ApiException(message: 'Erreur réseau : $detail');
        }
        return ApiException(
          message: 'Erreur réseau inattendue. Vérifiez votre connexion.',
        );

      default:
        return ApiException(
          message: 'Une erreur réseau est survenue. Réessayez.',
        );
    }
  }
}

// ============================================================================
// AUTH RESPONSE
// ============================================================================

class AuthResponse {
  final String token;
  final UserModel utilisateur;

  AuthResponse({required this.token, required this.utilisateur});

  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    final donnees = json['donnees'];
    if (donnees is Map<String, dynamic>) {
      final token = donnees['token']?.toString() ?? '';
      final userJson = donnees['utilisateur'] as Map<String, dynamic>? ?? {};
      return AuthResponse(
        token: token,
        utilisateur: UserModel.fromJson(userJson),
      );
    }
    final token = json['token']?.toString() ?? '';
    final userJson = json['utilisateur'] as Map<String, dynamic>? ?? json;
    return AuthResponse(
      token: token,
      utilisateur: UserModel.fromJson(userJson),
    );
  }
}
