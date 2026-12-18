// mobile_flutter/lib/features/auth/data/repositories/auth_repository.dart
//
// ════════════════════════════════════════════════════════════════════════════
// CORRECTIONS APPLIQUÉES
// ════════════════════════════════════════════════════════════════════════════
//
// BUG-REPO-AUTH-01 [CRITIQUE] — return_of_invalid_type (ligne 15)
//   CAUSE  : La méthode login() déclare Future<String> mais le datasource
//            retourne Map<String, dynamic>. Dart refuse la compilation.
//   FIX    : Aligner la signature de login() avec AuthRemoteDataSource :
//            retourner Map<String, dynamic> contenant token + utilisateur.
//            L'AuthBloc extrait le token via AuthResponse.fromJson().
//
// BUG-REPO-AUTH-02 [CRITIQUE] — Token non partagé (incohérence #9)
//   CAUSE  : auth_remote_data_source.dart sauvegardait le token dans
//            SharedPreferences alors que l'intercepteur Dio lit dans
//            FlutterSecureStorage via ApiService.saveToken().
//   FIX    : La sauvegarde du token est entièrement déléguée à AuthBloc
//            (qui appelle _apiService.saveToken). Ce repository est pur :
//            il n'écrit rien dans le stockage, il renvoie juste la Map JSON.
// ════════════════════════════════════════════════════════════════════════════

import '../datasources/auth_remote_data_source.dart';

abstract class AuthRepository {
  /// Appelle POST /api/auth/connexion et retourne la Map brute du backend.
  /// Structure attendue : { "succes": true, "token": "...", "utilisateur": {...} }
  /// La sauvegarde du token est faite dans AuthBloc via ApiService.saveToken().
  Future<Map<String, dynamic>> login(String email, String password);

  Future<void> logout();
}

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource remoteDataSource;

  AuthRepositoryImpl({required this.remoteDataSource});

  @override
  Future<Map<String, dynamic>> login(String email, String password) async {
    // AuthRemoteDataSource.login() retourne Map<String, dynamic>
    return await remoteDataSource.login(email, password);
  }

  @override
  Future<void> logout() async {
    return await remoteDataSource.logout();
  }
}
