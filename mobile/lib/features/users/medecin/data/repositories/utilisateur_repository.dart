// ============================================================
// utilisateur_repository.dart — Repository partagé
// Couvre toutes les routes /api/utilisateurs du backend Laravel
// ============================================================

import 'package:dio/dio.dart';
import '../../../../../../core/utils/api_service.dart';
import '../models/utilisateur_model.dart';

class UtilisateurRepository {
  final Dio _dio = ApiService.instance.dio;

  // ── Helpers JSON ────────────────────────────────────────────────────────────

  Map<String, dynamic> _donnees(Response r) {
    final d = (r.data as Map<String, dynamic>)['donnees'];
    if (d is Map<String, dynamic>) {
      return d;
    }
    return {};
  }

  UtilisateurModel _parseUtilisateur(Response r) {
    final d = _donnees(r);
    final u = d['utilisateur'] as Map<String, dynamic>? ?? d;
    return UtilisateurModel.fromJson(u);
  }

  List<UtilisateurModel> _parseList(Response r, String key) {
    try {
      final data = r.data as Map<String, dynamic>;
      List<dynamic> items = [];

      if (data['donnees'] is List) {
        items = data['donnees'] as List<dynamic>;
      } else if (data['donnees'] is Map) {
        final d = data['donnees'] as Map<String, dynamic>;
        if (d['data'] is List) {
          items = d['data'] as List<dynamic>;
        } else if (d[key] is List) {
          items = d[key] as List<dynamic>;
        } else if (d['utilisateurs'] is List) {
          items = d['utilisateurs'] as List<dynamic>;
        }
      }

      return items
          .map((e) => UtilisateurModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception('Erreur de parsing _parseList: $e');
    }
  }

  // ── LISTE GÉNÉRIQUE ─────────────────────────────────────────────────────────

  /// GET /api/utilisateurs?role=...&statut=...&recherche=...
  Future<List<UtilisateurModel>> listerTous(FiltresUtilisateurs filtres) async {
    try {
      final r = await _dio.get(
        '/utilisateurs',
        queryParameters: filtres.toQueryParams(),
      );
      return _parseList(r, 'utilisateurs');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// GET /api/utilisateurs/patients
  Future<List<UtilisateurModel>> listerPatients() async {
    try {
      final r = await _dio.get('/utilisateurs/patients');
      return _parseList(r, 'patients');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// GET /api/utilisateurs/medecins
  Future<List<UtilisateurModel>> listerMedecins() async {
    try {
      final r = await _dio.get('/utilisateurs/medecins');
      return _parseList(r, 'medecins');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// GET /api/utilisateurs/famille
  Future<List<UtilisateurModel>> listerFamille() async {
    try {
      final r = await _dio.get('/utilisateurs/famille');
      return _parseList(r, 'famille');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  // ── CRUD ────────────────────────────────────────────────────────────────────

  /// GET /api/utilisateurs/{id}
  Future<UtilisateurModel> getUtilisateur(String id) async {
    try {
      final r = await _dio.get('/utilisateurs/$id');
      return _parseUtilisateur(r);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// POST /api/utilisateurs  (admin only)
  Future<UtilisateurModel> creer(CreerUtilisateurRequest req) async {
    try {
      final r = await _dio.post('/utilisateurs', data: req.toJson());
      return _parseUtilisateur(r);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// PATCH /api/utilisateurs/{id}
  Future<UtilisateurModel> mettreAJour(
    String id,
    MettreAJourUtilisateurRequest req,
  ) async {
    try {
      final r = await _dio.patch('/utilisateurs/$id', data: req.toJson());
      return _parseUtilisateur(r);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// DELETE /api/utilisateurs/{id}  (admin only, soft-delete)
  Future<void> supprimer(String id) async {
    try {
      await _dio.delete('/utilisateurs/$id');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  // ── ACTIVATION / DÉSACTIVATION ──────────────────────────────────────────────

  /// POST /api/utilisateurs/{id}/activer
  Future<UtilisateurModel> activer(String id) async {
    try {
      final r = await _dio.post('/utilisateurs/$id/activer');
      return _parseUtilisateur(r);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// POST /api/utilisateurs/{id}/desactiver
  Future<UtilisateurModel> desactiver(String id) async {
    try {
      final r = await _dio.post('/utilisateurs/$id/desactiver');
      return _parseUtilisateur(r);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  // ── AFFECTATION PATIENT ↔ MÉDECIN ───────────────────────────────────────────

  /// POST /api/utilisateurs/{patientId}/affecter-medecin
  Future<void> affecterMedecin(
    String patientId,
    AffectationMedecinRequest req,
  ) async {
    try {
      await _dio.post(
        '/utilisateurs/$patientId/affecter-medecin',
        data: req.toJson(),
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// DELETE /api/utilisateurs/{patientId}/retirer-medecin/{medecinId}
  Future<void> retirerMedecin(String patientId, String medecinId) async {
    try {
      await _dio.delete('/utilisateurs/$patientId/retirer-medecin/$medecinId');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  // ── AFFECTATION PATIENT ↔ FAMILLE ───────────────────────────────────────────

  /// POST /api/utilisateurs/{patientId}/affecter-famille
  Future<void> affecterFamille(
    String patientId,
    AffectationFamilleRequest req,
  ) async {
    try {
      await _dio.post(
        '/utilisateurs/$patientId/affecter-famille',
        data: req.toJson(),
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// DELETE /api/utilisateurs/{patientId}/retirer-famille/{familleId}
  Future<void> retirerFamille(String patientId, String familleId) async {
    try {
      await _dio.delete('/utilisateurs/$patientId/retirer-famille/$familleId');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}
