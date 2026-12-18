// mobile_flutter/lib/features/dashboard/data/repositories/dashboard_repository.dart
//
// ════════════════════════════════════════════════════════════════════════════
// CORRECTIONS APPLIQUÉES :
//
//   BUG-7 FIX : Double préfixe /api/api → 404.
//     ❌ Avant : _dio.get('/api/dashboard')
//                baseUrl = 'http://host/api/' → résultat http://host/api/dashboard ✅
//                Mais si baseUrl était 'http://host/api' (sans slash) :
//                résultat = http://host/api/dashboard... attendu.
//                Le VRAI problème : le path '/api/dashboard' contient déjà
//                le segment 'api'. Avec baseUrl = 'http://host/api/',
//                Dio produit 'http://host/api/api/dashboard' → 404.
//
//     ✅ Après : path = 'dashboard' (sans /api/ car déjà dans baseUrl).
//
//   FIX-URL-01 : Tous les paths sans slash initial.
//     baseUrl = 'http://host/api/'  (slash final — AppConstants)
//     path    = 'dashboard'         (sans slash initial)
//     résultat = 'http://host/api/dashboard' ✅
// ════════════════════════════════════════════════════════════════════════════

import 'package:dio/dio.dart';
import 'package:mobile_flutter/core/utils/api_service.dart';
import 'package:mobile_flutter/features/dashboard/data/models/dashboard_model.dart';
import 'package:mobile_flutter/features/parametres_vitaux/data/models/parametre_vital_model.dart';

class DashboardRepository {
  final Dio _dio = ApiService.instance.dio;

  // ── Tableau de bord patient ──────────────────────────────────────────────

  Future<DashboardModel> getDashboard() async {
    try {
      // FIX-URL-01 + BUG-7 FIX :
      // ❌ Avant : '/api/dashboard'  → 'http://host/api/api/dashboard' → 404
      // ✅ Après : 'dashboard'       → 'http://host/api/dashboard'     ✅
      final response = await _dio.get('dashboard');
      final data = response.data;

      if (data is! Map<String, dynamic>) {
        throw ApiException(
          message: 'Format de réponse inattendu du serveur.',
          statusCode: response.statusCode,
        );
      }

      if (data['succes'] == true) {
        return DashboardModel.fromJson(data['donnees'] ?? {});
      }

      throw ApiException(
        message:
            data['message']?.toString() ??
            'Erreur lors de la récupération du tableau de bord',
        statusCode: response.statusCode,
      );
    } on ApiException {
      rethrow;
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } catch (e) {
      throw Exception(e.toString());
    }
  }

  // ── Ajouter une mesure manuelle ─────────────────────────────────────────

  Future<ParametreVitalModel> ajouterMesure(
    Map<String, dynamic> donnees,
  ) async {
    try {
      // FIX-URL-01 :
      // ❌ Avant : '/api/parametres-vitaux' → double préfixe /api/api
      // ✅ Après : 'parametres-vitaux'
      final response = await _dio.post('parametres-vitaux', data: donnees);
      final data = response.data;

      if (data is! Map<String, dynamic>) {
        throw ApiException(
          message: 'Format de réponse inattendu du serveur.',
          statusCode: response.statusCode,
        );
      }

      if (data['succes'] == true) {
        final mesureJson = data['donnees']?['mesure'] as Map<String, dynamic>?;
        if (mesureJson != null) {
          return ParametreVitalModel.fromJson(mesureJson);
        }
        // Si 'mesure' n'est pas dans la réponse, essayer donnees directement
        return ParametreVitalModel.fromJson(
          data['donnees'] as Map<String, dynamic>? ?? {},
        );
      }

      throw ApiException(
        message:
            data['message']?.toString() ??
            'Erreur lors de l\'enregistrement de la mesure',
        statusCode: response.statusCode,
      );
    } on ApiException {
      rethrow;
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } catch (e) {
      throw Exception(e.toString());
    }
  }
}
