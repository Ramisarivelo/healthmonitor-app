import 'package:dio/dio.dart';
import '../../../../core/utils/api_service.dart';
import '../models/profil_medical_model.dart';

class ProfilMedicalRepository {
  final Dio _dio = ApiService.instance.dio;

  // ── Profil principal ────────────────────────────────────────────────────────

  Future<ProfilMedicalModel> getProfilMedical(String utilisateurId) async {
    try {
      final response = await _dio.get(
        '/utilisateurs/$utilisateurId/profil-medical',
      );
      final data = response.data as Map<String, dynamic>;
      if (data['succes'] != true) {
        throw Exception(data['message'] ?? 'Profil introuvable');
      }
      final donnees = data['donnees'] as Map<String, dynamic>? ?? {};
      final profil = donnees['profil'] as Map<String, dynamic>? ?? donnees;
      return ProfilMedicalModel.fromJson(profil);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        throw Exception('404');
      }
      throw ApiException.fromDioException(e);
    }
  }

  Future<ProfilMedicalModel> createProfilMedical(
    String utilisateurId,
    ProfilMedicalModel profil,
  ) async {
    try {
      final response = await _dio.post(
        '/utilisateurs/$utilisateurId/profil-medical',
        data: profil.toJson(),
      );
      final data = response.data as Map<String, dynamic>;
      if (data['succes'] != true) {
        throw Exception(data['message'] ?? 'Erreur création profil');
      }
      final donnees = data['donnees'] as Map<String, dynamic>? ?? {};
      final saved = donnees['profil'] as Map<String, dynamic>? ?? donnees;
      return ProfilMedicalModel.fromJson(saved);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<ProfilMedicalModel> updateProfilMedical(
    String utilisateurId,
    ProfilMedicalModel profil,
  ) async {
    try {
      final response = await _dio.patch(
        '/utilisateurs/$utilisateurId/profil-medical',
        data: profil.toJson(),
      );
      final data = response.data as Map<String, dynamic>;
      if (data['succes'] != true) {
        throw Exception(data['message'] ?? 'Erreur mise à jour profil');
      }
      final donnees = data['donnees'] as Map<String, dynamic>? ?? {};
      final updated = donnees['profil'] as Map<String, dynamic>? ?? donnees;
      return ProfilMedicalModel.fromJson(updated);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> deleteProfilMedical(String utilisateurId) async {
    try {
      final response = await _dio.delete(
        '/utilisateurs/$utilisateurId/profil-medical',
      );
      final data = response.data as Map<String, dynamic>;
      if (data['succes'] != true) {
        throw Exception(data['message'] ?? 'Erreur suppression profil');
      }
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  // ── Allergies ───────────────────────────────────────────────────────────────

  Future<AllergieModel> addAllergie(
    String profilId,
    AllergieModel allergie,
  ) async {
    try {
      final response = await _dio.post(
        '/profils-medicaux/$profilId/allergies',
        data: allergie.toJson(),
      );
      final data = response.data as Map<String, dynamic>;
      if (data['succes'] != true) {
        throw Exception(data['message'] ?? 'Erreur ajout allergie');
      }
      final donnees = data['donnees'] as Map<String, dynamic>? ?? {};
      return AllergieModel.fromJson(
        donnees['allergie'] as Map<String, dynamic>? ?? donnees,
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<AllergieModel> updateAllergie(
    String profilId,
    AllergieModel allergie,
  ) async {
    try {
      final response = await _dio.patch(
        '/allergies/${allergie.id}',
        data: allergie.toJson(),
      );
      final data = response.data as Map<String, dynamic>;
      if (data['succes'] != true) {
        throw Exception(data['message'] ?? 'Erreur mise à jour allergie');
      }
      final donnees = data['donnees'] as Map<String, dynamic>? ?? {};
      return AllergieModel.fromJson(
        donnees['allergie'] as Map<String, dynamic>? ?? donnees,
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> deleteAllergie(String profilId, String allergieId) async {
    try {
      await _dio.delete('/allergies/$allergieId');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  // ── Maladies chroniques ─────────────────────────────────────────────────────

  Future<MaladieChronique> addMaladie(
    String profilId,
    MaladieChronique maladie,
  ) async {
    try {
      final response = await _dio.post(
        '/profils-medicaux/$profilId/maladies-chroniques',
        data: maladie.toJson(),
      );
      final data = response.data as Map<String, dynamic>;
      if (data['succes'] != true) {
        throw Exception(data['message'] ?? 'Erreur ajout maladie');
      }
      final donnees = data['donnees'] as Map<String, dynamic>? ?? {};
      return MaladieChronique.fromJson(
        donnees['maladie'] as Map<String, dynamic>? ?? donnees,
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<MaladieChronique> updateMaladie(
    String profilId,
    MaladieChronique maladie,
  ) async {
    try {
      final response = await _dio.patch(
        '/maladies/${maladie.id}',
        data: maladie.toJson(),
      );
      final data = response.data as Map<String, dynamic>;
      if (data['succes'] != true) {
        throw Exception(data['message'] ?? 'Erreur mise à jour maladie');
      }
      final donnees = data['donnees'] as Map<String, dynamic>? ?? {};
      return MaladieChronique.fromJson(
        donnees['maladie'] as Map<String, dynamic>? ?? donnees,
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> deleteMaladie(String profilId, String maladieId) async {
    try {
      await _dio.delete('/maladies/$maladieId');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  // ── Médicaments ─────────────────────────────────────────────────────────────

  Future<MedicamentModel> addMedicament(
    String profilId,
    MedicamentModel medicament,
  ) async {
    try {
      final response = await _dio.post(
        '/profils-medicaux/$profilId/medicaments',
        data: medicament.toJson(),
      );
      final data = response.data as Map<String, dynamic>;
      if (data['succes'] != true) {
        throw Exception(data['message'] ?? 'Erreur ajout médicament');
      }
      final donnees = data['donnees'] as Map<String, dynamic>? ?? {};
      return MedicamentModel.fromJson(
        donnees['medicament'] as Map<String, dynamic>? ?? donnees,
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<MedicamentModel> updateMedicament(
    String profilId,
    MedicamentModel medicament,
  ) async {
    try {
      final response = await _dio.patch(
        '/medicaments/${medicament.id}',
        data: medicament.toJson(),
      );
      final data = response.data as Map<String, dynamic>;
      if (data['succes'] != true) {
        throw Exception(data['message'] ?? 'Erreur mise à jour médicament');
      }
      final donnees = data['donnees'] as Map<String, dynamic>? ?? {};
      return MedicamentModel.fromJson(
        donnees['medicament'] as Map<String, dynamic>? ?? donnees,
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> deleteMedicament(String profilId, String medicamentId) async {
    try {
      await _dio.delete('/medicaments/$medicamentId');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}
