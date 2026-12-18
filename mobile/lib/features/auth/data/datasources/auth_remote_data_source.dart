// lib/features/auth/data/datasources/auth_remote_data_source.dart
//
// ════════════════════════════════════════════════════════════════════════════
// CORRECTIONS APPLIQUÉES :
//
//   BUG-5 FIX : Mauvais endpoint et mauvaise clé de champ.
//     ❌ Avant : apiClient.post('/login', body: {'email':..., 'password':...})
//     ✅ Après : apiClient.post('auth/connexion', body: {'email':..., 'mot_de_passe':...})
//
//   BUG-9 FIX : Token sauvegardé dans SharedPreferences mais lu depuis
//     FlutterSecureStorage par l'intercepteur Dio (ApiService).
//     ✅ Après : Le token est TOUJOURS sauvegardé via ApiService.instance.saveToken()
//     qui utilise FlutterSecureStorage avec la clé AppConstants.tokenKey.
//
//   FIX-URL-01 : path 'auth/connexion' sans slash initial
//     (baseUrl se termine par '/' dans AppConstants).
// ════════════════════════════════════════════════════════════════════════════

import 'dart:convert';
import '../../../../core/network/api_client.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/api_service.dart';

abstract class AuthRemoteDataSource {
  Future<Map<String, dynamic>> login(String email, String motDePasse);
  Future<void> logout();
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final ApiClient apiClient;

  AuthRemoteDataSourceImpl({required this.apiClient});

  @override
  Future<Map<String, dynamic>> login(String email, String motDePasse) async {
    // BUG-5 FIX + FIX-URL-01 : endpoint correct, clé correcte, sans slash initial
    final response = await apiClient.post(
      AppConstants.loginEndpoint, // 'auth/connexion'
      body: {
        'email': email,
        'mot_de_passe': motDePasse, // ← clé attendue par le backend Laravel
        'nom_appareil': AppConstants.deviceName,
      },
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;

      final donnees = data['donnees'] as Map<String, dynamic>? ?? {};
      final token = donnees['token']?.toString() ?? '';

      if (token.isNotEmpty) {
        // BUG-9 FIX : Sauvegarder le token dans FlutterSecureStorage via ApiService
        await ApiService.instance.saveToken(token);
      }

      return data;
    } else {
      String errorMessage = 'Erreur de connexion (${response.statusCode})';
      try {
        final errorData = jsonDecode(response.body) as Map<String, dynamic>?;
        if (errorData != null && errorData['message'] != null) {
          errorMessage = errorData['message'].toString();
        }
      } catch (_) {}
      throw Exception(errorMessage);
    }
  }

  @override
  Future<void> logout() async {
    try {
      await apiClient.post(AppConstants.logoutEndpoint, body: {});
    } catch (_) {
      // Ignorer les erreurs de logout réseau — on efface quand même le token local
    } finally {
      // BUG-9 FIX : Effacer le token depuis FlutterSecureStorage
      await ApiService.instance.clearToken();
    }
  }
}
