// mobile_flutter/lib/features/rapports/data/repositories/rapport_repository.dart
// ✅ CORRECTION : Ajout de downloadRapportExcelBytes et saveFileLocally.
// ✅ CORRECTION : getRapportGlobal() utilise le bon endpoint JSON.
// ✅ CORRECTION : Tous les paths sont sans slash initial (FIX-URL-01).

import 'dart:typed_data';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import '../../../../core/utils/api_service.dart';
import '../models/rapport_model.dart';

/// Repository pour les rapports (mensuels, patients, global, téléchargements).
///
/// Règle URL universelle :
///   baseUrl = 'http://host/api/'  (slash final dans AppConstants)
///   path    = 'rapports/...'       (SANS slash initial)
class RapportRepository {
  final Dio _dio = ApiService.instance.dio;

  // ── RAPPORT MENSUEL (JSON) ──────────────────────────────────────────────────

  /// Récupère le rapport mensuel du patient connecté.
  /// FIX-URL-01 : 'rapports/mensuel' sans slash initial.
  Future<RapportMensuelModel> getRapportMensuel(int mois, int annee) async {
    try {
      final response = await _dio.get(
        'rapports/mensuel', // ✅ sans slash initial
        queryParameters: {'mois': mois, 'annee': annee},
      );
      final data = response.data as Map<String, dynamic>;
      if (data['succes'] != true) {
        throw Exception(
          data['message'] ?? 'Erreur lors du chargement du rapport',
        );
      }
      return RapportMensuelModel.fromJson(data['donnees'] ?? {});
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  // ── RAPPORT PATIENT ─────────────────────────────────────────────────────────

  /// Récupère le rapport mensuel d'un patient spécifique (pour médecin).
  /// FIX-URL-01 : 'rapports/patient/$patientId/mensuel' sans slash initial.
  Future<RapportMensuelModel> getRapportPatient(
    String patientId,
    int mois,
    int annee,
  ) async {
    try {
      final response = await _dio.get(
        'rapports/patient/$patientId/mensuel', // ✅ sans slash initial
        queryParameters: {'mois': mois, 'annee': annee},
      );
      final data = response.data as Map<String, dynamic>;
      if (data['succes'] != true) {
        throw Exception(
          data['message'] ?? 'Erreur lors du chargement du rapport patient',
        );
      }
      return RapportMensuelModel.fromJson(data['donnees'] ?? {});
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  // ── RAPPORT GLOBAL (JSON pur — admin) ──────────────────────────────────────

  /// ✅ Récupère le rapport global (admin).
  ///
  /// ✅ BUG-1 FIX : Utilise /rapports/admin/global (JSON) et non plus
  /// /rapports/patient/global/pdf (faux PDF qui provoquait FormatException).
  /// FIX-URL-01 : 'rapports/admin/global' sans slash initial.
  Future<RapportGlobalModel> getRapportGlobal({int? mois, int? annee}) async {
    try {
      final params = <String, dynamic>{};
      if (mois != null) params['mois'] = mois;
      if (annee != null) params['annee'] = annee;

      final response = await _dio.get(
        'rapports/admin/global', // ✅ JSON pur, pas de faux PDF
        queryParameters: params.isEmpty ? null : params,
      );
      final data = response.data as Map<String, dynamic>;
      if (data['succes'] != true) {
        throw Exception(
          data['message'] ?? 'Erreur lors du chargement du rapport global',
        );
      }
      return RapportGlobalModel.fromJson(data['donnees'] ?? {});
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  // ── TÉLÉCHARGEMENT PDF (bytes — vrais PDFs patients uniquement) ─────────────

  /// Télécharge le rapport PDF d'un patient sous forme de bytes.
  ///
  /// ⚠️ N'appeler cette méthode QUE pour de vrais PDFs patients
  ///    (patientId ≠ 'global'). Pour le rapport global, utiliser getRapportGlobal().
  /// FIX-URL-01 : path sans slash initial.
  Future<Uint8List> downloadRapportPdfBytes(
    String patientId,
    int mois,
    int annee,
  ) async {
    try {
      final response = await _dio.get(
        'rapports/patient/$patientId/pdf', // ✅ sans slash initial
        queryParameters: {'mois': mois, 'annee': annee},
        options: Options(
          responseType: ResponseType.bytes,
          followRedirects: true,
          validateStatus: (status) => status != null && status < 500,
        ),
      );

      if (response.statusCode != 200) {
        final errorData = response.data is Map
            ? response.data as Map<String, dynamic>
            : null;
        final message =
            errorData?['message']?.toString() ??
            'Erreur lors du téléchargement du PDF';
        throw Exception(message);
      }

      return response.data as Uint8List;
    } on DioException catch (e) {
      if (e.response?.data is Map) {
        final errorData = e.response!.data as Map<String, dynamic>;
        final message =
            errorData['message']?.toString() ?? 'Erreur de téléchargement PDF';
        throw Exception(message);
      }
      throw ApiException.fromDioException(e);
    }
  }

  // ── TÉLÉCHARGEMENT EXCEL (bytes) ────────────────────────────────────────────

  /// ✅ AJOUT : Télécharge le rapport Excel sous forme de bytes.
  /// FIX-URL-01 : path sans slash initial.
  Future<Uint8List> downloadRapportExcelBytes(
    String patientId,
    int mois,
    int annee,
  ) async {
    try {
      final response = await _dio.get(
        'rapports/patient/$patientId/excel', // ✅ sans slash initial
        queryParameters: {'mois': mois, 'annee': annee},
        options: Options(
          responseType: ResponseType.bytes,
          followRedirects: true,
          validateStatus: (status) => status != null && status < 500,
        ),
      );

      if (response.statusCode != 200) {
        final errorData = response.data is Map
            ? response.data as Map<String, dynamic>
            : null;
        final message =
            errorData?['message']?.toString() ??
            'Erreur lors du téléchargement du fichier Excel';
        throw Exception(message);
      }

      return response.data as Uint8List;
    } on DioException catch (e) {
      if (e.response?.data is Map) {
        final errorData = e.response!.data as Map<String, dynamic>;
        final message =
            errorData['message']?.toString() ??
            'Erreur de téléchargement Excel';
        throw Exception(message);
      }
      throw ApiException.fromDioException(e);
    }
  }

  // ── SAUVEGARDE SUR MOBILE ───────────────────────────────────────────────────

  /// ✅ AJOUT : Sauvegarde des bytes dans un fichier local et retourne le chemin.
  Future<String> saveFileLocally(Uint8List bytes, String fileName) async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final filePath = '${directory.path}/$fileName';
      final file = File(filePath);
      await file.writeAsBytes(bytes);
      return filePath;
    } catch (e) {
      throw Exception('Erreur lors de la sauvegarde du fichier : $e');
    }
  }
}
